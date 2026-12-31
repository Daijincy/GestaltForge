import Foundation

/// 预设里的一个值：JSON 里直接写 string / bool / int / 数组 / 字典。
indirect enum ProfileValue: Codable, Equatable {
    case string(String)
    case bool(Bool)
    case integer(Int)
    case array([ProfileValue])
    case dictionary([String: ProfileValue])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let b = try? c.decode(Bool.self) { self = .bool(b); return }
        if let i = try? c.decode(Int.self) { self = .integer(i); return }
        if let s = try? c.decode(String.self) { self = .string(s); return }
        if let a = try? c.decode([ProfileValue].self) { self = .array(a); return }
        if let d = try? c.decode([String: ProfileValue].self) { self = .dictionary(d); return }
        throw DecodingError.dataCorruptedError(in: c, debugDescription: "不支持的档案值类型")
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .bool(let b): try c.encode(b)
        case .integer(let i): try c.encode(i)
        case .array(let arr): try c.encode(arr)
        case .dictionary(let dict): try c.encode(dict)
        }
    }

    /// 转成可以直接塞进 plist 字典的 Any
    var plistValue: Any {
        switch self {
        case .string(let s): return s
        case .bool(let b): return b
        case .integer(let i): return i
        case .array(let arr): return arr.map { $0.plistValue }
        case .dictionary(let dict): return dict.mapValues { $0.plistValue }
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
        case .array(let arr): return "[" + arr.map(\.displayText).joined(separator: ", ") + "]"
        case .dictionary(let dict):
            return "{" + dict.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value.displayText)" }.joined(separator: ", ") + "}"
        }
    }
}

/// CacheData 二进制槽位里的三个布尔开关（对应 GestaltX 的 green-tea / not-green-tea / wapi）
struct CacheFlagOverrides: Codable, Equatable {
    var greenTea: Bool?
    var notGreenTea: Bool?
    var wapi: Bool?
}

struct DeviceProfile: Codable, Identifiable, Equatable {
    let id: String
    let displayName: String
    let notes: String?
    /// 键为混淆后的哈希（与 plist 里一致），值为目标值
    let values: [String: ProfileValue]
    /// 合并进 ArtworkTraits 字典的成员（如 ArtworkDeviceProductDescription 机型名 / ArtworkDeviceSubType 灵动岛布局）
    let artwork: [String: ProfileValue]?
    /// CacheData 槽位开关
    let cacheFlags: CacheFlagOverrides?
    /// 为 true 时按目标 ProductType 改写 CompatibleAppVariants 数组里的旧机型字符串（同 YumEdit applyExperimentFields）
    let rewriteCompatibleVariants: Bool?
    /// 是否同时写入 eligibility 的 GREYMATTER / CALCIUM 域（中国区 Apple 智能 / 千问）
    let chinaAI: Bool?

    var unresolvedKeys: [String] {
        var out = values.filter { $0.value.isPlaceholder }.map(\.key)
        out += (artwork ?? [:]).filter { $0.value.isPlaceholder }.map { "artwork:\($0.key)" }
        return out.sorted()
    }

    var appliedKeyCount: Int {
        values.filter { !$0.value.isPlaceholder }.count
            + (artwork?.filter { !$0.value.isPlaceholder }.count ?? 0)
            + ([cacheFlags?.greenTea, cacheFlags?.notGreenTea, cacheFlags?.wapi].compactMap { $0 }.count)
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
