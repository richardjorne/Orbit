import Foundation

enum FileKind: String, CaseIterable, Sendable {
    case any = "全部类型", folder = "文件夹", image = "图片", video = "视频", audio = "音频", document = "文档", archive = "压缩包", other = "其他文件"

    static func classify(_ item: Entry) -> Self {
        if item.children != nil { return .folder }
        switch item.url.pathExtension.lowercased() {
        case "jpeg","jpg","tif","tiff","png","heic","heif","gif","webp","svg","raw","dng","avif","psd": return .image
        case "mov","mp4","mkv","avi","webm","m4v","mpeg","wmv": return .video
        case "mp3","wav","aac","m4a","flac","ogg","aiff","alac": return .audio
        case "pdf","txt","md","csv","rtf","doc","docx","xls","xlsx","ppt","pptx","pages","numbers","key","epub": return .document
        case "zip","rar","gz","tar","7z","xz","bz2","zst": return .archive
        default: return .other
        }
    }
}

enum Age: String, CaseIterable, Sendable {
    case any = "不限日期", week = "最近 7 天", month = "最近 30 天", year = "超过 1 年"
}

struct Filters: Equatable, Sendable {
    var kind = FileKind.any
    var age = Age.any

    func predicate(now: Date = Date()) -> (Entry) -> Bool {
        let calendar = Calendar.current
        let boundary: Date
        switch age {
        case .any: boundary = .distantPast
        case .week: boundary = calendar.date(byAdding: .day, value: -7, to: now)!
        case .month: boundary = calendar.date(byAdding: .day, value: -30, to: now)!
        case .year: boundary = calendar.date(byAdding: .year, value: -1, to: now)!
        }
        return { item in
            (self.age == .year ? item.modified < boundary : item.modified >= boundary) &&
            (self.kind == .any || FileKind.classify(item) == self.kind)
        }
    }
}

struct FileRow: Sendable {
    let entry: Entry
    let group: Int
    let depth: Int
    let branch: Int

    static func list(_ root: Entry, recursive: Bool, query: String, filters: Filters = Filters(), progress: Progress) -> [FileRow] {
        let matches = filters.predicate()
        var rows = [FileRow]()
        func visit(_ parent: Entry, _ depth: Int, _ group: Int?, _ branch: Int) {
            guard let children = parent.children else { return }
            for (index, item) in children.enumerated() {
                if progress.isCancelled { return }
                let tone = depth == 0 ? 0 : (branch + index) % 5
                if recursive && item.children != nil {
                    visit(item, depth + 1, group ?? index, tone)
                } else if (query.isEmpty || item.name.localizedCaseInsensitiveContains(query)) && matches(item) {
                    rows.append(FileRow(entry: item, group: group ?? index, depth: depth, branch: tone))
                }
            }
        }
        visit(root, 0, nil, 0)
        if recursive && !progress.isCancelled { rows.sort { $0.entry.bytes > $1.entry.bytes } }
        return rows
    }
}
