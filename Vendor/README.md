# Vendor 接入说明

`GestaltForge/Services/ExploitProvider.swift` 里的 `VendorBridge` 目前是未接入的桩（会抛 `notLinked`）。
把你实际使用的漏洞实现放进来，然后在 `VendorBridge` 对应方法里调用它。

## 需要放入的源码（任选/全放）

| 路线 | 上游仓库 | 用途 | License |
|---|---|---|---|
| Splork (hotd0g) | https://github.com/huami1314/splork （上游 https://github.com/lostfnm/hotd0g） | iOS 27.3 beta 2+ | GPL-3.0 |
| worse_query | https://github.com/forcequitOS/worse_query | iOS 26.0–26.7.x / 27.0–27.2 | GPL-3.0 |
| bad_query | https://github.com/forcequitOS/bad_query | 更早版本 | GPL-3.0 |

## 接入点（`ExploitProvider.swift` 中的 `VendorBridge`）

```swift
func splorkAcquireAccess(to path: String) throws {
    // 1. 调用 splork 的 spoof / VoiceShortcuts 书签解析逻辑
    // 2. 拿到 App Group 父目录权限后再竞争获取目标路径（MobileGestalt Caches）的读写 token
    // 3. consume token，成功后普通 FileManager / open 就能读写 path
}

func worseQueryAcquireAccess(to path: String) throws {
    // 调用 worse_query：把 App Group 的 Library/Caches 替换为指向目标目录的符号链接，
    // 通过 MobileContainerManager 的 class 7 / part 3 查询拿到并消费沙盒扩展。
}
```

## 签名前置条件

- 描述文件里必须有至少一个 **App Group**（与 `GestaltForge.entitlements` 里的 `group.com.gestaltforge.app` 一致或自行替换）
- iOS 27.3+ 还需要 `com.apple.security.exception.mach-lookup.global-name` 里包含
  `com.apple.siri.VoiceShortcuts.xpc` 与 `com.apple.siriactionsd.xpc`（Splork 路线要用）
- 设备需开启「开发者模式」

## 许可

上述漏洞实现均为 GPL-3.0，接入后本项目整体按 GPL-3.0 发布，并保留原作者署名（lostfnm / forcequitOS / huami1314 等）。
