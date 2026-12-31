import SwiftUI

struct ConfirmView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.red.opacity(0.92).ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 44))
                Text("高风险写入确认")
                    .font(.title2.bold())
                Text("将修改 MobileGestalt 缓存，可能导致 Face ID / 听写失效、系统不稳定甚至需要刷机恢复。写入前已自动备份，但仍请确认你已备份整机。")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(app.plan) { c in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(c.key.plain)  [\(c.key.hash.prefix(8))…]")
                                    .font(.caption.bold().monospaced())
                                Text("\(c.oldText)  →  \(c.newText)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.black.opacity(0.25))
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(maxHeight: 300)

                HStack {
                    Button("取消") {
                        app.plan = []
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)

                    Button("确认写入（\(app.plan.count) 项）") {
                        app.executeWrite()
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.black)
                    .disabled(app.busy)
                }
            }
            .foregroundStyle(.white)
            .padding()
        }
    }
}
