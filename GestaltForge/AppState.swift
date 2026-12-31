import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var snapshot: GestaltSnapshot?
    @Published var liveValues: [String: String] = [:]
    @Published var readError: String?
    @Published var profiles: [DeviceProfile] = ProfileStore.loadBundled()
    @Published var selectedProfileID: String?
    @Published var provider: ProviderKind = .splork
    @Published var plan: [Change] = []
    @Published var backups: [BackupRecord] = []
    @Published var errorMessage: String?
    @Published var banner: String?
    @Published var busy = false
    @Published var showConfirm = false

    private let store = GestaltStore()
    private let backupManager = BackupManager()
    private let router = ProviderRouter()

    init() {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        provider = ProviderKind.recommended(for: v)
        refresh()
        reloadBackups()
        selectedProfileID = profiles.first?.id
    }

    var selectedProfile: DeviceProfile? {
        profiles.first { $0.id == selectedProfileID }
    }

    func refresh() {
        // 1) 走缓存文件（需要沙盒权限）
        do {
            snapshot = try store.snapshot()
            readError = nil
        } catch {
            snapshot = nil
            readError = error.localizedDescription
        }
        // 2) 兜底：libMobileGestalt 只读能力值，不需要逃逸
        liveValues = MGQuery.liveValues()
        if snapshot == nil && !MGQuery.isAvailable {
            readError = (readError ?? "") + "（MGCopyAnswer 也不可用）"
        }
    }

    /// 仅在没有缓存快照时用于展示
    func liveDisplay(for key: MGKey) -> String {
        liveValues[key.hash] ?? "—"
    }

    /// 主动尝试申请沙盒权限（调用当前选择的漏洞路线）
    func attemptSandboxRead() {
        do {
            let providerImpl = router.provider(for: provider)
            try providerImpl.acquireAccess(to: GestaltStore.plistPath)
            refresh()
            if snapshot == nil {
                errorMessage = readError ?? "已取权但仍读不到缓存"
            } else {
                banner = "已取得缓存读写权限。"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var hasCacheAccess: Bool { snapshot != nil }

    func reloadBackups() {
        backups = backupManager.list()
    }

    /// 生成待写入的 diff；有未回填占位值会提示
    func preparePlan() {
        guard let snapshot else {
            errorMessage = "当前还读不到 MobileGestalt 缓存，需要先取得沙盒权限（接入漏洞实现后点“申请沙盒权限”）。"
            return
        }
        guard let profile = selectedProfile else { return }
        do {
            plan = try store.plan(profile: profile, snapshot: snapshot)
            if !profile.unresolvedKeys.isEmpty {
                errorMessage = "档案里还有 \(profile.unresolvedKeys.count) 个占位值未回填，已跳过，不会写入。"
            }
            if plan.isEmpty {
                banner = "当前设备已经是该档案的目标值，无需写入。"
            } else {
                if profile.cacheFlags != nil && !snapshot.knownCacheLayoutMatches {
                    banner = "提示：CacheData 布局与已知基线不一致，green-tea / not-green-tea / wapi 槽位开关会被跳过。"
                }
                showConfirm = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 执行写入：取权 → 重读最新缓存 → 重新生成并确认 diff → 备份 → 渲染 → 原位写 → 读回校验 → 失败回滚
    func executeWrite() {
        guard !plan.isEmpty, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let providerImpl = router.provider(for: provider)
            try providerImpl.acquireAccess(to: GestaltStore.plistPath)

            // 取权后重新读取磁盘上的最新缓存，避免用旧快照覆盖
            let originalData = try store.loadData()
            let freshSnapshot = try store.parse(originalData)
            snapshot = freshSnapshot

            if let profile = selectedProfile {
                let freshPlan = try store.plan(profile: profile, snapshot: freshSnapshot)
                if freshPlan.isEmpty {
                    plan = []
                    banner = "当前设备已经是该档案的目标值，无需写入。"
                    return
                }
                plan = freshPlan
            }

            let record = try backupManager.createBackup(from: originalData, snapshot: freshSnapshot)
            reloadBackups()

            let rendered = try store.render(snapshot: freshSnapshot, changes: plan)
            try InPlaceWriter.write(rendered, to: GestaltStore.plistPath)

            if InPlaceWriter.readBackMatches(rendered, at: GestaltStore.plistPath) {
                var eligSummary = ""
                if selectedProfile?.chinaAI == true {
                    let results = EligibilityStore().applyChinaAI(grant: { VendorBridge.shared.grant(path: $0) })
                    for r in results {
                        if let original = r.originalData {
                            try? backupManager.saveCompanion(record: record, name: (r.path as NSString).lastPathComponent, data: original)
                        }
                    }
                    eligSummary = " Eligibility：" + results.map { r in
                        let name = (r.path as NSString).lastPathComponent
                        return "\(name) \(r.ok ? "已写入" : "未写入（\(r.message)）")"
                    }.joined(separator: "；") + "。"
                }
                banner = "写入成功，已备份到 \(record.folderName)。\(eligSummary)请完整重启设备后生效。"
                plan = []
                refresh()
            } else {
                // 校验失败：尝试回滚
                try? InPlaceWriter.write(originalData, to: GestaltStore.plistPath)
                throw GestaltError.verificationFailed
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restoreLatestBackup() {
        guard let record = backupManager.latest() else {
            errorMessage = GestaltError.noBackup.localizedDescription
            return
        }
        restore(record)
    }

    func restore(_ record: BackupRecord) {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            // 先按当前路由取沙盒权限；App 重启后尚未取权时直接写会失败
            let providerImpl = router.provider(for: provider)
            try providerImpl.acquireAccess(to: GestaltStore.plistPath)

            let data = try backupManager.restoreData(for: record)
            try InPlaceWriter.write(data, to: GestaltStore.plistPath)
            if !InPlaceWriter.readBackMatches(data, at: GestaltStore.plistPath) {
                throw GestaltError.verificationFailed
            }
            plan = []
            banner = "已恢复备份 \(record.folderName)，请完整重启。"
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
