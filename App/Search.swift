import SwiftUI

private struct SearchInput: NSViewRepresentable {
    @Binding var query: String
    class Delegate: NSObject, NSTextFieldDelegate {
        var value: Binding<String>
        init(_ value: Binding<String>) { self.value = value }
        func controlTextDidChange(_ notification: Notification) {
            guard let input = notification.object as? NSTextField else { return }
            value.wrappedValue = input.stringValue
        }
    }
    func makeCoordinator() -> Delegate { Delegate($query) }
    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.placeholderString = "搜索名称"
        field.usesSingleLineMode = true
        field.delegate = context.coordinator
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        DispatchQueue.main.async { field.window?.makeFirstResponder(field) }
        return field
    }
    func updateNSView(_ field: NSTextField, context: Context) {
        if field.stringValue != query { field.stringValue = query }
    }
}

struct SearchTools: View {
    @ObservedObject var store: Store
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 6) {
                tab("当前目录", false)
                tab("所有文件", true)
                Button(action: {
                    withAnimation(reduce ? nil : .easeInOut(duration: 0.18)) { store.toggleSearch() }
                }) {
                    OrbitSymbol(name: store.searching ? "xmark" : "magnifyingglass")
                        .frame(width: 24, height: 24)
                }.orbitIcon().keyboardShortcut("f")
                    .help(store.searching ? "关闭并清除筛选" : "搜索与筛选")
            }
            if store.searching {
                HStack {
                    SearchInput(query: $store.query).frame(height: 18)
                    if !store.listing { Text("\(count) 项").font(.caption).foregroundColor(.secondary) }
                    Button("重置", action: store.resetSearch).orbitButton().disabled(!store.filtered)
                }.padding(8).background(RoundedRectangle(cornerRadius: 9).fill(Color.primary.opacity(0.065)))
                HStack {
                    Menu {
                        ForEach(Age.allCases, id: \.self) { age in
                            Button(age.rawValue) { store.filters.age = age }
                        }
                    } label: { Label(store.filters.age.rawValue, systemImage: "calendar") }.padding(6).orbitFilter(selected: store.filters.age != .any).help("修改日期")
                    Menu {
                        ForEach(FileKind.allCases.filter { !store.allFiles || $0 != .folder }, id: \.self) { kind in
                            Button(kind.rawValue) { store.filters.kind = kind }
                        }
                    } label: { Label(store.filters.kind.rawValue, systemImage: "doc") }.padding(6).orbitFilter(selected: store.filters.kind != .any).help("文件类型")
                }.menuStyle(BorderlessButtonMenuStyle()).padding(.horizontal, 4)
            }
        }
    }

    private func tab(_ title: String, _ recursive: Bool) -> some View {
        let selected = store.allFiles == recursive
        return Button(action: {
            guard !selected else { return }
            if recursive && store.filters.kind == .folder { store.filters.kind = .any }
            store.allFiles = recursive
        }) {
            Text(title).font(.system(size: 12, weight: .medium)).frame(maxWidth: .infinity)
                .padding(.vertical, 7).foregroundColor(selected ? .primary : .secondary)
                .orbitFilter(selected: selected)
                .contentShape(Rectangle())
        }.buttonStyle(PlainButtonStyle())
    }
}
