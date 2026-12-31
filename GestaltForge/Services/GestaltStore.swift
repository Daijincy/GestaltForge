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
    case cacheLayoutMismatch
    case unknownKey(String)

    var errorDescription: String? {
        switch self {
        case .fileUnreadable(let p): return "无法读取：\(p)"
        case .invalidPlist: return "MobileGestalt 缓存不是合法 plist"
        case .missingCacheExtra: return "缓存里没有 CacheExtra 字典"
        case .protectedKey(let k): return "拒绝写入受保护键：\(k)"
        case .vendorNotLinked(let n): return "漏洞实现 \(n) 尚未接入（见 Vendor/README.md）"
        case .verificationFailed: return "写入后读回校验失败，已尝试回滚"
        case .noBackup: return "没有可用备份"
        case .cacheLayoutMismatch: return "CacheData 布局与已知基线不匹配，已跳过槽位开关（green-tea / not-green-tea / wapi）"
        case .unknownKey(let k): return "档案里有未在 MGKeys 中定义的键（会被跳过，已拒绝写入）：\(k)"
        }
    }
}

struct GestaltSnapshot {
    let root: [String: Any]
    let cacheExtra: [String: Any]
    let cacheData: Data?
    let cacheUUID: String?
    /// 运行时扫描 libMobileGestalt 镜像解析出的 CacheData 布局（失败则退回 GestaltX 基线）
    let cacheLayout: CacheLayout?

    var artwork: [String: Any] {
        cacheExtra[MGKeys.artworkTraits.hash] as? [String: Any] ?? [:]
    }

    var knownCacheLayoutMatches: Bool { cacheLayout != nil }

    var cacheFlags: CacheFlags? {
        guard let data = cacheData, let layout = cacheLayout else { return nil }
        return CacheDataPatcher.currentFlags(in: data, layout: layout)
    }

    func rawValue(for key: MGKey) -> Any? {
        cacheExtra[key.hash]
    }

    func displayValue(for key: MGKey) -> String {
        guard let v = cacheExtra[key.hash] else { return "—" }
        return Self.text(v) ?? String(describing: v)
    }

    static func text(_ v: Any?) -> String? {
        guard let v else { return nil }
        if let b = v as? Bool { return b ? "true" : "false" }
        if let n = v as? NSNumber { return n.stringValue }
        if let s = v as? String { return s }
        if let arr = v as? [Any] { return "[" + arr.map { text($0) ?? "?" }.joined(separator: ", ") + "]" }
        if let d = v as? [String: Any] {
            return "{" + d.sorted { $0.key < $1.key }.map { "\($0.key): \(text($0.value) ?? "?")" }.joined(separator: ", ") + "}"
        }
        return String(describing: v)
    }
}

struct Change: Identifiable {
    enum Target {
        case extra(MGKey, Any)
        case artworkMember(String, Any)
        case cacheFlag(name: String, value: Bool)
        /// 仅用于写入前的确认展示；实际写入在 AppState.executeWrite 的 Eligibility 步骤完成
        case eligibility(domain: String)
    }

    let target: Target
    let id: String
    let title: String
    let oldText: String
    let newText: String
}

final class GestaltStore {
    static let plistPath = "/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"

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
        let cacheData = root["CacheData"] as? Data
        let cacheUUID = root["CacheUUID"] as? String
        return GestaltSnapshot(
            root: root,
            cacheExtra: extra,
            cacheData: cacheData,
            cacheUUID: cacheUUID,
            cacheLayout: CacheLayout.resolve(cacheUUID: cacheUUID, data: cacheData)
        )
    }

    /// 生成逐键 diff：CacheExtra 键 + ArtworkTraits 成员 + CacheData 槽位开关
    func plan(profile: DeviceProfile, snapshot: GestaltSnapshot) throws -> [Change] {
        var changes: [Change] = []

        // 1) CacheExtra 键值
        for (hash, value) in profile.values {
            if value.isPlaceholder { continue }
            if MGKeys.protectedKeys.contains(hash) { throw GestaltError.protectedKey(hash) }
            guard let key = MGKeys.all.first(where: { $0.hash == hash }) else {
                throw GestaltError.unknownKey(hash)
            }
            let old = snapshot.rawValue(for: key)
            let new = value.plistValue
            if !Self.equal(old, new) {
                changes.append(Change(
                    target: .extra(key, new),
                    id: "extra:\(hash)",
                    title: "\(key.plain)  [\(hash.prefix(8))…]",
                    oldText: Self.text(old) ?? "（无）",
                    newText: Self.text(new) ?? "?"
                ))
            }
        }

        // 1b) CompatibleAppVariants 数组里的旧机型字符串改写为目标 ProductType（同 YumEdit）
        if profile.rewriteCompatibleVariants == true,
           let productValue = profile.values[MGKeys.productType.hash],
           case .string(let newProduct) = productValue,
           let oldProduct = snapshot.cacheExtra[MGKeys.productType.hash] as? String,
           oldProduct != newProduct,
           let variants = snapshot.cacheExtra[MGKeys.compatibleAppVariants.hash] as? [String],
           variants.contains(oldProduct) {
            let updated = variants.map { $0 == oldProduct ? newProduct : $0 }
            changes.append(Change(
                target: .extra(MGKeys.compatibleAppVariants, updated),
                id: "extra:\(MGKeys.compatibleAppVariants.hash)",
                title: "CompatibleAppVariants  [\(MGKeys.compatibleAppVariants.hash.prefix(8))…]",
                oldText: Self.text(variants) ?? "?",
                newText: Self.text(updated) ?? "?"
            ))
        }

        // 2) ArtworkTraits 字典成员（机型名 / 灵动岛布局）
        if let artwork = profile.artwork {
            for (member, value) in artwork {
                if value.isPlaceholder { continue }
                let old = snapshot.artwork[member]
                let new = value.plistValue
                if !Self.equal(old, new) {
                    changes.append(Change(
                        target: .artworkMember(member, new),
                        id: "artwork:\(member)",
                        title: "\(member)  [ArtworkTraits]",
                        oldText: Self.text(old) ?? "（无）",
                        newText: Self.text(new) ?? "?"
                    ))
                }
            }
        }

        // 3) CacheData 二进制槽位（green-tea / not-green-tea / wapi），布局不匹配时跳过
        if let flags = profile.cacheFlags, let data = snapshot.cacheData, let layout = snapshot.cacheLayout,
           let current = CacheDataPatcher.currentFlags(in: data, layout: layout) {
            func addFlag(name: String, old: Bool, new: Bool?) {
                guard let new, old != new else { return }
                changes.append(Change(
                    target: .cacheFlag(name: name, value: new),
                    id: "cache:\(name)",
                    title: "\(name)  [CacheData]",
                    oldText: old ? "true" : "false",
                    newText: new ? "true" : "false"
                ))
            }
            addFlag(name: "green-tea", old: current.greenTea, new: flags.greenTea)
            addFlag(name: "not-green-tea", old: current.notGreenTea, new: flags.notGreenTea)
            if let oldWapi = current.wapi {
                addFlag(name: "wapi", old: oldWapi, new: flags.wapi)
            }
        }

        // 4) Eligibility（中国区 Apple 智能 / 千问）：只做确认展示，写入由 EligibilityStore 完成
        if profile.chinaAI == true {
            changes.append(Change(
                target: .eligibility(domain: EligibilityStore.greymatterDomain),
                id: "eligibility:greymatter",
                title: "Eligibility GREYMATTER / CALCIUM  [eligibilityd]",
                oldText: "当前值",
                newText: "GREYMATTER answer=4, CALCIUM answer=2"
            ))
        }

        return changes.sorted { $0.title < $1.title }
    }

    /// 应用 diff 并序列化为二进制 plist
    func render(snapshot: GestaltSnapshot, changes: [Change]) throws -> Data {
        var root = snapshot.root
        var extra = snapshot.cacheExtra
        var artwork = snapshot.artwork
        var cacheData = snapshot.cacheData
        var artworkDirty = false
        var green: Bool? = nil
        var notGreen: Bool? = nil
        var wapi: Bool? = nil

        for c in changes {
            switch c.target {
            case .extra(let key, let value):
                if MGKeys.protectedKeys.contains(key.hash) { throw GestaltError.protectedKey(key.hash) }
                extra[key.hash] = value
            case .artworkMember(let member, let value):
                artwork[member] = value
                artworkDirty = true
            case .eligibility:
                break
            case .cacheFlag(let name, let value):
                switch name {
                case "green-tea": green = value
                case "not-green-tea": notGreen = value
                case "wapi": wapi = value
                default: break
                }
            }
        }
        if artworkDirty {
            extra[MGKeys.artworkTraits.hash] = artwork
        }
        root["CacheExtra"] = extra

        if green != nil || notGreen != nil || wapi != nil {
            guard let data = cacheData, let layout = snapshot.cacheLayout else {
                throw GestaltError.cacheLayoutMismatch
            }
            cacheData = try CacheDataPatcher.patch(data, layout: layout, greenTea: green, notGreenTea: notGreen, wapi: wapi)
            root["CacheData"] = cacheData
        }

        return try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func text(_ v: Any?) -> String? {
        GestaltSnapshot.text(v)
    }

    private static func equal(_ a: Any?, _ b: Any) -> Bool {
        switch (a, b) {
        case (nil, _): return false
        case (let x as Bool, let y as Bool): return x == y
        case (let x as NSNumber, let y as NSNumber): return x.isEqual(to: y)
        case (let x as String, let y as String): return x == y
        case (let x as [Any], let y as [Any]):
            guard x.count == y.count else { return false }
            return zip(x, y).allSatisfy { equal($0.0, $0.1) }
        case (let x as [String: Any], let y as [String: Any]):
            guard x.count == y.count else { return false }
            return x.allSatisfy { k, v in y[k].map { equal(v, $0) } ?? false }
        default: return false
        }
    }
}
