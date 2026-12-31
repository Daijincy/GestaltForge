import Foundation
import Darwin

/// 原位写入：open + pwrite + ftruncate + F_FULLFSYNC，保持 inode 与属主不变（参考 Erosion-CN / YumEdit 的写法）。
enum InPlaceWriter {
    enum WriteError: LocalizedError {
        case openFailed(Int32)
        case writeFailed(Int32)
        case truncateFailed(Int32)
        case syncFailed(Int32)

        var errorDescription: String? {
            switch self {
            case .openFailed(let e): return "open 失败 errno=\(e)"
            case .writeFailed(let e): return "pwrite 失败 errno=\(e)"
            case .truncateFailed(let e): return "ftruncate 失败 errno=\(e)"
            case .syncFailed(let e): return "fsync/F_FULLFSYNC 失败 errno=\(e)"
            }
        }
    }

    static func write(_ data: Data, to path: String) throws {
        let fd = open(path, O_WRONLY)
        guard fd >= 0 else { throw WriteError.openFailed(errno) }
        defer { close(fd) }

        try data.withUnsafeBytes { (buf: UnsafeRawBufferPointer) in
            guard let base = buf.baseAddress else { return }
            var offset = 0
            while offset < buf.count {
                let n = pwrite(fd, base.advanced(by: offset), buf.count - offset, off_t(offset))
                if n <= 0 { throw WriteError.writeFailed(errno) }
                offset += n
            }
        }

        // 新数据比旧文件短时，pwrite 不会截掉尾部残留字节，必须显式截断，否则 plist 尾部残留会导致解析失败
        if ftruncate(fd, off_t(data.count)) != 0 { throw WriteError.truncateFailed(errno) }

        // 先把数据落到磁盘
        if fsync(fd) != 0 { throw WriteError.syncFailed(errno) }
        // Apple 平台：强制写到介质
        _ = fcntl(fd, F_FULLFSYNC)
    }

    static func readBackMatches(_ data: Data, at path: String) -> Bool {
        guard let back = FileManager.default.contents(atPath: path) else { return false }
        return back == data
    }
}
