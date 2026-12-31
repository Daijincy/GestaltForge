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

    /// GestaltX 已校验的 iOS 27.x 基线布局（运行时扫描失败时的兜底）
    static let known = CacheLayout(
        uuid: "7F1DF278-18B7-4E5A-8425-09E8830DE9AF",
        slotCount: 720, greenTeaIndex: 383, notGreenTeaIndex: 506, wapiIndex: 694
    )

    private static let greenTeaKey = "iyfxmLogGVIaH7aEgqwcIA"
    private static let notGreenTeaKey = "4snMZS8LJkSctKypt2m+xA"
    private static let wapiKey = "hiHut/WR+B9Lx/vd0WyeNg"

    func matches(cacheUUID: String?, data: Data?) -> Bool {
        guard let uuidValue = cacheUUID, let data else { return false }
        guard uuidValue.caseInsensitiveCompare(uuid) == .orderedSame, data.count == byteCount else { return false }
        return true
    }

    /// 先按当前进程加载的 libMobileGestalt 镜像扫描真实布局（匹配 CacheUUID 与长度），
    /// 扫描不可用/不匹配时退回 GestaltX 基线布局。
    static func resolve(cacheUUID: String?, data: Data?) -> CacheLayout? {
        guard let cacheUUID, let data else { return nil }
        if let image = GFCopyMobileGestaltImage(),
           let scanned = try? scan(image: image),
           scanned.matches(cacheUUID: cacheUUID, data: data) {
            return scanned
        }
        return known.matches(cacheUUID: cacheUUID, data: data) ? known : nil
    }

    static func scan(image: [String: Any]) throws -> CacheLayout {
        guard let strings = image["strings"] as? Data,
              let address = image["stringAddress"] as? NSNumber,
              let constants = image["constants"] as? [Data] else {
            throw GestaltError.cacheLayoutMismatch
        }
        return try scan(strings: strings, stringAddress: address.uint64Value, constants: constants)
    }

    /// Modern MobileGestalt query descriptors are 64 bytes. Their first pointer
    /// identifies the exact obfuscated key; +0x3A is the signed cache index and
    /// +0x3C is the query type (11 = Boolean). Resolve both independently.
    static func scan(strings: Data, stringAddress: UInt64, constants: [Data]) throws -> CacheLayout {
        let failure = GestaltError.cacheLayoutMismatch
        guard !strings.isEmpty, strings.count <= 32 * 1024 * 1024,
              stringAddress <= UInt64.max - UInt64(strings.count),
              constants.count <= 8, constants.allSatisfy({ $0.count <= 32 * 1024 * 1024 }) else { throw failure }
        enum Key: Hashable { case other, greenTea, notGreenTea, wapi }
        var hashes: [UInt64: Key] = [:]
        var uuids = Set<String>()
        strings.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            let base = bytes.baseAddress!.assumingMemoryBound(to: UInt8.self)
            var start = 0
            while start < bytes.count {
                guard let terminator = memchr(base.advanced(by: start), 0, bytes.count - start) else { break }
                let end = base.distance(to: UnsafePointer(terminator.assumingMemoryBound(to: UInt8.self)))
                let token = UnsafeBufferPointer(start: base.advanced(by: start), count: end - start)
                if token.count == 22 && token.allSatisfy({
                    (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || $0 == 43 || $0 == 47
                }) {
                    let key: Key
                    if token.elementsEqual(greenTeaKey.utf8) { key = .greenTea }
                    else if token.elementsEqual(notGreenTeaKey.utf8) { key = .notGreenTea }
                    else if token.elementsEqual(wapiKey.utf8) { key = .wapi }
                    else { key = .other }
                    hashes[stringAddress + UInt64(start)] = key
                } else if token.count == 36, let text = String(bytes: token, encoding: .utf8), let uuid = UUID(uuidString: text) {
                    uuids.insert(uuid.uuidString)
                }
                start = end + 1
            }
        }
        // Ambiguous UUIDs or descriptors are rejected rather than guessed.
        guard uuids.count == 1, let uuid = uuids.first else { throw failure }
        var indices = Set<Int>()
        var targets: [Key: Set<Int>] = [:]
        var wapiIndices = Set<Int>()
        var wapiLocations = Set<String>()
        var invalidWAPI = false
        var targetLocations: [Key: Set<String>] = [:]
        for (sectionID, section) in constants.enumerated() where section.count >= 64 {
            try section.withUnsafeBytes { raw in
                for offset in stride(from: 0, through: section.count - 64, by: 8) {
                    // Loaded pointers may carry arm64e PAC bits; no pointer is
                    // dereferenced. Compare its canonical user address only.
                    let pointer = UInt64(littleEndian: raw.loadUnaligned(fromByteOffset: offset, as: UInt64.self)) & 0x0000_FFFF_FFFF_FFFF
                    guard let key = hashes[pointer] else { continue }
                    let index = Int(Int16(littleEndian: raw.loadUnaligned(fromByteOffset: offset + 0x3A, as: Int16.self)))
                    let type = UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: offset + 0x3C, as: UInt32.self))
                    if key == .wapi {
                        if type == 11 && index >= 0 && index < 16384 {
                            wapiIndices.insert(index)
                            wapiLocations.insert("\(sectionID):\(offset % 64)")
                        } else { invalidWAPI = true }
                    }
                    if key == .greenTea || key == .notGreenTea {
                        guard type == 11, (0..<16384).contains(index) else { throw failure }
                        targets[key, default: []].insert(index)
                        targetLocations[key, default: []].insert("\(sectionID):\(offset % 64)")
                    }
                    guard (-1..<16384).contains(index), (1...11).contains(type) else { continue }
                    if index >= 0 { indices.insert(index) }
                }
            }
        }
        guard let maximum = indices.max(), maximum >= 1,
              indices.count > (maximum + 1) / 2,
              let green = targets[.greenTea], green.count == 1,
              let notGreen = targets[.notGreenTea], notGreen.count == 1,
              let greenIndex = green.first, let notGreenIndex = notGreen.first, greenIndex != notGreenIndex,
              let greenLocation = targetLocations[.greenTea], greenLocation.count == 1,
              greenLocation == targetLocations[.notGreenTea] else { throw failure }
        let wapi = !invalidWAPI && wapiIndices.count == 1 && !wapiIndices.contains(greenIndex) && !wapiIndices.contains(notGreenIndex) && wapiLocations == greenLocation
            ? wapiIndices.first : nil
        return CacheLayout(uuid: uuid, slotCount: maximum + 1, greenTeaIndex: greenIndex,
                           notGreenTeaIndex: notGreenIndex, wapiIndex: wapi)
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
        guard currentFlags(in: data, layout: layout) != nil else { throw GestaltError.cacheLayoutMismatch }
        var out = data
        if let greenTea {
            out[layout.greenTeaOffset] = greenTea ? 1 : 0
        }
        if let notGreenTea {
            out[layout.notGreenTeaOffset] = notGreenTea ? 1 : 0
        }
        if let wapi {
            guard let idx = layout.wapiIndex, let offset = layout.wapiOffset,
                  layout.bool(at: offset, validityIndex: idx, in: data) != nil else {
                throw GestaltError.cacheLayoutMismatch
            }
            out[offset] = wapi ? 1 : 0
        }
        // 校验只改了允许的槽位
        let allowed = Set([layout.greenTeaOffset, layout.notGreenTeaOffset, layout.wapiOffset].compactMap { $0 })
        let changed = Set(data.indices.filter { data[$0] != out[$0] })
        guard changed.isSubset(of: allowed) else { throw GestaltError.cacheLayoutMismatch }
        return out
    }
}
