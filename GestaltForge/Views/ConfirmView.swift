import SwiftUI

struct ConfirmView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            GlassBackground()

            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange)
                Text("高风险写入确认")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("将修改 MobileGestalt 缓存，可能导致 Face ID / 听写失效或系统不稳定。写入前已自动备份，但仍请确认你已备份整机。写入后请完整重启设备。")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(app.plan) { c in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(c.title)
                                    .font(.caption.bold().monospaced())
                                    .foregroundStyle(.white)
                                Text("\(c.oldText)  →  \(c.newText)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .glassCard(cornerRadius: 16)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(maxHeight: 420)
                .scrollIndicators(.hidden)

                HStack(spacing: 10) {
                    Button("取消") {
                        app.plan = []
                        dismiss()
                    }
                    .buttonStyle(GlassButtonStyle())

                    Button("确认写入（\(app.plan.count) 项）") {
                        app.executeWrite()
                        dismiss()
                    }
                    .buttonStyle(GlassButtonStyle(prominent: true, tint: .red))
                    .disabled(app.busy)
                }
            }
            .padding(20)
        }
    }
}
