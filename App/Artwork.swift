import SwiftUI

extension Color {
    static let indigoTone = Color(red: 0.28, green: 0.22, blue: 0.42)
}

struct Backdrop: View {
    @Environment(\.orbitTheme) private var theme
    var body: some View {
        ZStack {
            theme.base
            if theme == .studio {
                RadialGradient(gradient: Gradient(colors: [theme.accent.opacity(0.17), .clear]),
                               center: UnitPoint(x: 0.32, y: 0.51), startRadius: 0, endRadius: 440)
            } else {
                RadialGradient(gradient: Gradient(colors: [theme.accent.opacity(0.095), .clear]),
                               center: UnitPoint(x: 0.28, y: 0.45), startRadius: 0, endRadius: 580)
                RadialGradient(gradient: Gradient(colors: [Color.indigoTone.opacity(0.12), .clear]),
                               center: .bottomTrailing, startRadius: 0, endRadius: 500)
            }
        }.ignoresSafeArea()
    }
}

// Decorative rings on the start screen are independent of scan results.
struct OrbitMark: View {
    @Environment(\.orbitTheme) private var theme
    @StateObject private var motion = Motion()
    @Environment(\.accessibilityReduceMotion) private var reduce
    private final class Motion: ObservableObject { @Published var expanded = false }
    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle().stroke(Color.primary.opacity(0.09), lineWidth: 0.7)
                    .padding(CGFloat(i * 34))
            }
            ForEach(0..<8) { i in
                Petal(index: i)
            }
            .rotationEffect(.degrees(motion.expanded ? 9 : 0))
            Circle().fill(theme.base).frame(width: 114, height: 114)
                .overlay(Circle().stroke(Color.white.opacity(0.12)))
            Image("OrbitMark").resizable().frame(width: 78, height: 78)
                .shadow(color: theme.detail.opacity(0.17), radius: 12)
        }.frame(width: 440, height: 440)
            .onHover { value in
                if !reduce { withAnimation(.easeInOut(duration: 0.65)) { motion.expanded = value } }
            }
    }
}

private struct Petal: View {
    @Environment(\.orbitTheme) private var theme
    let index: Int
    private let angles = [0, 96, 173, 232, 274, 309, 331, 348, 360]
    var body: some View {
        ZStack {
            ForEach(0..<7) { layer in
                band(layer)
            }
        }.rotationEffect(.degrees(Double(angles[index] - 119)))
    }

    private func band(_ layer: Int) -> some View {
        let span = Double(angles[index + 1] - angles[index])
        let radius = CGFloat([74, 102, 126, 146, 162, 176, 188][layer])
        let width = CGFloat([29, 23, 20, 16, 12, 9, 6][layer])
        let reach = [7, 5, 6, 4, 5, 3, 4, 2][index]
        let fraction = 1 - Double(layer * layer) / Double(reach * reach + 4)
        let color = Color(theme.color(index, layer))
        return Circle().trim(from: 0, to: CGFloat(max(0, span * fraction - 1.2) / 360))
            .stroke(color, style: StrokeStyle(lineWidth: width))
            .frame(width: 2 * radius, height: 2 * radius)
            .opacity(layer < reach ? 1 : 0)
            .shadow(color: color.opacity(0.22), radius: 9)
    }
}
