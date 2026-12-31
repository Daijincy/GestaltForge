import Foundation
import CryptoKit

enum GestaltError: LocalizedError {
    case fileUnreadable(String)
    case invalidPlist
    case missingCacheExtra
    case protectedKey(String)
    case vendorNotLinked(String)
    case verificationFailed
    case noBackup

    var errorDescription: String? {
        switch self {
        case .fileUnreadable(let p): return "无法读取：\(p)"
        case .invalidPlist: return "MobileGestalt 缓存不是合法 plist"
        case .missingCacheExtra: return "缓存里没有 CacheExtra 字典"
        case .protectedKey(let k): return "拒绝写入受保护键：\(k)"
        case .vendorNotLinked(let n): return "漏洞实现 \(n) 尚未接入（见 Vendor/README.md）"
        case .verificationFailed: return "写入后读回校验失败，已尝试回滚"
        case .noBackup: return "没有可用备份"
        }
    }
}

struct GestaltSnapshot {
    let root: [String: Any]
    let cacheExtra: [String: Any]
    let cacheData: Data?
    let cacheUUID: String?

    func rawValue(for key: MGKey) -> Any? {
        cacheExtra[key.hash]
    }

    func displayValue(for key: MGKey) -> String {
        guard let v = cacheExtra[key.hash] else { return "—" }
        if let b = v as? Bool { return b ? "true" : "false" }
        if let n = v as? NSNumber { return n.stringValue }
        if let s = v as? String { return s }
        return String(describing: v)
    }
}

struct Change: Identifiable {
    let key: MGKey
    let oldValue: Any?
    let newValue: Any
    var id: String { key.hash }

    var oldText: String { Self.text(oldValue) }
    var newText: String { Self.text(newValue) }

    private static func text(_ v: Any?) -> String {
        guard let v else { return "（无）" }
        if let b = v as? Bool { return b ? "true" : "false" }
        if let n = v as? NSNumber { return n.stringValue }
        if let s = v as? String { return s }
        return String(describing: v)
    }
}

final class GestaltStore {
    static let plistPath = "/private/var/mobile/Containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"

    func loadData() throws -> Data {
        guard let data = FileManager.default.contents(atPath: Self.plistPath) else {
            throw GestaltError.fileUnreadable(Self.plistPath)
        }
        return data
    }

    func snapshot() throws -> GestaltSnapshot {
        let data = try loadData()
        return try parse(data)
    }

    func parse(_ data: Data) throws -> GestaltSnapshot {
        var fmt = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: &fmt) as? [String: Any] else {
            throw GestaltError.invalidPlist
        }
        guard let extra = root["CacheExtra"] as? [String: Any] else {
            throw GestaltError.missingCacheExtra
        }
        return GestaltSnapshot(
            root: root,
            cacheExtra: extra,
            cacheData: root["CacheData"] as? Data,
            cacheUUID: root["CacheUUID"] as? String
        )
    }

    /// 生成逐键 diff，并拦截受保护键与未回填占位值
    func plan(profile: DeviceProfile, snapshot: GestaltSnapshot) throws -> [Change] {
        var changes: [Change] = []
        for (hash, value) in profile.values {
            if value.isPlaceholder { continue }
            if MGKeys.protectedKeys.contains(hash) { throw GestaltError.protectedKey(hash) }
            guard let key = MGKeys.all.first(where: { $0.hash == hash }) else { continue }
            let old = snapshot.rawValue(for: key)
            let new = value.plistValue
            if !Self.equal(old, new) {
                changes.append(Change(key: key, oldValue: old, newValue: new))
            }
        }
        return changes.sorted { $0.key.plain < $1.key.plain }
    }

    /// 应用 diff 并序列化为二进制 plist（CacheData / CacheUUID 原样保留）
    func render(snapshot: GestaltSnapshot, changes: [Change]) throws -> Data {
        var root = snapshot.root
        var extra = snapshot.cacheExtra
        for c in changes {
            if MGKeys.protectedKeys.contains(c.key.hash) { throw GestaltError.protectedKey(c.key.hash) }
            extra[c.key.hash] = c.newValue
        }
        root["CacheExtra"] = extra
        return try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static func equal(_ a: Any?, _ b: Any) -> Bool {
        switch (a, b) {
        case (nil, _): return false
        case (let x as Bool, let y as Bool): return x == y
        case (let x as NSNumber, let y as NSNumber): return x.isEqual(to: y)
        case (let x as String, let y as String): return x == y
        default: return false
        }
    }
}
