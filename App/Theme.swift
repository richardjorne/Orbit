import SwiftUI

enum Theme: String, CaseIterable {
    case copper, studio
    var name: String { self == .studio ? "Studio" : "暖铜" }
    var base: Color {
        self == .studio ? Color(red: 0.048, green: 0.094, blue: 0.098) : Color(red: 0.078, green: 0.083, blue: 0.112)
    }
    var accent: Color {
        self == .studio ? Color(red: 0.28, green: 0.56, blue: 0.49) : Color(red: 0.78, green: 0.405, blue: 0.255)
    }
    var muted: Color {
        self == .studio ? Color(red: 0.60, green: 0.69, blue: 0.66) : Color(red: 0.68, green: 0.675, blue: 0.72)
    }
    var detail: Color {
        self == .studio ? Color(red: 0.72, green: 0.81, blue: 0.59) : Color(red: 0.90, green: 0.63, blue: 0.46)
    }

    func color(_ group: Int, _ depth: Int = 0, _ branch: Int = 0) -> NSColor {
        let palette = self == .studio ? [0.455,0.225,0.115,0.54,0.374,0.06,0.605,0.915]
                                      : [0.058,0.461,0.591,0.696,0.946,0.118,0.33,0.81]
        let saturation = self == .studio
            ? 0.52 - 0.026 * Double(min(depth, 8)) - 0.065 * Double(branch % 2)
            : 0.60 - 0.028 * Double(min(depth, 8)) - 0.09 * Double(branch % 2)
        let brightness = self == .studio
            ? 0.76 + 0.012 * Double(min(depth, 7)) - 0.07 * Double(branch % 3)
            : 0.83 - 0.054 * Double(branch % 3)
        let shift = [0.0,0.034,-0.033,0.018,-0.017][branch % 5]
        let h = palette[group % palette.count] + shift + min(Double(depth), 7) * 0.004
        return NSColor(calibratedHue: (1+h).truncatingRemainder(dividingBy: 1), saturation: saturation, brightness: brightness, alpha: 1)
    }
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.copper }
extension EnvironmentValues {
    var orbitTheme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

struct AppearanceSettings: View {
    @Binding var selection: Theme
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("外观主题").font(.headline)
            HStack(spacing: 16) {
                ForEach(Theme.allCases, id: \.self) { option in
                    Button(action: { selection = option }) {
                        VStack(spacing: 10) {
                            ZStack {
                                Backdrop()
                                OrbitMark().scaleEffect(0.21).frame(width: 96, height: 96)
                            }
                            .environment(\.orbitTheme, option)
                            .frame(width: 162, height: 106)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                            .overlay(RoundedRectangle(cornerRadius: 13).stroke(option.detail.opacity(selection == option ? 1 : 0), lineWidth: 2))
                            .allowsHitTesting(false)
                            HStack {
                                Text(option.name)
                                if selection == option { Image(systemName: "checkmark.circle.fill").foregroundColor(option.detail) }
                            }
                        }.contentShape(Rectangle())
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }.padding(24).fixedSize()
    }
}
