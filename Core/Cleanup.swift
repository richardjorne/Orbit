import Foundation
import Darwin

enum Cleanup {
    struct Refusal: LocalizedError {
        let path: String
        var errorDescription: String? { "无法安全确认该项目。它可能受保护、已发生变化，或含未扫描的内容。请重新扫描并核对。\n" + path }
    }

    private static func inspect(_ url: URL) throws -> stat {
        var info = stat()
        guard url.withUnsafeFileSystemRepresentation({ ptr in
            guard let ptr = ptr else { return false }
            return lstat(ptr, &info) == 0
        }), info.st_mode & S_IFMT != S_IFLNK else { throw Refusal(path: url.path) }
        return info
    }

    static func validate(_ item: Entry, in root: Entry) throws {
        let url = item.url
        let path = url.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let protected = ["/", "/Users", "/Applications", "/Library", "/Volumes", home, home + "/Library"] +
            ["Desktop","Documents","Downloads","Movies","Music","Pictures","Public"].map { home + "/" + $0 }
        guard !protected.contains(path), url.isFileURL, !path.contains("\0"),
              url.standardizedFileURL.path == path,
              !["/System","/private","/usr","/bin","/sbin","/dev","/Library","/Applications/Utilities",home + "/.Trash"]
                .contains(where: { path == $0 || path.hasPrefix($0 + "/") }),
              !Bundle.main.bundleURL.path.hasPrefix(path + "/"), Bundle.main.bundleURL.path != path,
              path.hasPrefix(root.url.path == "/" ? "/" : root.url.path + "/") else { throw Refusal(path: path) }

        var parent = url.deletingLastPathComponent()
        while true {
            let info = try inspect(parent)
            guard info.st_mode & S_IFMT == S_IFDIR else { throw Refusal(path: parent.path) }
            if parent.path == root.url.path {
                guard info.st_dev == root.stamp?.device, info.st_ino == root.stamp?.inode else {
                    throw Refusal(path: parent.path)
                }
                break
            }
            if parent.path == "/" { throw Refusal(path: path) }
            parent = parent.deletingLastPathComponent()
        }
        try verifyTree(item, device: try inspect(url.deletingLastPathComponent()).st_dev)
    }

    private static func verifyTree(_ entry: Entry, device: dev_t) throws {
        let url = entry.url
        let info = try inspect(url)
        guard info.st_dev == device, FileStamp(info) == entry.stamp else { throw Refusal(path: url.path) }
        if let children = entry.children {
            guard info.st_mode & S_IFMT == S_IFDIR else { throw Refusal(path: url.path) }
            let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
            // This also rejects skipped links, unreadable children and uncounted hard links.
            guard names.count == children.count else { throw Refusal(path: url.path) }
            for child in children {
                guard child.url.deletingLastPathComponent().path == url.path else { throw Refusal(path: url.path) }
                try verifyTree(child, device: device)
            }
            guard FileStamp(try inspect(url)) == entry.stamp else { throw Refusal(path: url.path) }
        } else {
            guard info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1 else { throw Refusal(path: url.path) }
        }
    }

    static func moveToTrash(_ items: [Entry], in root: Entry) throws {
        for item in items { try validate(item, in: root) }
        for item in items {
            var coordinationError: NSError?
            var result: Result<Void, Error>?
            NSFileCoordinator().coordinate(writingItemAt: item.url, options: .forDeleting, error: &coordinationError) { url in
                result = Result {
                    guard url.path == item.url.path else { throw Refusal(path: item.url.path) }
                    try validate(item, in: root)
                    try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                }
            }
            if let error = coordinationError { throw error }
            guard let result = result else { throw Refusal(path: item.url.path) }
            try result.get()
        }
    }
}
