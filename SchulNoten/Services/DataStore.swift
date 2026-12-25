import Foundation

final class DataStore {
    static let shared = DataStore()

    static let legacyFileName = "schulnoten_data.json"

    private var activeUserId: String?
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

    private init() {}

    func configure(userId: String?) {
        activeUserId = userId?.lowercased()
    }

    var activeUserFileName: String? {
        guard let activeUserId else { return nil }
        return Self.userFileName(for: activeUserId)
    }

    static func userFileName(for userId: String) -> String {
        "schulnoten_\(userId.lowercased()).json"
    }

    private var fileURL: URL {
        documentsDirectory.appendingPathComponent(currentFileName)
    }

    private var currentFileName: String {
        if let activeUserId {
            return Self.userFileName(for: activeUserId)
        }
        return Self.legacyFileName
    }

    private var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private var legacyFileURL: URL {
        documentsDirectory.appendingPathComponent(Self.legacyFileName)
    }

    func loadLegacySnapshot() -> AppData? {
        load(from: legacyFileURL)
    }

    func load() -> AppData {
        load(from: fileURL) ?? .empty
    }

    private func load(from url: URL) -> AppData? {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try decoder.decode(AppData.self, from: data)
            if decoded.dataVersion < AppData.currentVersion {
                var migrated = decoded
                AppDataMigration.migrate(&migrated, from: decoded.dataVersion)
                if !save(migrated, to: url) {
                    print("DataStore migration save failed – using migrated data in memory")
                }
                return migrated
            }
            return decoded
        } catch {
            print("DataStore load error: \(error)")
            let backupURL = url.deletingLastPathComponent()
                .appendingPathComponent("\(url.deletingPathExtension().lastPathComponent)_backup_\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: url, to: backupURL)
            return nil
        }
    }

    @discardableResult
    func save(_ data: AppData) -> Bool {
        save(data, to: fileURL)
    }

    @discardableResult
    private func save(_ data: AppData, to url: URL) -> Bool {
        var toSave = data
        toSave.dataVersion = AppData.currentVersion
        do {
            let encoded = try encoder.encode(toSave)
            try encoded.write(to: url, options: [.atomic])
            return true
        } catch {
            print("DataStore save error: \(error)")
            return false
        }
    }

    /// Copies legacy local data into the active user's file if needed.
    @discardableResult
    func migrateLegacyToActiveUserIfNeeded() -> AppData? {
        guard activeUserId != nil else { return nil }
        guard let legacy = loadLegacySnapshot(), FileManager.default.fileExists(atPath: legacyFileURL.path) else {
            return nil
        }
        var current = load()
        if current.subjects.isEmpty && current.grades.isEmpty {
            current = legacy
            save(current)
        }
        return current
    }
}
