import SwiftUI

struct Chart: NSViewRepresentable {
    let theme: Theme
    let root: Entry
    let highlight: URL?
    let hover: (Entry?) -> Void
    let select: (Entry?) -> Void
    let collect: (Entry) -> Void
    func makeNSView(context: Context) -> Wheel { Wheel() }
    func updateNSView(_ view: Wheel, context: Context) {
        view.configure(self)
    }
}

final class Wheel: NSView {
    private var model: Chart?
    private var parts = [(Sector, NSBezierPath)]()
    private var center: CGPoint { CGPoint(x: bounds.midX, y: bounds.midY) }
    private var radius: CGFloat { min(bounds.width, bounds.height) * 0.48 }
    private var hole: CGFloat { radius * 0.235 }
    private var tracking: NSTrackingArea?

    func configure(_ chart: Chart) {
        let changed = model?.root.url != chart.root.url || model?.root.bytes != chart.root.bytes
        let redraw = model?.theme != chart.theme || changed || model?.highlight != chart.highlight
        model = chart
        if changed { rebuild() }
        if redraw { needsDisplay = true }
    }

    override func layout() {
        super.layout()
        rebuild()
    }

    private func rebuild() {
        guard let root = model?.root else { return }
        let sectors = Sector.layout(root, radius: radius)
        let layers = CGFloat(max(2, (sectors.map(\.depth).max() ?? 0) + 1))
        func edge(_ n: Int) -> CGFloat { hole + (radius - hole) * pow(CGFloat(n) / layers, 0.76) }
        parts = sectors.map { s in
            let inner = edge(s.depth)
            let a = 75 - s.start * 180 / .pi
            let b = 75 - s.end * 180 / .pi
            let path = NSBezierPath()
            path.appendArc(withCenter: center, radius: edge(s.depth + 1) - 1.5, startAngle: a, endAngle: b, clockwise: true)
            path.appendArc(withCenter: center, radius: inner, startAngle: b, endAngle: a, clockwise: false)
            path.close()
            return (s, path)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let group = model?.highlight.flatMap { url in parts.first { $0.0.entry.url == url }?.0.group }
        for (s, path) in parts {
            let active = model?.highlight == s.entry.url
            let color = (model?.theme ?? .copper).color(s.group, s.depth, s.branch)
            let fill = active ? color.highlight(withLevel: 0.4) ?? color : color
            fill.withAlphaComponent(group == nil || group == s.group ? 1 : 0.52).setFill()
            path.fill()
            NSColor.black.withAlphaComponent(0.32).setStroke()
            if active { NSColor.white.setStroke() }
            path.lineWidth = active ? 1.8 : 0.65
            path.stroke()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking = tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.activeInKeyWindow, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }
    private func hit(_ p: CGPoint) -> Entry? {
        parts.first { $0.1.contains(p) }?.0.entry
    }
    override func mouseMoved(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let entry = hit(point)
        if entry?.url != model?.highlight { model?.hover(entry) }
        if entry != nil || hypot(point.x - center.x, point.y - center.y) < hole {
            NSCursor.pointingHand.set()
        } else { NSCursor.arrow.set() }
    }
    override func mouseExited(with event: NSEvent) { NSCursor.arrow.set(); model?.hover(nil) }
    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let item = hit(p) { model?.select(item) }
        else if hypot(p.x - center.x, p.y - center.y) < hole { model?.select(nil) }
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let entry = hit(convert(event.locationInWindow, from: nil)) else { return nil }
        let menu = NSMenu()
        menu.addItem(withTitle: entry.name + " · " + size(entry.bytes), action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for (title, action) in [("在访达中显示", #selector(reveal(_:))), ("加入待清理列表", #selector(addEntry(_:)))] {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            item.representedObject = entry
        }
        return menu
    }
    @objc private func reveal(_ sender: NSMenuItem) {
        if let item = sender.representedObject as? Entry {
            NSWorkspace.shared.activateFileViewerSelecting([item.url])
        }
    }
    @objc private func addEntry(_ sender: NSMenuItem) {
        if let item = sender.representedObject as? Entry { model?.collect(item) }
    }
}
