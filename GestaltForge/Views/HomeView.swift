import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        NavigationStack {
            ZStack {
                GlassBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        header
                        StatusCardView()
                        profileSection
                        actionSection
                        restartHint

                        if let banner = app.banner {
                            Text(banner)
                                .font(.footnote)
                                .foregroundStyle(.green)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .glassCard(cornerRadius: 18)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        AdvancedView()
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                    }
                }
            }
            .sheet(isPresented: $app.showConfirm) {
                ConfirmView()
            }
            .alert("出错了", isPresented: Binding(
                get: { app.errorMessage != nil },
                set: { if !$0 { app.errorMessage = nil } }
            )) {
                Button("好", role: .cancel) { app.errorMessage = nil }
            } message: {
                Text(app.errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image("Logo")
                .resizable()
                .scaledToFill()
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(.white.opacity(0.35), lineWidth: 1)
                )
                .shadow(color: .cyan.opacity(0.35), radius: 10, y: 4)

            VStack(alignment: .leading, spacing: 3) {
                Text("GestaltForge")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.white, .cyan.opacity(0.9), .purple.opacity(0.9)],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                Text("国行 iPhone 18 Pro Max · 全维度伪装工作台")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("目标机型档案")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                if let p = app.selectedProfile {
                    GlassTag(text: "\(p.appliedKeyCount) 项", color: .cyan)
                }
            }
            if app.profiles.isEmpty {
                Text("Bundle 里没有找到 Profiles/*.json")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Picker("选择档案", selection: $app.selectedProfileID) {
                    ForEach(app.profiles) { p in
                        Text(p.displayName).tag(Optional(p.id))
                    }
                }
                .pickerStyle(.menu)
                .tint(.cyan)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.15), lineWidth: 1))

                if let p = app.selectedProfile {
                    if p.unresolvedKeys.isEmpty {
                        Label("占位值已全部回填，可写入", systemImage: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else {
                        Label("还有 \(p.unresolvedKeys.count) 个占位值未回填（点击“准备写入”会列出）", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if let notes = p.notes {
                        Text(notes)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(18)
        .glassCard()
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            Button {
                app.preparePlan()
            } label: {
                Label("准备并确认写入 · \(app.selectedProfile?.displayName ?? "—")", systemImage: "wand.and.stars")
            }
            .buttonStyle(GlassButtonStyle(prominent: true, tint: .orange))

            HStack(spacing: 10) {
                Button {
                    app.attemptSandboxRead()
                } label: {
                    Label("申请沙盒权限", systemImage: "lock.open.fill")
                }
                .buttonStyle(GlassButtonStyle(tint: .cyan))

                Button {
                    app.refresh()
                    app.reloadBackups()
                } label: {
                    Label("重新读取", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(GlassButtonStyle(tint: .cyan))
            }

            Button {
                app.restoreLatestBackup()
            } label: {
                Label("恢复最近备份", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(GlassButtonStyle(tint: .pink))
        }
    }

    private var restartHint: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "power.circle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 3) {
                Text("写入后请完整重启设备")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text("长按电源键滑动关机，再开机即可生效；本工具不做注销 / Respring，也不需要打开「设置 → Siri」以外的额外步骤。")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(16)
        .glassCard(cornerRadius: 22)
    }
}
