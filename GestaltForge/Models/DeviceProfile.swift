import Foundation

/// 预设里的一个值：JSON 里直接写 string / bool / int。
enum ProfileValue: Codable, Equatable {
    case string(String)
    case bool(Bool)
    case integer(Int)

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let b = try? c.decode(Bool.self) { self = .bool(b); return }
        if let i = try? c.decode(Int.self) { self = .integer(i); return }
        let s = try c.decode(String.self)
        self = .string(s)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .bool(let b): try c.encode(b)
        case .integer(let i): try c.encode(i)
        }
    }

    /// 转成可以直接塞进 plist 字典的 Any
    var plistValue: Any {
        switch self {
        case .string(let s): return s
        case .bool(let b): return b
        case .integer(let i): return i
        }
    }

    /// 未填写的占位值
    var isPlaceholder: Bool {
        if case .string(let s) = self {
            return s.hasPrefix("<") && s.hasSuffix(">")
        }
        return false
    }

    var displayText: String {
        switch self {
        case .string(let s): return s
        case .bool(let b): return b ? "true" : "false"
        case .integer(let i): return String(i)
        }
    }
}

struct DeviceProfile: Codable, Identifiable, Equatable {
    let id: String
    let displayName: String
    let notes: String?
    /// 键为混淆后的哈希（与 plist 里一致），值为目标值
    let values: [String: ProfileValue]

    var unresolvedKeys: [String] {
        values.filter { $0.value.isPlaceholder }.map(\.key).sorted()
    }

    func mgKey(for hash: String) -> MGKey? {
        MGKeys.all.first { $0.hash == hash }
    }
}

enum ProfileStore {
    /// 读取 Bundle 里 Resources/Profiles/*.json（兼容 Xcode 把资源拍平到根目录的情况）
    static func loadBundled() -> [DeviceProfile] {
        let sub = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "Profiles") ?? []
        let flat = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        var seen = Set<String>()
        let urls = (sub + flat).filter { seen.insert($0.lastPathComponent).inserted }
        let decoder = JSONDecoder()
        return urls.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? decoder.decode(DeviceProfile.self, from: data)
        }
        .sorted { $0.displayName < $1.displayName }
    }
}
