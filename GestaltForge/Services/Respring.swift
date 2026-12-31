import Foundation
import UIKit

/// Respring：参考 Gester/BQTool 的 NeoSpring（MIT）实现思路，用隐藏 WebView 触发系统重启 SpringBoard。
/// 这里留出接口，接入时把 resprring.html 放进 Bundle 并替换实现即可。
enum Respring {
    static func perform() {
        // TODO: 接入 NeoSpring 实现（WKWebView 加载 resprring.html）
    }
}
