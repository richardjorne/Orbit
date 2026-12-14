import Foundation
@main struct Check {
    static func main() throws {
        if CommandLine.arguments.contains("--bench") { try benchmark(); return }
        let fm = FileManager.default
        let folder = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent(".build/" + UUID().uuidString)
        let sub = folder.appendingPathComponent("sub")
        try fm.createDirectory(at: sub, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let file = sub.appendingPathComponent(".sample")
        try Data(repeating: 42, count: 16384).write(to: file)
        try fm.linkItem(at: file, to: sub.appendingPathComponent("copy"))
        try fm.createSymbolicLink(at: sub.appendingPathComponent("loop"), withDestinationURL: folder)
        let metadata = try bulkRead(sub, progress: Progress(totalUnitCount: -1))
        assert(metadata?.count == 3)
        assert(metadata?.first(where: { $0.name == ".sample" })?.modified.timeIntervalSinceNow ?? -999 > -120)
        let recent = Entry(url: sub.appendingPathComponent("Photo.JPG"), bytes: 100, children: nil, modified: Date())
        let old = Entry(url: sub.appendingPathComponent("photo.pdf"), bytes: 80, children: nil, modified: .distantPast)
        let samples = Entry(url: sub, bytes: 180, children: [recent,old])
        let filtered = FileRow.list(samples, recursive: true, query: "photo", filters: Filters(kind: .image, age: .week), progress: Progress())
        assert(filtered.map { $0.entry.url } == [recent.url])
        assert(Filters(kind: .document, age: .year).predicate()(old))
        assert(!Filters(kind: .document, age: .month).predicate()(old))
        var updates = [Int]()
        var counts = [ScanActivity]()
        let scan = try Scanner.run(folder, progress: Progress(totalUnitCount: -1), activity: { counts.append($0) }) { updates.append($0) }
        assert(counts.last?.files == 1 && counts.last?.folders == 2)
        assert(updates.first == 0 && updates.last == 100 && updates.count > 2)
        assert(zip(updates, updates.dropFirst()).allSatisfy { $0 < $1 })
        let empty = folder.appendingPathComponent("empty")
        try fm.createDirectory(at: empty, withIntermediateDirectories: false)
        updates = []
        _ = try Scanner.run(empty) { updates.append($0) }
        assert(updates == [0, 100])
        updates = []
        _ = try Scanner.run(folder) { updates.append($0) }
        assert(updates.contains(50) && updates.last == 100)
        let stop = Progress(totalUnitCount: -1)
        updates = []
        do {
            _ = try Scanner.run(folder, progress: stop) {
                updates.append($0)
                if $0 >= 50 { stop.cancel() }
            }
            assertionFailure()
        } catch CocoaError.userCancelled {}
        assert(!updates.contains(100))
        updates = []
        do { _ = try Scanner.run(file) { updates.append($0) }; assertionFailure() }
        catch CocoaError.fileReadUnknown {}
        assert(!updates.contains(100))
        let cancelled = Progress(totalUnitCount: -1)
        cancelled.cancel()
        do { _ = try Scanner.run(folder, progress: cancelled); assertionFailure() }
        catch CocoaError.userCancelled {}
        let sectors = Sector.layout(scan.root, radius: 300)
        assert(scan.root.bytes > 0 && scan.skipped == 1 && sectors.count == 2)
        assert(sectors.last?.end == 2 * Double.pi)
        let first = Entry(url: folder.appendingPathComponent("one"), bytes: 3, children: nil)
        let second = Entry(url: folder.appendingPathComponent("two"), bytes: 9, children: nil)
        let nested = Entry(url: sub, bytes: 12, children: [second, first])
        let root = Entry(url: folder, bytes: 15, children: [nested, Entry(url: file, bytes: 3, children: nil)])
        let rows = FileRow.list(root, recursive: true, query: "", progress: Progress())
        assert(rows.map { $0.entry.bytes } == [9,3,3])
        assert(rows.allSatisfy { $0.entry.children == nil })
        let matches = FileRow.list(root, recursive: true, query: "ONE", progress: Progress())
        assert(matches.count == 1 && matches[0].entry.url == first.url)
        let chart = Sector.layout(root, radius: 300)
        for row in rows {
            let sector = chart.first { $0.entry.url == row.entry.url }!
            assert(row.branch == sector.branch && row.depth == sector.depth && row.group == sector.group)
        }
        try checkSafety(folder)
        print("Scan, layout and cleanup checks passed")
    }

    static func checkSafety(_ folder: URL) throws {
        let fm = FileManager.default
        let target = folder.appendingPathComponent("nested")
        let original = target.appendingPathComponent("note")
        try fm.createDirectory(at: target, withIntermediateDirectories: true)
        try Data("first".utf8).write(to: original)
        let root = try Scanner.run(folder).root
        let dir = root.children!.first { $0.name == "nested" }!
        let file = dir.children!.first!
        func refused(_ entry: Entry) {
            do { try Cleanup.validate(entry, in: root); assertionFailure("expected refusal") }
            catch {}
        }
        try Cleanup.validate(dir, in: root)
        try Cleanup.validate(file, in: root)
        refused(root)
        refused(root.children!.first { $0.name == "sub" }!)
        try Data("hidden".utf8).write(to: target.appendingPathComponent(".new"))
        refused(dir)
        let moved = target.appendingPathComponent("moved")
        try fm.moveItem(at: original, to: moved)
        try Data("other".utf8).write(to: original)
        refused(file)
        try fm.moveItem(at: original, to: target.appendingPathComponent("other"))
        try fm.createSymbolicLink(at: original, withDestinationURL: moved)
        refused(file)
        let data = try Data(contentsOf: moved)
        assert(data == Data("first".utf8))
    }
}
