import Foundation
import Vision
import UIKit

enum DocumentScanService {

    // MARK: - OCR

    static func recognizeText(from image: UIImage) async -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let lines = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                continuation.resume(returning: lines)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["de-DE"]
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do { try handler.perform([request]) }
            catch { continuation.resume(returning: []) }
        }
    }

    // MARK: - Zeugnis

    static func parseZeugnis(lines: [String], subjects: [Subject]) -> ZeugnisScanResult {
        let fullText = lines.joined(separator: " ")
        let halbjahrLabel = detectHalbjahrLabel(in: fullText)
        let halbjahrId = mapHalbjahrToId(halbjahrLabel)

        var rows: [ScannedGradeRow] = []
        let knownNames = subjects.map(\.name) + Subject.presetNames

        for line in lines {
            guard let subjectName = knownNames.first(where: { line.localizedCaseInsensitiveContains($0) }) else { continue }
            let matched = subjects.first { $0.name.localizedCaseInsensitiveContains(subjectName) || subjectName.localizedCaseInsensitiveContains($0.name) }
            let numbers = extractPointValues(from: line)
            let points = numbers.last
            let confidence: ScannedGradeRow.ScanConfidence = points != nil ? (matched != nil ? .high : .medium) : .low

            if rows.contains(where: { $0.subjectName == (matched?.name ?? subjectName) }) { continue }

            rows.append(ScannedGradeRow(
                subjectName: matched?.name ?? subjectName,
                matchedSubjectId: matched?.id,
                points: points,
                halbjahrLabel: halbjahrLabel,
                halbjahrId: halbjahrId,
                confidence: confidence,
                isSelected: confidence != .low
            ))
        }

        if rows.isEmpty {
            for subject in subjects {
                if let line = lines.first(where: { $0.localizedCaseInsensitiveContains(subject.name) }) {
                    let points = extractPointValues(from: line).last
                    rows.append(ScannedGradeRow(
                        subjectName: subject.name,
                        matchedSubjectId: subject.id,
                        points: points,
                        halbjahrLabel: halbjahrLabel,
                        halbjahrId: halbjahrId,
                        confidence: points == nil ? .low : .medium,
                        isSelected: points != nil
                    ))
                }
            }
        }

        return ZeugnisScanResult(rows: rows, detectedHalbjahrLabel: halbjahrLabel)
    }

    // MARK: - Prüfungsplan

    static func parseExamPlan(lines: [String], subjects: [Subject]) -> ExamPlanScanResult {
        var rows: [ScannedExamRow] = []
        let knownNames = subjects.map(\.name) + Subject.presetNames
        let cal = Calendar.current

        for line in lines {
            let lower = line.lowercased()
            let kind: CalendarEventKind? = {
                if lower.contains("klausur") { return .klausur }
                if lower.contains("test") { return .test }
                if lower.contains("prüfung") || lower.contains("pruefung") { return .pruefung }
                if lower.contains("referat") { return .referat }
                return nil
            }()
            guard kind != nil || lower.contains("arbeit") else { continue }

            let subjectName = knownNames.first { line.localizedCaseInsensitiveContains($0) }
            let matched = subjects.first { s in
                guard let subjectName else { return false }
                return s.name.localizedCaseInsensitiveContains(subjectName)
            }
            let date = parseGermanDate(from: line, calendar: cal)
            let time = parseTime(from: line)
            var finalDate = date ?? Date()
            if let time {
                finalDate = cal.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: finalDate) ?? finalDate
            }

            let eventKind = kind ?? .sonstiges
            let title = [matched?.name ?? subjectName, eventKind.rawValue].compactMap { $0 }.joined(separator: " ")

            rows.append(ScannedExamRow(
                title: title.isEmpty ? line : title,
                subjectName: matched?.name ?? subjectName ?? "Unbekannt",
                matchedSubjectId: matched?.id,
                date: date != nil ? finalDate : nil,
                kind: eventKind,
                colorHex: matched?.colorHex ?? eventKind.defaultColor,
                confidence: (date != nil && matched != nil) ? .high : (date != nil || matched != nil ? .medium : .low),
                isSelected: date != nil
            ))
        }

        return ExamPlanScanResult(rows: rows)
    }

    // MARK: - Helpers

    private static func detectHalbjahrLabel(in text: String) -> String? {
        let patterns = ["13/1", "13/2", "12/1", "12/2", "Q1", "Q2", "EF"]
        return patterns.first { text.localizedCaseInsensitiveContains($0) }
    }

    private static func mapHalbjahrToId(_ label: String?) -> Int? {
        switch label?.uppercased() {
        case "12/1", "Q1", "EF": return 1
        case "12/2", "Q2": return 2
        case "13/1": return 3
        case "13/2": return 4
        default: return nil
        }
    }

    private static func extractPointValues(from line: String) -> [Int] {
        let pattern = #"\b(1[0-5]|[0-9])\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(line.startIndex..., in: line)
        return regex.matches(in: line, range: range).compactMap {
            guard let r = Range($0.range, in: line), let v = Int(line[r]) else { return nil }
            return (0...15).contains(v) ? v : nil
        }
    }

    private static func parseGermanDate(from line: String, calendar: Calendar) -> Date? {
        let pattern = #"\b(\d{1,2})\.(\d{1,2})\.(\d{2,4})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let dayR = Range(match.range(at: 1), in: line),
              let monthR = Range(match.range(at: 2), in: line),
              let yearR = Range(match.range(at: 3), in: line),
              let day = Int(line[dayR]),
              let month = Int(line[monthR]),
              var year = Int(line[yearR]) else { return nil }
        if year < 100 { year += 2000 }
        return calendar.date(from: DateComponents(year: year, month: month, day: day))
    }

    private static func parseTime(from line: String) -> (hour: Int, minute: Int)? {
        let pattern = #"\b(\d{1,2}):(\d{2})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let hR = Range(match.range(at: 1), in: line),
              let mR = Range(match.range(at: 2), in: line),
              let h = Int(line[hR]), let m = Int(line[mR]) else { return nil }
        return (h, m)
    }
}
