import SwiftUI

extension View {
    @ViewBuilder func orbitButton(prominent: Bool = false) -> some View {
        if #available(macOS 26, *) {
            if prominent { self.buttonStyle(.glassProminent).buttonBorderShape(.capsule) }
            else { self.buttonStyle(.glass).buttonBorderShape(.capsule) }
        } else {
            self.buttonStyle(PlainButtonStyle()).padding(.horizontal, 12).padding(.vertical, 7)
                .foregroundColor(prominent ? .white : .primary)
                .background(Capsule().fill(prominent ? Color.accentColor : Color.primary.opacity(0.075)))
        }
    }

    @ViewBuilder func orbitBar() -> some View {
        if #available(macOS 26, *) {
            self.glassEffect(.regular, in: Capsule())
        } else {
            self.background(Color.primary.opacity(0.065)).clipShape(Capsule())
        }
    }
}

private struct RollingDigits: ViewModifier {
    let value: Int64
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        if #available(macOS 14, *), !reduce {
            content.contentTransition(.numericText(value: Double(value)))
                .animation(.easeOut(duration: 0.18), value: value)
        } else {
            content
        }
    }
}

extension View {
    func rolling<T: BinaryInteger>(_ value: T) -> some View {
        modifier(RollingDigits(value: Int64(value)))
    }
}

struct OrbitSymbol: View {
    let name: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        if #available(macOS 14, *), !reduce {
            Image(systemName: name).contentTransition(.symbolEffect(.replace))
                .animation(.easeInOut(duration: 0.22), value: name)
        } else {
            Image(systemName: name)
        }
    }
}

struct ScanPanel: View {
    @ObservedObject var store: Store
    @Environment(\.orbitTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduce

    private var symbol: String {
        if store.percent == 100 { return "checkmark.circle.fill" }
        if store.percent == 0 { return "internaldrive.fill" }
        let path = store.activity.path
        if path.contains(".app/") || path.hasSuffix(".app") { return "square.grid.2x2.fill" }
        if path.contains("/Pictures/") { return "photo.fill" }
        if path.contains("/Music/") { return "music.note" }
        if path.contains("/Movies/") { return "film.fill" }
        return "folder.fill"
    }

    var body: some View {
        VStack(spacing: 0) {
            OrbitSymbol(name: symbol).font(.system(size: 31, weight: .medium))
                .foregroundColor(theme.detail).frame(width: 72, height: 72)
                .background(Circle().fill(theme.accent.opacity(0.13)))
                .padding(.bottom, 28)
            GeometryReader { bounds in
                Capsule().fill(Color.primary.opacity(0.1))
                    .overlay(Capsule().fill(theme.accent)
                        .frame(width: bounds.size.width * CGFloat(store.percent) / 100)
                        .animation(reduce ? nil : .linear(duration: 0.12)), alignment: .leading)
            }.frame(width: 320, height: 7).accessibilityHidden(true)
            Text("\(store.percent)%").font(.system(size: 13, weight: .medium, design: .rounded))
                .rolling(store.percent).foregroundColor(theme.muted).padding(.top, 11)
                .accessibilityLabel(Text("扫描进度 \(store.percent)%"))
            Text("正在扫描 \(store.scanName)").font(.system(size: 20, weight: .semibold))
                .lineLimit(1).truncationMode(.middle).padding(.top, 22)
            Text(store.activity.path).lineLimit(1).truncationMode(.middle)
                .foregroundColor(theme.muted).padding(.top, 9)
            HStack(spacing: 16) {
                Text("\(store.activity.files) 个文件").rolling(store.activity.files)
                Text("\(store.activity.folders) 个文件夹").rolling(store.activity.folders)
            }.font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(theme.muted).padding(.top, 28)
            Button("停止扫描", action: store.cancel).keyboardShortcut(.cancelAction).orbitButton()
                .disabled(store.percent == 100).padding(.top, 20)
        }.frame(width: 490)
    }
}
