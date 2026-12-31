import Foundation
import CoreFoundation

/// 通过 libMobileGestalt 的 MGCopyAnswer 直接读取能力值。
/// 这条路不需要沙盒逃逸，用于“只读状态展示”；写入缓存仍然需要漏洞通道。
final class MGQuery {
    private typealias CopyAnswerFunc = @convention(c) (CFStringRef, UnsafeMutableRawPointer?) -> Unmanaged<CFTypeRef>?

    private static let handle: UnsafeMutableRawPointer? = dlopen("/usr/lib/libMobileGestalt.dylib", RTLD_LAZY | RTLD_LOCAL)

    private static let copyAnswer: CopyAnswerFunc? = {
        guard let h = handle, let p = dlsym(h, "MGCopyAnswer") else { return nil }
        return unsafeBitCast(p, to: CopyAnswerFunc.self)
    }()

    static var isAvailable: Bool { copyAnswer != nil }

    static func copy(_ key: String) -> Any? {
        guard let fn = copyAnswer, let unmanaged = fn(key as CFString, nil) else { return nil }
        return unmanaged.takeRetainedValue()
    }

    static func displayValue(for key: MGKey) -> String {
        guard let v = copy(key.hash) else { return "—" }
        let obj = v as AnyObject
        if CFGetTypeID(obj) == CFBooleanGetTypeID() {
            return (obj as? Bool) == true ? "true" : "false"
        }
        if let s = v as? String { return s }
        if let n = v as? NSNumber { return n.stringValue }
        return String(describing: v)
    }

    /// 一次读出一组键，写入缓存失败时用于首页只读卡
    static func liveValues(for keys: [MGKey] = MGKeys.all) -> [String: String] {
        var out: [String: String] = [:]
        for k in keys {
            out[k.hash] = displayValue(for: k)
        }
        return out
    }
}
