import Foundation

func benchmark() throws {
    let fm = FileManager.default
    let url = URL(fileURLWithPath: fm.currentDirectoryPath + "/.build/" + UUID().uuidString)
    try fm.createDirectory(at: url, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: url) }
    for i in 0..<100 {
        let dir = url.appendingPathComponent(String(i))
        try fm.createDirectory(at: dir, withIntermediateDirectories: false)
        for j in 0..<200 {
            try Data("abc".utf8).write(to: dir.appendingPathComponent(String(j)))
        }
    }
    for _ in 0..<4 {
        let start = ProcessInfo.processInfo.systemUptime
        let scan = try Scanner.run(url)
        precondition(scan.root.children?.reduce(0) { $0 + ($1.children?.count ?? 0) } == 20000)
        print(scan.root.bytes, scan.skipped, ProcessInfo.processInfo.systemUptime - start)
    }
}
