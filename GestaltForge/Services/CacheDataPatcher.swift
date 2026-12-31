import Foundation

/// CacheData 槽位布局（移植自 GestaltX MobileGestaltCacheLayout.swift）。
/// 每个布尔占 8 字节，值写在 slotIndex * 8，有效性字节在 slotCount * 8 + slotIndex，必须为 1。
/// CacheData 总长度 = slotCount * 9。
struct CacheLayout: Equatable {
    let uuid: String
    let slotCount: Int
    let greenTeaIndex: Int
    let notGreenTeaIndex: Int
    let wapiIndex: Int?

    var byteCount: Int { slotCount * 9 }
    var greenTeaOffset: Int { greenTeaIndex * 8 }
    var notGreenTeaOffset: Int { notGreenTeaIndex * 8 }
    var wapiOffset: Int? { wapiIndex.map { $0 * 8 } }
    func validityOffset(for index: Int) -> Int { slotCount * 8 + index }

    /// GestaltX 已校验的 iOS 27.x 基线布局（CacheUUID 不匹配时不会启用槽位补丁）
    static let known = CacheLayout(
        uuid: "7F1DF278-18B7-4E5A-8425-09E8830DE9AF",
        slotCount: 720, greenTeaIndex: 383, notGreenTeaIndex: 506, wapiIndex: 694
    )

    func matches(cacheUUID: String?, data: Data?) -> Bool {
        guard let uuidValue = cacheUUID, let data else { return false }
        guard uuidValue.caseInsensitiveCompare(uuid) == .orderedSame, data.count == byteCount else { return false }
        return true
    }

    /// 读取某槽位的值；有效性字节不是 1 或值 > 1 时返回 nil（布局不匹配，不写入）
    func bool(at offset: Int, validityIndex: Int, in data: Data) -> Bool? {
        let vOffset = validityOffset(for: validityIndex)
        guard data.indices.contains(offset), data.indices.contains(vOffset) else { return nil }
        guard data[vOffset] == 1, data[offset] <= 1 else { return nil }
        return data[offset] == 1
    }
}

struct CacheFlags: Equatable {
    let greenTea: Bool
    let notGreenTea: Bool
    let wapi: Bool?
}

enum CacheDataPatcher {
    static func currentFlags(in data: Data, layout: CacheLayout) -> CacheFlags? {
        guard let green = layout.bool(at: layout.greenTeaOffset, validityIndex: layout.greenTeaIndex, in: data),
              let notGreen = layout.bool(at: layout.notGreenTeaOffset, validityIndex: layout.notGreenTeaIndex, in: data) else {
            return nil
        }
        var wapi: Bool? = nil
        if let idx = layout.wapiIndex, let offset = layout.wapiOffset {
            guard let value = layout.bool(at: offset, validityIndex: idx, in: data) else { return nil }
            wapi = value
        }
        return CacheFlags(greenTea: green, notGreenTea: notGreen, wapi: wapi)
    }

    /// 只允许改动三个已知槽位，其他字节必须原样保留（与 GestaltX validateEdit 一致）
    static func patch(_ data: Data, layout: CacheLayout,
                      greenTea: Bool?, notGreenTea: Bool?, wapi: Bool?) throws -> Data {
        guard data.count == layout.byteCount else { throw GestaltError.cacheLayoutMismatch }
        _ = currentFlags(in: data, layout: layout) // 校验原数据合法
        var out = data
        if let greenTea {
            guard layout.bool(at: layout.greenTeaOffset, validityIndex: layout.greenTeaIndex, in: data) != nil
            else { throw GestaltError.cacheLayoutMismatch }
            out[layout.greenTeaOffset] = greenTea ? 1 : 0
        }
        if let notGreenTea {
            guard layout.bool(at: layout.notGreenTeaOffset, validityIndex: layout.notGreenTeaIndex, in: data) != nil
            else { throw GestaltError.cacheLayoutMismatch }
            out[layout.notGreenTeaOffset] = notGreenTea ? 1 : 0
        }
        if let wapi, let idx = layout.wapiIndex, let offset = layout.wapiOffset {
            guard layout.bool(at: offset, validityIndex: idx, in: data) != nil
            else { throw GestaltError.cacheLayoutMismatch }
            out[offset] = wapi ? 1 : 0
        }
        // 校验只改了允许的槽位
        let allowed = Set([layout.greenTeaOffset, layout.notGreenTeaOffset, layout.wapiOffset].compactMap { $0 })
        let changed = Set(data.indices.filter { data[$0] != out[$0] })
        guard changed.isSubset(of: allowed) else { throw GestaltError.cacheLayoutMismatch }
        return out
    }
}
