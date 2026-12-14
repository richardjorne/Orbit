#if canImport(Darwin)
import Foundation
import Darwin

struct Metadata {
    let name: String
    let device: dev_t
    let kind: UInt32
    let modified: Date
    let stamp: FileStamp
    let links: UInt32
    let bytes: Int64
}

// Darwin packs requested fields in attribute order, with four-byte alignment.
func bulkRead(_ url: URL, progress: Progress) throws -> [Metadata]? {
    let fd = open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
    guard fd >= 0 else { return nil }
    defer { close(fd) }
    var request = attrlist()
    request.bitmapcount = UInt16(ATTR_BIT_MAP_COUNT)
    request.commonattr = attrgroup_t(ATTR_CMN_RETURNED_ATTRS) | attrgroup_t(ATTR_CMN_NAME | ATTR_CMN_DEVID | ATTR_CMN_OBJTYPE | ATTR_CMN_MODTIME | ATTR_CMN_CHGTIME | ATTR_CMN_FILEID)
    request.fileattr = attrgroup_t(ATTR_FILE_LINKCOUNT | ATTR_FILE_ALLOCSIZE)
    let capacity = 65536
    let buffer = UnsafeMutableRawPointer.allocate(byteCount: capacity, alignment: 8)
    defer { buffer.deallocate() }
    var result = [Metadata]()
    while true {
        if progress.isCancelled { throw CocoaError(.userCancelled) }
        let count = getattrlistbulk(fd, &request, buffer, capacity, 0)
        if count < 0 { return nil }
        if count == 0 { return result }
        var offset = 0
        for _ in 0..<count {
            guard offset <= capacity - 80 else { return nil }
            let p = buffer + offset
            let length = Int(p.loadUnaligned(as: UInt32.self))
            guard length >= 80, length <= capacity - offset else { return nil }
            offset += length
            let fields = p.loadUnaligned(fromByteOffset: 4, as: attribute_set_t.self)
            guard fields.commonattr == request.commonattr else { return nil }
            let ref = p.loadUnaligned(fromByteOffset: 24, as: attrreference_t.self)
            let start = 24 + Int(ref.attr_dataoffset)
            let end = start + Int(ref.attr_length)
            guard start >= 80, end > start, end <= length,
                  p.load(fromByteOffset: end - 1, as: UInt8.self) == 0,
                  let name = String(validatingUTF8: (p + start).assumingMemoryBound(to: CChar.self)) else { return nil }
            let kind = p.loadUnaligned(fromByteOffset: 36, as: UInt32.self)
            let file = kind == VREG.rawValue
            guard !file || (fields.fileattr == request.fileattr && start >= 92) else { return nil }
            result.append(Metadata(name: name, device: p.loadUnaligned(fromByteOffset: 32, as: dev_t.self),
                kind: kind, modified: Date(timeIntervalSince1970: Double(p.loadUnaligned(fromByteOffset: 40, as: Int64.self))),
                stamp: FileStamp(device: p.loadUnaligned(fromByteOffset: 32, as: dev_t.self),
                                 inode: p.loadUnaligned(fromByteOffset: 72, as: UInt64.self),
                                 changed: p.loadUnaligned(fromByteOffset: 56, as: Int64.self),
                                 nanos: p.loadUnaligned(fromByteOffset: 64, as: Int64.self)),
                links: file ? p.loadUnaligned(fromByteOffset: 80, as: UInt32.self) : 0,
                bytes: file ? p.loadUnaligned(fromByteOffset: 84, as: Int64.self) : 0))
        }
    }
}
#endif
