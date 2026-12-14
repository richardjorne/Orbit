import SwiftUI
import UniformTypeIdentifiers

struct Browser: View {
    @StateObject private var store = Store()
    @Environment(\.accessibilityReduceMotion) private var reduce

    @Environment(\.orbitTheme) private var theme

    var body: some View {
        ZStack {
            Backdrop()
            if store.cleaning {
                ProgressView("正在核对项目并移入废纸篓…")
            } else if store.busy {
                ScanPanel(store: store)
            } else if let root = store.trail.last {
                HStack(spacing: 22) {
                    VStack(spacing: 14) {
                        header
                        disk(root)
                        footer
                    }
                    sidebar(root).frame(width: 330)
                }.padding(.horizontal, 22).padding(.bottom, 18).padding(.top, 30)
            } else {
                StartView(store: store)
                    .onDrop(of: [UTType.fileURL], isTargeted: $store.dropping, perform: drop)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.detail.opacity(store.dropping ? 1 : 0), lineWidth: 2).padding(8).allowsHitTesting(false))
            }
        }.accentColor(theme.accent)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $store.review) { collection }
        .alert(isPresented: Binding(get: { store.issue != nil }, set: { if !$0 { store.issue = nil } })) {
            Alert(title: Text("操作未完成"), message: Text(store.issue ?? ""))
        }
    }

    private func drop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadObject(ofClass: NSURL.self) { object, _ in
            DispatchQueue.main.async {
                guard !store.busy else { return }
                guard let url = object as? URL, url.isFileURL,
                      (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true else {
                    store.issue = "请拖入磁盘或文件夹。"
                    return
                }
                store.scan(url)
            }
        }
        return true
    }

    private func navigate(_ entry: Entry?) {
        withAnimation(reduce ? nil : .easeOut(duration: 0.20)) { store.open(entry) }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Button(action: store.home) { Image(systemName: "house").frame(width: 24, height: 24) }
                .orbitIcon().help("返回扫描首页并清空待清理列表")
            Button(action: store.choose) { Image(systemName: "folder").frame(width: 24, height: 24) }
                .orbitIcon().keyboardShortcut("o").help("选择文件夹")
            Button(action: { navigate(nil) }) { Image(systemName: "chevron.left").frame(width: 24, height: 24) }
                .orbitIcon().keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(store.trail.count < 2).help("上一级")
            ForEach(store.trail.indices.suffix(2), id: \.self) { i in
                if i > 0 { Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary) }
                Button(store.trail[i].name) {
                    store.query = ""
                    store.hover = nil
                    store.trail = Array(store.trail.prefix(i + 1))
                }.orbitButton().lineLimit(1).truncationMode(.middle)
                    .foregroundColor(i == store.trail.count - 1 ? .primary : theme.muted)
            }
            Spacer()
            Button(action: { if let root = store.trail.first { store.scan(root.url) } }) {
                Image(systemName: "arrow.clockwise").frame(width: 24, height: 24)
            }.orbitIcon().keyboardShortcut("r").help("重新扫描并清空待清理列表")
        }.padding(.vertical, 8)
    }

    private func disk(_ root: Entry) -> some View {
        let item = store.hover ?? root
        return VStack(spacing: 10) {
            GeometryReader { bounds in
                let diameter = min(bounds.size.width, bounds.size.height)
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.09), style: StrokeStyle(lineWidth: 1, dash: [1, 5]))
                    Circle().fill(theme.base.opacity(0.92)).frame(width: diameter * 0.22, height: diameter * 0.22)
                    Chart(theme: theme, root: root, highlight: store.hover?.url, hover: { store.hover = $0 }, select: navigate, collect: store.collect)
                        .id(root.url).transition(.opacity.combined(with: .scale(scale: 0.94)))
                    VStack(spacing: 4) {
                        Text(size(item.bytes)).rolling(item.bytes).font(.system(size: 20, weight: .semibold, design: .rounded))
                        Text(store.hover == nil ? "总占用" : share(item, root)).font(.caption).foregroundColor(theme.muted)
                    }.lineLimit(1).minimumScaleFactor(0.5).frame(width: diameter * 0.19).allowsHitTesting(false)
                }.frame(width: bounds.size.width, height: bounds.size.height)
            }
            HStack(spacing: 7) {
                OrbitSymbol(name: store.hover == nil ? "cursorarrow" : item.children == nil ? "doc" : "folder")
                Text(store.hover?.url.path ?? (root.bytes == 0 ? "没有可绘制的磁盘占用" : "点击扇区查看内容，点击圆心返回"))
                    .lineLimit(1).truncationMode(.middle)
            }.foregroundColor(theme.muted).font(.system(size: 12))
        }
    }

    private func share(_ item: Entry, _ root: Entry) -> String {
        let value = 100 * Double(item.bytes) / Double(max(1, root.bytes))
        return value > 0 && value < 0.1 ? "<0.1%" : String(format: "%.1f%%", value)
    }

    private func sidebar(_ root: Entry) -> some View {
        let items = root.children ?? []
        let custom = store.allFiles || store.filtered
        let rows = store.rows
        let count = custom ? rows.count : items.count
        return VStack(alignment: .leading, spacing: 10) {
            Text(root.name).lineLimit(1).truncationMode(.middle).font(.system(size: 16, weight: .medium)).foregroundColor(theme.muted)
            Text(size(root.bytes)).font(.system(size: 36, weight: .semibold, design: .rounded))
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(0..<min(12, items.count), id: \.self) { i in
                        Color(theme.color(i)).frame(width: geo.size.width * CGFloat(items[i].bytes) / CGFloat(max(1, root.bytes)))
                    }
                }
            }.frame(height: 6).background(Color.primary.opacity(0.12)).clipShape(Capsule())
            SearchTools(store: store, count: count)
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 2) {
                    if store.listing {
                        ProgressView().scaleEffect(0.65).padding()
                    } else if count == 0 {
                        Text("没有匹配的项目").foregroundColor(theme.muted).padding()
                    } else {
                        ForEach(0..<count, id: \.self) { i in
                            if custom {
                                let file = rows[i]
                                row(file.entry, file.group, root, file.depth, file.branch)
                            } else {
                                row(items[i], i, root)
                            }
                        }
                    }
                }.padding(.horizontal, 9).padding(.vertical, 7)
            }
            .padding(.horizontal, -9)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(root.url.path + String(store.allFiles) + store.query)
            if let free = store.free {
                Divider()
                HStack { Text("所在卷可用"); Spacer(); Text(size(free)) }.foregroundColor(theme.muted)
            }
        }
        .padding(18).panelSurface()
    }

    private func row(_ item: Entry, _ index: Int, _ root: Entry, _ depth: Int = 0, _ branch: Int = 0) -> some View {
        let added = store.basket.contains { $0.url == item.url || item.url.path.hasPrefix($0.url.path + "/") }
        let active = store.hover?.url == item.url
        let color = Color(theme.color(index, depth, branch))
        let showAction = active || added
        return HStack(spacing: 4) {
            Button(action: { navigate(item) }) {
                HStack(spacing: 7) {
                    Image(systemName: item.children == nil ? "doc.fill" : "folder.fill").foregroundColor(color).frame(width: 17)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).lineLimit(1).truncationMode(.middle)
                        if store.allFiles {
                            Text(item.url.deletingLastPathComponent().path).font(.caption2)
                                .lineLimit(1).truncationMode(.head).foregroundColor(theme.muted)
                        }
                    }
                    Spacer(minLength: 0)
                    Text(size(item.bytes)).fixedSize()
                }.padding(.leading, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
            }.buttonStyle(PlainButtonStyle()).help(item.url.path)
            Group {
                if showAction {
                    Button(action: { store.collect(item) }) {
                        OrbitSymbol(name: added ? "checkmark" : "plus")
                            .foregroundColor(color).frame(width: 19, height: 19)
                    }.orbitIcon().disabled(added).help(added ? "已加入待清理列表" : "加入待清理列表")
                } else {
                    Text(share(item, root)).foregroundColor(theme.muted).font(.caption)
                }
            }.frame(width: 46)
        }.frame(maxWidth: .infinity).frame(height: store.allFiles ? 46 : 38)
            .modifier(RowHighlight(active: active, color: color))
            .contentShape(Rectangle()).onHover { inside in
                if inside { store.hover = item }
                else if store.hover?.url == item.url { store.hover = nil }
            }
            .contextMenu {
                Button("在访达中显示") { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
                Button("加入待清理列表") { store.collect(item) }.disabled(added)
            }
    }


    private var footer: some View {
        HStack(spacing: 8) {
            OrbitSymbol(name: store.basket.isEmpty ? "tray" : "tray.full.fill").font(.system(size: 18)).foregroundColor(theme.detail)
            Text(store.basket.isEmpty ? "待清理" : "待清理  \(store.basket.count) 项")
            Text(size(store.basket.reduce(0) { $0 + $1.bytes })).foregroundColor(theme.muted)
            Spacer()
            if store.skipped > 0 {
                Text("已跳过 \(store.skipped) 项").font(.caption).foregroundColor(theme.muted)
                    .help("含符号链接、其他卷或无权访问的项目")
            }
            Button("查看并清理") { store.review = true }.orbitButton(prominent: true).disabled(store.basket.isEmpty)
        }.lineLimit(1).minimumScaleFactor(0.8).padding(.leading, 14).padding(.trailing, 9).padding(.vertical, 8).orbitBar()
    }
    private var collection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("待清理项目").font(.title2)
            Text("请核对完整路径。文件夹会整体移入废纸篓。若项目已变化或含未扫描内容，清理会停止。")
            List(store.basket) { item in
                HStack {
                    Text(item.url.path).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text(size(item.bytes))
                    Button("移出") { store.basket.removeAll { $0.id == item.id } }.orbitButton()
                }
            }
            HStack {
                Button("返回") { store.review = false }.orbitButton()
                Spacer()
                Button("移入废纸篓…") { store.confirm = true }.orbitButton(prominent: true).disabled(store.basket.isEmpty)
            }
        }.padding(24).frame(width: 640, height: 420)
        .alert(isPresented: $store.confirm) {
            Alert(title: Text("确定将这 \(store.basket.count) 项移入废纸篓？"),
                  message: Text("清空废纸篓后才会释放空间。"),
                  primaryButton: .destructive(Text("移入废纸篓")) { store.review = false; store.trash() },
                  secondaryButton: .cancel(Text("取消")))
        }
    }
}
