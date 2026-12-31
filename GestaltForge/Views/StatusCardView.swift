import SwiftUI

struct StatusCardView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("设备状态")
                    .font(.headline)
                Spacer()
                Text(app.snapshot != nil ? "缓存直读" : "libMobileGestalt 只读")
                    .font(.caption2)
                    .foregroundStyle(app.snapshot != nil ? .green : .orange)
            }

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
                if let flags = s.cacheFlags {
                    row("green-tea / not-green-tea", "\(flags.greenTea ? "true" : "false") / \(flags.notGreenTea ? "true" : "false")")
                    row("wapi", flags.wapi.map { $0 ? "true" : "false" } ?? "—")
                } else {
                    row("CacheData 槽位", "布局未匹配，未读取")
                }
                row("机型名称", (s.artwork["ArtworkDeviceProductDescription"] as? String) ?? s.displayValue(for: MGKeys.marketingName))
                Divider()
                row("SiriMode", s.displayValue(for: MGKeys.siriMode))
                row("生成式模型能力", s.displayValue(for: MGKeys.supportsGenerativeModels))
                row("灵动岛/AOD", "\(s.displayValue(for: MGKeys.supportsDynamicIsland)) / \(s.displayValue(for: MGKeys.supportsAlwaysOnDisplay))")
                if let uuid = s.cacheUUID {
                    row("CacheUUID", String(uuid.prefix(12)) + "…")
                }
            } else {
                // 兜底：MGCopyAnswer，只能读部分键
                row("ProductType", app.liveDisplay(for: MGKeys.productType))
                row("HWModelStr", app.liveDisplay(for: MGKeys.hwModelStr))
                row("BoardId", app.liveDisplay(for: MGKeys.boardId))
                row("ChipID", app.liveDisplay(for: MGKeys.chipId))
                row("ModelNumber", app.liveDisplay(for: MGKeys.modelNumber))
                row("监管型号", app.liveDisplay(for: MGKeys.regulatoryModelNumber))
                Divider()
                row("RegionCode", app.liveDisplay(for: MGKeys.regionCode))
                row("RegionInfo", app.liveDisplay(for: MGKeys.regionInfo))
                row("机型名称", app.liveDisplay(for: MGKeys.marketingName))
                Divider()
                row("SiriMode", app.liveDisplay(for: MGKeys.siriMode))
                row("生成式模型能力", app.liveDisplay(for: MGKeys.supportsGenerativeModels))
                row("灵动岛/AOD", "\(app.liveDisplay(for: MGKeys.supportsDynamicIsland)) / \(app.liveDisplay(for: MGKeys.supportsAlwaysOnDisplay))")

                if let err = app.readError {
                    Text("缓存文件不可读（未取得沙盒权限）：\(err)")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .textSelection(.enabled)
                }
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
