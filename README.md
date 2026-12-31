# GestaltForge

面向 iOS 26/27 的 MobileGestalt 全方位修改写入工具（SwiftUI），参考了 YumEdit、GestaltX、Erosion-CN、Nugget、KAMUI 的 UI 与写入思路。

> 仅用于自己拥有或获授权的设备。底层漏洞为 GPL-3.0，请保留原作者署名。

## 目录结构

```
GestaltForge/
├── project.yml                     # XcodeGen 工程描述
├── GestaltForge/
│   ├── GestaltForgeApp.swift       # App 入口
│   ├── AppState.swift              # 全局状态与写入编排
│   ├── GestaltForge.entitlements   # App Group + VoiceShortcuts mach-lookup
│   ├── Models/
│   │   ├── MGKeys.swift            # 明文键 ↔ 混淆哈希（iOS 27.3）
│   │   └── DeviceProfile.swift     # 机型档案模型 + Bundle JSON 加载
│   ├── Services/
│   │   ├── ExploitProvider.swift   # 漏洞路线协议 + VendorBridge 桩
│   │   ├── GestaltStore.swift      # 读/解析 MG plist、生成 diff、渲染
│   │   ├── InPlaceWriter.swift     # pwrite + F_FULLFSYNC 原位写 + 读回校验
│   │   ├── BackupManager.swift     # 备份 / 列表 / 恢复
│   │   ├── EligibilityStore.swift  # OSEligibility 规则与缓存只读检查
│   │   └── Respring.swift          # NeoSpring 接口占位
│   ├── Views/
│   │   ├── HomeView.swift
│   │   ├── StatusCardView.swift
│   │   ├── ConfirmView.swift       # 全屏红色风险确认 + diff 列表
│   │   ├── AdvancedView.swift
│   │   ├── FieldEditorView.swift
│   │   └── BackupListView.swift
│   └── Resources/Profiles/
│       └── iPhone18PM_CH.json      # 国行 18 Pro Max 档案模板（占位值待回填）
└── Vendor/                         # 放 splork / worse_query / bad_query 源码
```

## 构建

需要 macOS + Xcode（iOS 26 SDK）：

```bash
brew install xcodegen
cd GestaltForge
xcodegen generate          # 生成 GestaltForge.xcodeproj
open GestaltForge.xcodeproj
```

1. 在 `project.yml` 里把 `DEVELOPMENT_TEAM` 改成你的 Team ID（或在 Xcode 里选团队）
2. 确认 Signing & Capabilities 里有 App Group（`group.com.gestaltforge.app`）与 27.3+ 需要的 mach-lookup 例外
3. 把 [Vendor/README.md](Vendor/README.md) 里列的源码放进 `Vendor/`，在 `VendorBridge` 里接上
4. 真机运行（需开启开发者模式）

## 使用流程

1. 首页查看设备状态卡（真实/缓存 ProductType、板号、区域、SiriMode、生成式能力）
2. 选择目标档案（默认 `iPhone 18 Pro Max (CH/A)`）
3. 先点「一键写入」→ 会弹出全屏红色确认并列出逐键 diff
4. 确认后：取沙盒权限 → 自动备份原 plist（Documents/GestaltBackups）→ 原位写入 → 读回校验 → 失败自动回滚
5. 完整重启（或接入 NeoSpring Respring）后验证
6. 需要回退时点「恢复最近备份」

## 档案 JSON 说明

`Resources/Profiles/iPhone18PM_CH.json` 的 `values` 以**混淆哈希**为键，值为 string / bool / int。
尖括号 `<...>` 是占位值：未回填的键会在 `plan` 阶段被跳过，不会写入；同时 UI 会提示剩余数量。
**所有硬件身份类的值（ProductType、BoardId、ChipID、ModelNumber、RegulatoryModelNumber 等）必须来自真实国行 18 Pro Max 的转储或 YumEdit/GestaltX 的映射表，不能猜。**

## 尚未实现 / 需要你补的部分

- `VendorBridge` 里三条漏洞路线的实际调用（见 `Vendor/README.md`）
- `EligibilityStore` 的写入方法（Config.plist 加 CN policy、eligibility.plist 写 Greymatter 记录）——先只读检查结构再实现
- `Respring` 的 NeoSpring WebView 实现
- `CacheData` 二进制三个槽位的 patch（当前只原样保留，未改）
- 设备型号档案的完整映射表（可从 YumEdit / GestaltX 的映射表移植）

## 许可与署名

GPL-3.0。漏洞与思路来源：lostfnm/hotd0g、forcequitOS/worse_query、huami1314/splork、H4CNPE/YumEdit、huamidev/GestaltX、Kianuni/Erosion-CN、leminlimez/Nugget、PoomSmart/MGKeys、Kyle-Ye/eligibility。
