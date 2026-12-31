import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var snapshot: GestaltSnapshot?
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
        do {
            snapshot = try store.snapshot()
        } catch {
            snapshot = nil
            errorMessage = error.localizedDescription
        }
    }

    func reloadBackups() {
        backups = backupManager.list()
    }

    /// 生成待写入的 diff；有未回填占位值会提示
    func preparePlan() {
        guard let snapshot, let profile = selectedProfile else { return }
        do {
            plan = try store.plan(profile: profile, snapshot: snapshot)
            if !profile.unresolvedKeys.isEmpty {
                errorMessage = "档案里还有 \(profile.unresolvedKeys.count) 个占位值未回填，已跳过，不会写入。"
            }
            if plan.isEmpty {
                banner = "当前设备已经是该档案的目标值，无需写入。"
            } else {
                showConfirm = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 执行写入：取权 → 备份 → 渲染 → 原位写 → 读回校验 → 失败回滚
    func executeWrite() {
        guard let snapshot, !plan.isEmpty, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let providerImpl = router.provider(for: provider)
            try providerImpl.acquireAccess(to: GestaltStore.plistPath)

            let originalData = try store.loadData()
            let record = try backupManager.createBackup(from: originalData, snapshot: snapshot)
            reloadBackups()

            let rendered = try store.render(snapshot: snapshot, changes: plan)
            try InPlaceWriter.write(rendered, to: GestaltStore.plistPath)

            if InPlaceWriter.readBackMatches(rendered, at: GestaltStore.plistPath) {
                banner = "写入成功，已备份到 \(record.folderName)。请完整重启或 Respring 后验证。"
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
        do {
            let data = try backupManager.restoreData(for: record)
            try InPlaceWriter.write(data, to: GestaltStore.plistPath)
            banner = "已恢复备份 \(record.folderName)，请完整重启。"
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func respring() {
        Respring.perform()
        banner = "已发送 Respring（如未接入实现则无效果）"
    }
}
