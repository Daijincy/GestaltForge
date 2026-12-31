import Foundation

/// Eligibility 相关文件（参考 Kyle-Ye/eligibility 与 Nugget 的 eligibility_tweak）。
/// 路径与结构随 iOS 版本可能变化，写入前务必先在真机导出核对。
final class EligibilityStore {
    static let cachePath = "/private/var/db/os_eligibility/eligibility.plist"
    static let oseEligibilityRoot = "/private/var/MobileAsset/AssetsV2/com_apple_MobileAsset_OSEligibility/purpose_auto"
    static let greymatterDomain = "OS_ELIGIBILITY_DOMAIN_GREYMATTER"

    enum EligibilityError: LocalizedError {
        case notFound(String)
        case malformed

        var errorDescription: String? {
            switch self {
            case .notFound(let p): return "未找到：\(p)"
            case .malformed: return "eligibility 文件结构无法解析"
            }
        }
    }

    /// 列出 OSEligibility 的 asset 目录（每个目录下都有 AssetData/Config.plist）
    func configPlistURLs() throws -> [URL] {
        let root = URL(fileURLWithPath: Self.oseEligibilityRoot)
        guard let dirs = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
            throw EligibilityError.notFound(Self.oseEligibilityRoot)
        }
        return dirs
            .map { $0.appendingPathComponent("AssetData/Config.plist") }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    func loadConfig(at url: URL) throws -> [String: Any] {
        guard let data = try? Data(contentsOf: url) else { throw EligibilityError.notFound(url.path) }
        var fmt = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: &fmt) as? [String: Any] else {
            throw EligibilityError.malformed
        }
        return root
    }

    /// 参考 Nugget：把目标 region code 加进相应 domain 的 policy 白名单。
    /// 注意：iOS 27.3 国行千问的 domain/policy 结构需要真机核对，这里只给出框架。
    func configContainsRegion(_ region: String, domain: String, root: [String: Any]) -> Bool {
        guard let d = root[domain] as? [String: Any],
              let policies = d["Policies"] as? [[String: Any]] else { return false }
        for p in policies {
            for (_, v) in p {
                if let arr = v as? [String], arr.contains(region) { return true }
            }
        }
        return false
    }

    func loadEligibilityCache() throws -> [String: Any] {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: Self.cachePath)) else {
            throw EligibilityError.notFound(Self.cachePath)
        }
        var fmt = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: &fmt) as? [String: Any] else {
            throw EligibilityError.malformed
        }
        return root
    }

    func isGreymatterEligible(in cache: [String: Any]) -> Bool {
        guard let d = cache[Self.greymatterDomain] as? [String: Any],
              let answer = d["os_eligibility_answer_t"] as? Int else { return false }
        return answer == 4
    }
}
