import SwiftUI

struct FieldEditorView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ZStack {
            GlassBackground()
            List {
                if let s = app.snapshot {
                    section("硬件身份", MGKeys.identityGroup, s)
                    section("机型描述", MGKeys.descriptionGroup, s)
                    section("区域", MGKeys.regionGroup, s)
                    section("能力", MGKeys.capabilityGroup, s)
                    Section("受保护（禁止写入）") {
                        ForEach([
                            MGKeys.uniqueDeviceID, MGKeys.serialNumber, MGKeys.imei,
                            MGKeys.uniqueChipID, MGKeys.attestationUDID,
                        ]) { k in
                            VStack(alignment: .leading) {
                                Text(k.plain).font(.caption.bold())
                                Text(s.displayValue(for: k)).font(.caption2.monospaced()).foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                            .glassSection()
                        }
                    }
                    .glassSection()
                } else {
                    Text("无快照，先回首页刷新")
                        .foregroundStyle(.secondary)
                        .glassSection()
                }
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
        }
        .navigationTitle("字段查看")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, _ keys: [MGKey], _ s: GestaltSnapshot) -> some View {
        Section(title) {
            ForEach(keys) { k in
                VStack(alignment: .leading, spacing: 2) {
                    Text(k.plain).font(.caption.bold())
                    Text(k.hash).font(.caption2.monospaced()).foregroundStyle(.secondary)
                    Text(s.displayValue(for: k)).font(.caption.monospaced())
                        .textSelection(.enabled)
                }
                .padding(.vertical, 3)
                .glassSection()
            }
        }
        .glassSection()
    }
}
