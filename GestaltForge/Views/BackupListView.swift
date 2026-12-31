import SwiftUI

struct BackupListView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ZStack {
            GlassBackground()
            List {
                if app.backups.isEmpty {
                    Text("还没有备份")
                        .foregroundStyle(.secondary)
                        .glassSection()
                } else {
                    ForEach(app.backups) { b in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(b.createdAt.formatted(date: .numeric, time: .standard))
                                .font(.caption.bold())
                            Text("ProductType: \(b.productType ?? "—")  Region: \(b.regionInfo ?? "—")")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                            Text("sha256: \(b.sha256.prefix(16))…")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                            Button("恢复此备份") {
                                app.restore(b)
                            }
                            .buttonStyle(GlassButtonStyle(tint: .pink))
                            .font(.caption)
                        }
                        .padding(14)
                        .glassCard(cornerRadius: 18)
                        .glassSection()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .listStyle(.plain)
        }
        .navigationTitle("备份")
        .navigationBarTitleDisplayMode(.inline)
    }
}
