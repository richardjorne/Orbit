import SwiftUI

struct StartView: View {
    @ObservedObject var store: Store
    @Environment(\.orbitTheme) private var theme

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                OrbitMark().scaleEffect(min(1.14, min(geo.size.width * 0.44, geo.size.height * 0.82) / 440))
                    .frame(width: geo.size.width * 0.46)
                VStack(alignment: .leading, spacing: 16) {
                    Text("ORBIT").tracking(5).font(.system(size: 13, weight: .bold)).foregroundColor(theme.detail)
                    Text("选择扫描位置").font(.system(size: 32, weight: .semibold))
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            tile("系统磁盘", "启动磁盘", "internaldrive.fill", 0) {
                                store.scan(URL(fileURLWithPath: "/", isDirectory: true))
                            }
                            tile("用户文件夹", "当前用户的主目录", "house.fill", 1) {
                                store.scan(FileManager.default.homeDirectoryForCurrentUser)
                            }
                        }
                        HStack(spacing: 12) {
                            tile("应用程序", "/Applications", "square.grid.2x2.fill", 2) {
                                store.scan(URL(fileURLWithPath: "/Applications", isDirectory: true))
                            }
                            tile("自定义文件夹", store.dropping ? "松开即可扫描" : "选择或拖入文件夹", "folder.badge.plus", 3, action: store.choose)
                                .keyboardShortcut("o")
                        }
                    }
                    Divider()
                    Button(action: { store.accessGuide = true }) {
                        HStack(spacing: 10) {
                            Image(systemName: "lock.shield").foregroundColor(theme.detail).font(.system(size: 19))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("完全磁盘访问权限").fontWeight(.medium)
                                Text("可选 · 扫描更多受保护的位置").font(.caption).foregroundColor(theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(theme.muted)
                        }.padding(.vertical, 4).contentShape(Rectangle())
                    }.buttonStyle(PlainButtonStyle())
                }.frame(maxWidth: 456).padding(.trailing, 38)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.sheet(isPresented: $store.accessGuide) { guide }
    }

    private func tile(_ title: String, _ subtitle: String, _ icon: String, _ index: Int, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: icon).font(.system(size: 22)).foregroundColor(Color(theme.color(index)))
                    Spacer()
                    Image(systemName: "arrow.up.right").foregroundColor(theme.muted).font(.caption)
                }.frame(height: 28).padding(.bottom, 5)
                Text(title).font(.system(size: 15, weight: .semibold))
                Text(subtitle).font(.caption).foregroundColor(theme.muted).lineLimit(1)
            }.padding(15).frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(ScanTileStyle())
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("完全磁盘访问权限", systemImage: "lock.shield").font(.title2)
            Text("此权限可减少部分访问提示，也允许 Orbit 读取邮件、信息等敏感数据。仅在需要时开启。")
            Text("在“隐私与安全性”中打开“完全磁盘访问权限”，点按 + 添加当前 Orbit.app 并启用。较早的系统请前往“安全性与隐私”中的“隐私”。")
            Text("按系统提示重新打开 Orbit，再选择扫描位置。不开启也可以扫描有权访问的文件夹。").foregroundColor(.secondary)
            HStack {
                Button("暂不开启") { store.accessGuide = false }.orbitButton()
                Spacer()
                Button("打开系统设置") {
                    store.accessGuide = false
                    let link = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!
                    if !NSWorkspace.shared.open(link) { store.issue = "请手动打开系统设置，前往隐私与安全性。" }
                }.orbitButton(prominent: true)
            }
        }.padding(26).frame(width: 490).fixedSize(horizontal: false, vertical: true)
    }
}

private struct ScanTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return configuration.label.background(
            Group {
                if #available(macOS 26, *) {
                    Color.clear.glassEffect(.regular.interactive(), in: shape)
                } else {
                    shape.fill(Color.primary.opacity(0.06)).overlay(shape.stroke(Color.primary.opacity(0.10)))
                }
            }.allowsHitTesting(false)
        ).opacity(configuration.isPressed ? 0.66 : 1)
    }
}
