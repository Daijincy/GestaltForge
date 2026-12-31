import SwiftUI

struct StatusCardView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("设备状态")
                .font(.headline)

            if let s = app.snapshot {
                row("ProductType", s.displayValue(for: MGKeys.productType))
                row("HWModelStr", s.displayValue(for: MGKeys.hwModelStr))
                row("BoardId", s.displayValue(for: MGKeys.boardId))
                row("ChipID", s.displayValue(for: MGKeys.chipId))
                row("ModelNumber", s.displayValue(for: MGKeys.modelNumber))
                row("监管型号", s.displayValue(for: MGKeys.regulatoryModelNumber))
                Divider()
                row("RegionCode", s.displayValue(for: MGKeys.regionCode))
                row("RegionInfo", s.displayValue(for: MGKeys.regionInfo))
                row("green-tea", s.displayValue(for: MGKeys.greenTea))
                Divider()
                row("SiriMode", s.displayValue(for: MGKeys.siriMode))
                row("生成式模型能力", s.displayValue(for: MGKeys.supportsGenerativeModels))
                row("灵动岛/AOD", "\(s.displayValue(for: MGKeys.supportsDynamicIsland)) / \(s.displayValue(for: MGKeys.supportsAlwaysOnDisplay))")
                if let uuid = s.cacheUUID {
                    row("CacheUUID", String(uuid.prefix(12)) + "…")
                }
            } else {
                Text("读不到 MobileGestalt 缓存（可能未取得沙盒权限）")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08)))
        )
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 110, alignment: .leading)
            Spacer(minLength: 8)
            Text(value)
                .font(.caption.monospaced())
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }
}
