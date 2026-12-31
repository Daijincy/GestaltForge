import Foundation

struct BackupRecord: Codable, Identifiable {
    var id: UUID
    var createdAt: Date
    var folderName: String
    var sha256: String
    var productType: String?
    var regionInfo: String?
}

final class BackupManager {
    private let fm = FileManager.default
    private let root: URL

    init() {
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        root = docs.appendingPathComponent("GestaltBackups", isDirectory: true)
    }

    private var metaURL: URL { root.appendingPathComponent("index.json") }

    func createBackup(from data: Data, snapshot: GestaltSnapshot) throws -> BackupRecord {
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let formatter = ISO8601DateFormatter()
        let name = formatter.string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let folder = root.appendingPathComponent(name, isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appendingPathComponent("com.apple.MobileGestalt.plist"))

        let record = BackupRecord(
            id: UUID(),
            createdAt: Date(),
            folderName: name,
            sha256: GestaltStore.sha256(data),
            productType: snapshot.cacheExtra[MGKeys.productType.hash] as? String,
            regionInfo: snapshot.cacheExtra[MGKeys.regionInfo.hash] as? String
        )
        try save(record)
        return record
    }

    /// 把 Eligibility 等配套文件原件存进同一个备份文件夹，便于回滚/排查
    func saveCompanion(record: BackupRecord, name: String, data: Data) throws {
        let folder = root.appendingPathComponent(record.folderName, isDirectory: true)
            .appendingPathComponent("Companion", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appendingPathComponent(name))
    }

    func list() -> [BackupRecord] {
        guard let data = try? Data(contentsOf: metaURL),
              let records = try? JSONDecoder().decode([BackupRecord].self, from: data) else { return [] }
        return records.sorted { $0.createdAt > $1.createdAt }
    }

    func latest() -> BackupRecord? { list().first }

    func restoreData(for record: BackupRecord) throws -> Data {
        let url = root.appendingPathComponent(record.folderName).appendingPathComponent("com.apple.MobileGestalt.plist")
        guard let data = try? Data(contentsOf: url) else { throw GestaltError.noBackup }
        return data
    }

    /// 导出备份目录到 Files（便于用户自己再存一份到电脑/AirDrop）
    func backupFolderURL() -> URL { root }

    private func save(_ record: BackupRecord) throws {
        var records = list()
        records.append(record)
        let data = try JSONEncoder().encode(records)
        try data.write(to: metaURL)
    }
}
