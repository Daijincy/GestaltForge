import SwiftUI

struct AdvancedView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ZStack {
            GlassBackground()
            List {
                Section {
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
                } header: {
                    Text("工具实现方式")
                }
                .glassSection()

                Section {
                    NavigationLink("字段查看") { FieldEditorView() }
                    NavigationLink("备份列表（\(app.backups.count)）") { BackupListView() }
                    LabeledContent("Eligibility 写入", value: "随主档案一起执行")
                } header: {
                    Text("诊断")
                }
                .glassSection()

                Section {
                    Text("本工具仅用于自己拥有或获授权的设备。底层漏洞归各自作者所有：hotd0g by lostfnm、worse_query/bad_query by forcequitOS、splork by huami1314，均 GPL-3.0；UI 参考 GestaltX。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("说明")
                }
                .glassSection()
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
        }
        .navigationTitle("高级选项")
        .navigationBarTitleDisplayMode(.inline)
    }
}
