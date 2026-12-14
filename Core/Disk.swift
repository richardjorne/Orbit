import Foundation
#if canImport(Darwin)
import Darwin
#endif

struct FileStamp: Hashable, Sendable {
    let device: Int32
    let inode: UInt64
    let changed: Int64
    let nanos: Int64
}

struct Entry: Identifiable, Sendable {
    let url: URL
    let bytes: Int64
    let children: [Entry]?
    var id: URL { url }
    let stamp: FileStamp?
    let modified: Date
    let name: String
    init(url: URL, bytes: Int64, children: [Entry]?, name: String? = nil, modified: Date = .distantPast, stamp: FileStamp? = nil) {
        self.url = url
        self.bytes = bytes
        self.children = children
        self.stamp = stamp
        self.modified = modified
        self.name = name ?? url.lastPathComponent
    }
}

struct Sector {
    let entry: Entry
    let depth: Int
    let start, end: Double
    let group: Int
    let branch: Int

    static func layout(_ root: Entry, radius: Double) -> [Sector] {
        var result = [Sector]()
        func append(_ parent: Entry, _ start: Double, _ span: Double, _ depth: Int, _ group: Int?, _ branch: Int) {
            guard depth < 9, parent.bytes > 0, let items = parent.children else { return }
            var angle = start
            for (index, item) in items.enumerated() {
                let width = span * Double(item.bytes) / Double(parent.bytes)
                if width * radius < 1.5 { break }
                let key = group ?? index
                let tone = depth == 0 ? 0 : (branch + index) % 5
                result.append(Sector(entry: item, depth: depth, start: angle, end: angle + width, group: key, branch: tone))
                append(item, angle, width, depth + 1, key, tone)
                angle += width
            }
        }
        append(root, 0, 2 * .pi, 0, nil, 0)
        return result
    }
}

struct Scan: Sendable {
    let root: Entry
    let skipped: Int
}

#if canImport(Darwin)
extension FileStamp {
    init(_ info: stat) {
        self.init(device: info.st_dev, inode: info.st_ino, changed: Int64(info.st_ctimespec.tv_sec), nanos: Int64(info.st_ctimespec.tv_nsec))
    }
}

struct ScanActivity: Sendable {
    let path: String
    let files: Int
    let folders: Int
}

struct Scanner {
    let activity: (ScanActivity) -> Void
    private var files = 0
    private var folders = 0
    private var lastUpdate = 0.0

    private mutating func update(_ url: URL, final: Bool = false) {
        let now = ProcessInfo.processInfo.systemUptime
        guard final || now - lastUpdate >= 0.16 else { return }
        lastUpdate = now
        activity(ScanActivity(path: url.path, files: files, folders: folders))
    }

    let progress: Progress
    let report: (Int) -> Void
    private var percent = 0

    // Split each directory's interval among its branches without a counting pass.
    // Reserve 100 for the final sorted tree, including an empty root.
    private mutating func advance(_ fraction: Double) {
        let next = min(99, Int(fraction * 100))
        if next > percent {
            percent = next
            report(next)
        }
    }
    private var linked = Set<FileStamp>()
    private var startupDevices = Set<dev_t>()
    private var skipped = 0

    static func run(_ url: URL, progress: Progress = Progress(totalUnitCount: -1), report: @escaping (Int) -> Void = { _ in }) throws -> Scan {
        try run(url, progress: progress, activity: { _ in }, report: report)
    }

    static func run(_ url: URL, progress: Progress, activity: @escaping (ScanActivity) -> Void, report: @escaping (Int) -> Void = { _ in }) throws -> Scan {
        var scanner = Scanner(activity: activity, progress: progress, report: report)
        if progress.isCancelled { throw CocoaError(.userCancelled) }
        if url.path == "/" {
            // Follow the startup volume's firmlinks, but never walk its mount aliases.
            var data = stat()
            if lstat("/System/Volumes/Data", &data) == 0 {
                scanner.startupDevices.insert(data.st_dev)
            }
        }
        report(0)
        guard let root = try scanner.visit(url, device: nil, start: 0, span: 1), root.children != nil else {
            throw CocoaError(.fileReadUnknown)
        }
        if progress.isCancelled { throw CocoaError(.userCancelled) }
        scanner.update(url, final: true)
        report(100)
        return Scan(root: root, skipped: scanner.skipped)
    }

    private func allowed(_ id: dev_t, _ parent: dev_t?) -> Bool {
        parent == nil || id == parent || startupDevices.contains(id)
    }

    private mutating func visit(_ url: URL, device: dev_t?, start: Double, span: Double) throws -> Entry? {
        if progress.isCancelled { throw CocoaError(.userCancelled) }
        var info = stat()
        guard url.withUnsafeFileSystemRepresentation({ lstat($0!, &info) }) == 0,
              allowed(info.st_dev, device) else {
            skipped += 1
            return nil
        }
        if !startupDevices.isEmpty && (url.path == "/System/Volumes" || url.path == "/Volumes") {
            skipped += 1
            return nil
        }
        let stamp = FileStamp(info)
        let modified = Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec))
        let kind = info.st_mode & S_IFMT
        if kind != S_IFDIR {
            guard kind == S_IFREG else { skipped += 1; return nil }
            if info.st_nlink > 1 && !linked.insert(stamp).inserted { return nil }
            files += 1
            return Entry(url: url, bytes: Int64(info.st_blocks) * 512, children: nil, modified: modified, stamp: stamp)
        }
        folders += 1
        update(url)
        var items = [Entry]()
        var total: Int64 = 0
        if let entries = try bulkRead(url, progress: progress) {
            items.reserveCapacity(entries.count)
            // When subdirectories exist, bulkRead already fetched all direct file sizes.
            let branches = entries.reduce(0) { $0 + ($1.kind == VDIR.rawValue && allowed($1.device, info.st_dev) ? 1 : 0) }
            let step = span / Double(max(1, branches == 0 ? entries.count : branches))
            var completed = 0
            for (index, meta) in entries.enumerated() {
                defer { if branches == 0 { advance(start + Double(index + 1) * step) } }
                if progress.isCancelled { throw CocoaError(.userCancelled) }
                guard allowed(meta.device, info.st_dev) else { skipped += 1; continue }
                let child = url.appendingPathComponent(meta.name, isDirectory: false)
                if meta.kind == VREG.rawValue {
                    if meta.links > 1 && !linked.insert(meta.stamp).inserted { continue }
                    files += 1
                    if files % 512 == 0 { update(url) }
                    items.append(Entry(url: child, bytes: meta.bytes, children: nil, name: meta.name, modified: meta.modified, stamp: meta.stamp))
                    total += meta.bytes
                } else if meta.kind == VDIR.rawValue {
                    if let entry = try visit(child, device: info.st_dev, start: start + Double(completed) * step, span: step) {
                        items.append(entry)
                        total += entry.bytes
                    }
                    completed += 1
                    advance(start + Double(completed) * step)
                } else { skipped += 1 }
            }
        } else {
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: url.path) else {
                skipped += 1
                return nil
            }
            let step = span / Double(max(1, names.count))
            for (i, name) in names.enumerated() {
                if let child = try visit(url.appendingPathComponent(name, isDirectory: false), device: info.st_dev, start: start + Double(i) * step, span: step) {
                    items.append(child)
                    total += child.bytes
                }
                if i % 512 == 0 { update(url) }
                advance(start + Double(i + 1) * step)
            }
        }
        items.sort { $0.bytes == $1.bytes ? $0.name < $1.name : $0.bytes > $1.bytes }
        return Entry(url: url, bytes: total, children: items, modified: modified, stamp: stamp)
    }
}
#endif
