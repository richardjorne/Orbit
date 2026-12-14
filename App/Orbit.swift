import SwiftUI

func size(_ bytes: Int64) -> String {
    bytes == 0 ? "0 KB" : ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}

@main struct Orbit: App {
    @AppStorage("orbitAppearance") private var theme = Theme.copper

    var body: some Scene {
        WindowGroup("Orbit") {
            Browser().frame(minWidth: 820, idealWidth: 1040, minHeight: 570, idealHeight: 720)
                .environment(\.orbitTheme, theme)

        }.windowStyle(HiddenTitleBarWindowStyle())
        .commands { CommandGroup(replacing: .newItem) {} }
        Settings {
            AppearanceSettings(selection: $theme)
        }
    }
}

@MainActor final class Store: ObservableObject {
    @Published var searching = false
    @Published var filters = Filters() { didSet { if filters != oldValue { refreshRows() } } }
    var filtered: Bool { !query.isEmpty || filters != Filters() }
    func resetSearch() { query = ""; filters = Filters() }
    func toggleSearch() {
        searching.toggle()
        if !searching { resetSearch() }
    }
    @Published var trail = [Entry]() { didSet { refreshRows() } }
    @Published var allFiles = false { didSet { refreshRows() } }
    @Published var rows = [FileRow]()
    @Published var listing = false
    private var listingProgress: Progress?
    private let queue = DispatchQueue(label: "Orbit.files", qos: .userInitiated)

    private func refreshRows() {
        listingProgress?.cancel()
        hover = nil
        rows = []
        listing = false
        guard let root = trail.last, allFiles || filtered else { return }
        listing = true
        let token = Progress(totalUnitCount: -1)
        listingProgress = token
        let recursive = allFiles
        let text = query
        let selected = filters
        queue.asyncAfter(deadline: .now() + (text.isEmpty ? 0 : 0.15)) {
            guard !token.isCancelled else { return }
            let result = FileRow.list(root, recursive: recursive, query: text, filters: selected, progress: token)
            DispatchQueue.main.async {
                guard !token.isCancelled else { return }
                self.rows = result
                self.listing = false
            }
        }
    }
    @Published var hover: Entry?
    @Published var basket = [Entry]()
    @Published var scanName = ""
    @Published var activity = ScanActivity(path: "", files: 0, folders: 0)
    @Published var percent = 0
    @Published var query = "" { didSet { if query != oldValue { refreshRows() } } }
    @Published var dropping = false
    @Published var busy = false
    @Published var skipped = 0
    @Published var free: Int64?
    @Published var issue: String?
    @Published var cleaning = false
    @Published var accessGuide = false
    @Published var review = false
    @Published var confirm = false
    private var progress: Progress?

    func home() {
        trail = []
        basket = []
        resetSearch()
        searching = false
        allFiles = false
    }

    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "扫描"
        if panel.runModal() == .OK, let url = panel.url { scan(url) }
    }

    func scan(_ url: URL) {
        guard !busy && !cleaning else { return }
        percent = 0
        scanName = url.path == "/" ? "系统磁盘" : url.lastPathComponent
        activity = ScanActivity(path: url.path, files: 0, folders: 0)
        resetSearch()
        searching = false
        busy = true
        hover = nil
        let token = Progress(totalUnitCount: -1)
        progress = token
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result {
                try Scanner.run(url, progress: token, activity: { update in
                    DispatchQueue.main.async {
                        guard !token.isCancelled, self.progress === token, self.busy else { return }
                        self.activity = update
                    }
                }) { percent in
                    DispatchQueue.main.async {
                        guard !token.isCancelled, self.progress === token, self.busy else { return }
                        self.percent = percent
                    }
                }
            }
            DispatchQueue.main.async {
                guard !token.isCancelled, self.progress === token else { return }
                if case .success = result {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                        guard !token.isCancelled, self.progress === token else { return }
                        self.finish(result, url)
                    }
                } else {
                    self.finish(result, url)
                }
            }
        }
    }

    private func finish(_ result: Result<Scan, Error>, _ url: URL) {
        busy = false
        switch result {
        case .success(let scan):
            trail = [scan.root]
            basket = []
            skipped = scan.skipped
            free = (try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity).map(Int64.init)
        case .failure(let error): issue = "无法扫描 \(url.path)\n\(error.localizedDescription)"
        }
    }

    func cancel() { progress?.cancel(); busy = false }

    func open(_ item: Entry?) {
        hover = nil
        if let item = item, item.children == nil { NSWorkspace.shared.activateFileViewerSelecting([item.url]); return }
        query = ""
        guard let item = item else {
            if trail.count > 1 { trail.removeLast() }
            return
        }

        guard let root = trail.last else { return }
        var cursor = root
        while let next = cursor.children?.first(where: {
            item.url.path == $0.url.path || item.url.path.hasPrefix($0.url.path + "/")
        }) {
            trail.append(next)
            if next.url == item.url { break }
            cursor = next
        }
    }

    func collect(_ item: Entry) {
        if basket.contains(where: { item.url.path.hasPrefix($0.url.path + "/") }) { return }
        basket.removeAll { $0.url.path.hasPrefix(item.url.path + "/") }
        basket.append(item)
    }

    func trash() {
        guard let root = trail.first, !basket.isEmpty, !cleaning, !busy else { return }
        let selected = basket
        cleaning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try Cleanup.moveToTrash(selected, in: root) }
            DispatchQueue.main.async {
                self.cleaning = false
                if case .failure(let error) = result {
                    self.issue = "已停止清理。请检查废纸篓和重新扫描后的结果。\n" + error.localizedDescription
                }
                self.basket = []
                self.trail = []
                self.scan(root.url)
            }
        }
    }
}
