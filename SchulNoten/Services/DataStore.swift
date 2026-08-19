import Foundation

@MainActor
final class DataStore {
    static let shared = DataStore()

    private let fileName = "schulnoten_data.json"
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent(fileName)
    }

    func load() -> AppData {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .empty
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try decoder.decode(AppData.self, from: data)
            if decoded.dataVersion < AppData.currentVersion {
                var migrated = decoded
                if migrated.absences.isEmpty && decoded.dataVersion < 4 {
                    migrated.absences = []
                }
                migrated.dataVersion = AppData.currentVersion
                return migrated
            }
            return decoded
        } catch {
            print("DataStore load error: \(error)")
            return .empty
        }
    }

    func save(_ data: AppData) {
        var toSave = data
        toSave.dataVersion = AppData.currentVersion
        do {
            let encoded = try encoder.encode(toSave)
            try encoded.write(to: fileURL, options: [.atomic])
        } catch {
            print("DataStore save error: \(error)")
        }
    }
}
