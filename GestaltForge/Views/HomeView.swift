import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.04, green: 0.07, blue: 0.16), Color(red: 0.02, green: 0.03, blue: 0.08)],
                    startPoint: .top, endPoint: .bottom
                ).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        StatusCardView()
                        profileSection
                        actionSection
                        if let banner = app.banner {
                            Text(banner)
                                .font(.footnote)
                                .foregroundStyle(.green)
                                .padding(.horizontal)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("GestaltForge")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        AdvancedView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $app.showConfirm) {
                ConfirmView()
            }
            .sheet(isPresented: $app.showRespring) {
                NeoSpringView()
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

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("目标机型档案")
                .font(.headline)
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
                .frame(maxWidth: .infinity, alignment: .leading)

                if let p = app.selectedProfile {
                    if p.unresolvedKeys.isEmpty {
                        Text("占位值已全部回填，可写入。")
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else {
                        Text("还有 \(p.unresolvedKeys.count) 个占位值未回填（点击“准备写入”会列出）。")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if let notes = p.notes {
                        Text(notes)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(cardBackground)
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            Button {
                app.attemptSandboxRead()
            } label: {
                Label("申请沙盒权限并重新读取", systemImage: "lock.open")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
            .tint(.cyan)

            Button {
                app.preparePlan()
            } label: {
                Text("一键写入 · \(app.selectedProfile?.displayName ?? "—")")
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)

            HStack {
                Button {
                    app.restoreLatestBackup()
                } label: {
                    Label("恢复最近备份", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    app.showRespring = true
                } label: {
                    Label("Respring", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Button {
                app.refresh()
                app.reloadBackups()
            } label: {
                Label("重新读取设备状态", systemImage: "arrow.triangle.2.circlepath")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)
            .font(.footnote)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08)))
    }
}
