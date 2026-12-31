import Foundation

/// App Group 里的唯一状态源：记录与间隔写在同一个文件，主 App 与小组件同源读取。
public struct LitterState: Codable, Equatable {
    public var records: [CatLitterRecord]
    public var intervalDays: Int
    public var updatedAt: Date

    public init(records: [CatLitterRecord] = [], intervalDays: Int = LitterStore.defaultIntervalDays, updatedAt: Date = Date()) {
        self.records = records
        self.intervalDays = intervalDays
        self.updatedAt = updatedAt
    }
}

public enum LitterStateFile {
    public static let fileName = "catlitter-state.json"
    public static let legacyRecordsName = "catlitter-records.json"

    public static var container: URL {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) {
            return shared
        }
        return URL(fileURLWithPath: NSTemporaryDirectory())
    }

    public static var url: URL {
        container.appendingPathComponent(fileName)
    }

    public static var legacyRecordsURL: URL {
        container.appendingPathComponent(legacyRecordsName)
    }

    public static func read() -> LitterState? {
        if let data = try? Data(contentsOf: url),
           let state = try? JSONDecoder().decode(LitterState.self, from: data) {
            return state
        }
        // 旧版本只存了记录数组，这里兜一层。
        if let data = try? Data(contentsOf: legacyRecordsURL),
           let records = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            return LitterState(records: records, intervalDays: LitterStore.defaultIntervalDays, updatedAt: Date())
        }
        return nil
    }

    @discardableResult
    public static func write(_ state: LitterState) -> Bool {
        guard let data = try? JSONEncoder().encode(state) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
