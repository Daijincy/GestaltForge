import Foundation

/// Eligibility 相关文件（参考 Nugget eligibility_tweak.py 的 AITweak 与 Kyle-Ye/eligibility）。
/// 写入需要沙盒权限：优先走 hotd0g 的 hd_grant(path) 申请该路径的 scope，失败则报错但不影响 MG 写入。
final class EligibilityStore {
    static let eligibilitydPath = "/private/var/db/eligibilityd/eligibility.plist"
    static let osEligibilityPath = "/private/var/db/os_eligibility/eligibility.plist"
    static let oseEligibilityRoot = "/private/var/MobileAsset/AssetsV2/com_apple_MobileAsset_OSEligibility/purpose_auto"
    static let greymatterDomain = "OS_ELIGIBILITY_DOMAIN_GREYMATTER"
    static let calciumDomain = "OS_ELIGIBILITY_DOMAIN_CALCIUM"

    /// GREYMATTER 域里需要判定为已满足（3）的输入项（同 Nugget AITweak）
    static let greymatterInputs = [
        "OS_ELIGIBILITY_INPUT_DEVICE_LANGUAGE",
        "OS_ELIGIBILITY_INPUT_DEVICE_REGION_CODE",
        "OS_ELIGIBILITY_INPUT_EXTERNAL_BOOT_DRIVE",
        "OS_ELIGIBILITY_INPUT_GENERATIVE_MODEL_SYSTEM",
        "OS_ELIGIBILITY_INPUT_SHARED_IPAD",
        "OS_ELIGIBILITY_INPUT_SIRI_LANGUAGE",
    ]

    /// 可被 MG 写入流程调用的路径列表（按优先级）
    static var targetPaths: [String] { [eligibilitydPath, osEligibilityPath] }

    struct WriteResult {
        let path: String
        let ok: Bool
        let message: String
        let originalData: Data?
    }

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

    // MARK: - 读

    func configPlistURLs() throws -> [URL] {
        let root = URL(fileURLWithPath: Self.oseEligibilityRoot)
        guard let dirs = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
            throw EligibilityError.notFound(Self.oseEligibilityRoot)
        }
        return dirs
            .map { $0.appendingPathComponent("AssetData/Config.plist") }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func readPlist(at url: URL) throws -> [String: Any] {
        guard let data = try? Data(contentsOf: url) else { throw EligibilityError.notFound(url.path) }
        var fmt = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: &fmt) as? [String: Any] else {
            throw EligibilityError.malformed
        }
        return root
    }

    func loadConfig(at url: URL) throws -> [String: Any] { try readPlist(at: url) }
    func loadEligibilityCache() throws -> [String: Any] { try readPlist(at: URL(fileURLWithPath: Self.osEligibilityPath)) }

    func isGreymatterEligible(in cache: [String: Any]) -> Bool {
        guard let d = cache[Self.greymatterDomain] as? [String: Any],
              let answer = d["os_eligibility_answer_t"] as? Int else { return false }
        return answer == 4
    }

    // MARK: - 写（中国区 Apple 智能 / 千问 所需域）

    /// 在已有 plist 上原地合并 GREYMATTER / CALCIUM 域，其他域保持不变（比整份替换 Nugget 模板安全）
    static func patchedRoot(_ root: [String: Any]) -> [String: Any] {
        var r = root

        var gm = (r[Self.greymatterDomain] as? [String: Any]) ?? [:]
        gm["os_eligibility_answer_source_t"] = 1
        gm["os_eligibility_answer_t"] = 4
        var gmStatus = (gm["status"] as? [String: Any]) ?? [:]
        for input in greymatterInputs { gmStatus[input] = 3 }
        gm["status"] = gmStatus
        var gmContext = (gm["context"] as? [String: Any]) ?? [:]
        gmContext["OS_ELIGIBILITY_CONTEXT_ELIGIBLE_DEVICE_LANGUAGES"] = [["en", "zh"]]
        gm["context"] = gmContext
        r[Self.greymatterDomain] = gm

        var ca = (r[Self.calciumDomain] as? [String: Any]) ?? [:]
        ca["os_eligibility_answer_source_t"] = 1
        ca["os_eligibility_answer_t"] = 2
        var caStatus = (ca["status"] as? [String: Any]) ?? [:]
        caStatus["OS_ELIGIBILITY_INPUT_CHINA_CELLULAR"] = 2
        ca["status"] = caStatus
        r[Self.calciumDomain] = ca

        return r
    }

    private func writePlist(_ root: [String: Any], to path: String, originalData: Data?) throws -> WriteResult {
        let data = try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
        try InPlaceWriter.write(data, to: path)
        guard let back = FileManager.default.contents(atPath: path),
              let check = try? PropertyListSerialization.propertyList(from: back, options: [], format: nil) as? [String: Any],
              let gm = check[Self.greymatterDomain] as? [String: Any],
              (gm["os_eligibility_answer_t"] as? Int) == 4 else {
            throw GestaltError.verificationFailed
        }
        return WriteResult(path: path, ok: true, message: "GREYMATTER=4 / CALCIUM=2 已写入", originalData: originalData)
    }

    /// 执行写入：对每个存在的 eligibility 文件做读→合并→写→读回校验；读不到时先尝试 hd_grant(path)
    func applyChinaAI(grant: (String) -> Bool) -> [WriteResult] {
        var results: [WriteResult] = []
        let fm = FileManager.default
        for path in Self.targetPaths {
            guard fm.fileExists(atPath: path) else {
                results.append(WriteResult(path: path, ok: false, message: "文件不存在，已跳过", originalData: nil))
                continue
            }
            var original: Data? = fm.contents(atPath: path)
            if original == nil {
                _ = grant(path)
                original = fm.contents(atPath: path)
            }
            guard let originalData = original else {
                results.append(WriteResult(path: path, ok: false, message: "无读取权限（grant 失败）", originalData: nil))
                continue
            }
            do {
                var fmt = PropertyListSerialization.PropertyListFormat.binary
                guard let root = try PropertyListSerialization.propertyList(from: originalData, options: [], format: &fmt) as? [String: Any] else {
                    results.append(WriteResult(path: path, ok: false, message: "不是合法 plist", originalData: originalData))
                    continue
                }
                let patched = Self.patchedRoot(root)
                if let result = try? writePlist(patched, to: path, originalData: originalData) {
                    results.append(result)
                } else {
                    results.append(WriteResult(path: path, ok: false, message: "写入失败（权限不足或校验失败）", originalData: originalData))
                }
            } catch {
                results.append(WriteResult(path: path, ok: false, message: error.localizedDescription, originalData: originalData))
            }
        }
        return results
    }
}
