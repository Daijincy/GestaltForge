import SwiftUI

struct AdvancedView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        List {
            Section("工具实现方式") {
                Picker("漏洞路线", selection: $app.provider) {
                    ForEach(ProviderKind.allCases) { k in
                        VStack(alignment: .leading) {
                            Text(k.displayName)
                            Text(k.detail).font(.caption2).foregroundStyle(.secondary)
                        }
                        .tag(k)
                    }
                }
                .pickerStyle(.inline)
                Text("27.3 beta 2 及以上默认 Splork (hotd0g)；26.0–26.7.x / 27.0–27.2 默认 worse_query。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Section("诊断") {
                NavigationLink("字段编辑器") { FieldEditorView() }
                NavigationLink("备份列表（\(app.backups.count)）") { BackupListView() }
                LabeledContent("Eligibility 缓存", value: "只读检查（见 EligibilityStore）")
            }

            Section("说明") {
                Text("本工具仅用于自己拥有或获授权的设备。底层漏洞归各自作者所有：hotd0g by lostfnm、worse_query/bad_query by forcequitOS、splork by huami1314，均 GPL-3.0。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("高级选项")
    }
}
