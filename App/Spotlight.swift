import SwiftUI

extension View {
    // Keep the material behind the scroll view. Only controls receive pointer events.
    func panelSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return background(
            Group {
                if #available(macOS 26, *) {
                    Color.clear.glassEffect(.regular, in: shape)
                } else {
                    shape.fill(Color.white.opacity(0.055))
                        .overlay(shape.stroke(Color.primary.opacity(0.09)))
                }
            }.allowsHitTesting(false).accessibilityHidden(true)
        )
    }

    @ViewBuilder func orbitIcon() -> some View {
        if #available(macOS 26, *) {
            self.buttonStyle(.glass).buttonBorderShape(.circle)
        } else {
            self.buttonStyle(PlainButtonStyle())
                .background(Circle().fill(Color.primary.opacity(0.09)).allowsHitTesting(false))
        }
    }

    @ViewBuilder func orbitFilter(selected: Bool = false) -> some View {
        if #available(macOS 26, *) {
            self.glassEffect(.regular.tint(selected ? Color.accentColor.opacity(0.36) : nil).interactive(), in: Capsule())
        } else {
            self.background(Capsule().fill(Color.accentColor.opacity(selected ? 0.21 : 0.055)))
        }
    }
}

struct RowHighlight: ViewModifier {
    let active: Bool
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return content
            .background(
                Group {
                    if #available(macOS 26, *) {
                        Color.clear.glassEffect(active
                            ? .regular.tint(color.opacity(0.23)).interactive() : .identity, in: shape)
                    } else {
                        shape.fill(color.opacity(active ? 0.22 : 0))
                    }
                }.allowsHitTesting(false)
            )
            .animation(reduce ? nil : .easeOut(duration: 0.13))
    }
}
