import AppKit

/// What the popup says.
enum PopupText {
    static var checking: NSAttributedString {
        let text = NSMutableAttributedString(attributedString: plain("Checking"))
        text.append(plain(",,,", color: .added, weight: .bold))
        return text
    }

    static func message(_ text: String) -> NSAttributedString { Pixels.text(text, style(.ink, .regular)) }

    static func plain(_ text: String, color: NSColor = .ink, weight: NSFont.Weight = .regular) -> NSAttributedString {
        NSAttributedString(string: text, attributes: style(color, weight))
    }

    static func diff(_ parts: [Diff.Part]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for part in parts {
            if result.length > 0, !result.string.hasSuffix("\n"), !part.text.hasPrefix("\n") {
                result.append(plain(" "))
            }
            switch part.kind {
            case .same: result.append(plain(part.text))
            case .added: result.append(plain(part.text, color: .added, weight: .semibold))
            case .removed:
                var look = style(.removed, .regular)
                look[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
                result.append(NSAttributedString(string: part.text, attributes: look))
            }
        }
        return result
    }

    private static func style(_ color: NSColor, _ weight: NSFont.Weight) -> [NSAttributedString.Key: Any] {
        let lines = NSMutableParagraphStyle()
        lines.minimumLineHeight = 22
        lines.maximumLineHeight = 22
        return [.font: NSFont.systemFont(ofSize: 15, weight: weight), .foregroundColor: color,
                .paragraphStyle: lines, .baselineOffset: 2]
    }
}

/// A square label with the comma on its top left corner, like an opening quote mark.
final class PopupView: NSView {
    override var isFlipped: Bool { true }
    /// How far the comma sticks out of the label.
    private static let overhang = NSSize(width: 10, height: 14)

    init(_ text: NSAttributedString, hint: String?, maxHeight: CGFloat) {
        super.init(frame: .zero)
        let left = Self.overhang.width + 17, top = Self.overhang.height + (hint == nil ? 11 : 15)
        let maxWidth: CGFloat = (text.length > 300 ? 560 : 400) - 34
        let body = NSTextField(labelWithAttributedString: text)
        body.lineBreakMode = .byWordWrapping
        body.maximumNumberOfLines = 0
        var size = body.sizeThatFits(NSSize(width: maxWidth, height: .greatestFiniteMagnitude))
        size = NSSize(width: ceil(min(size.width, maxWidth)), height: ceil(size.height))
        body.frame.size = size

        let shown = min(size.height, maxHeight - 68)
        let bodyFrame = NSRect(x: left, y: top, width: size.width, height: shown)
        if shown < size.height {
            let scroller = NSScrollView(frame: bodyFrame)
            scroller.drawsBackground = false
            scroller.hasVerticalScroller = true
            scroller.scrollerStyle = .overlay
            scroller.documentView = body
            addSubview(scroller)
            scroller.flashScrollers()
        } else {
            body.frame = bodyFrame
            addSubview(body)
        }

        var width = size.width, height = top + shown + 11
        if let hint {
            let line = NSTextField(labelWithAttributedString: Pixels.text(hint, [.font: NSFont.mono(12), .foregroundColor: NSColor.hint]))
            line.sizeToFit()
            line.frame.origin = NSPoint(x: left, y: height - 1 + (16 - line.frame.height) / 2)
            addSubview(line)
            width = max(width, ceil(line.frame.width))
            height += 16 + 12
        }
        frame.size = NSSize(width: left + width + 17, height: height)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let label = NSRect(x: Self.overhang.width, y: Self.overhang.height,
                           width: bounds.width - Self.overhang.width, height: bounds.height - Self.overhang.height)
        NSColor.paper.setFill()
        label.fill()
        NSColor.ink.setFill()
        label.frame()
        Pixels.draw(Pixels.comma, at: .zero, pixel: 4, color: .accent)
    }
}

/// Reports clicks. The first click counts too, though the app in front keeps the focus.
private final class ClickPanel: NSPanel {
    var clicked: () -> Void = {}
    private var pressed = false

    override func sendEvent(_ event: NSEvent) {
        super.sendEvent(event)
        let target = contentView?.hitTest(event.locationInWindow)
        if event.type == .leftMouseDown { pressed = target != nil && !(target is NSScroller) }
        guard event.type == .leftMouseUp, pressed else { return }
        pressed = false
        if target != nil { clicked() }
    }
}

/// A floating panel above the pointer that never takes focus from the app in front.
final class Popup {
    private let panel: ClickPanel
    private var anchor = NSPoint.zero

    init(clicked: @escaping () -> Void) {
        panel = ClickPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.clicked = clicked
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.canHide = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    /// Remembers where the pointer is, so the popup stays put while its content changes.
    func followPointer() { anchor = NSEvent.mouseLocation }

    func show(_ text: NSAttributedString, hint: String? = nil) {
        let screen = NSScreen.screens.first { $0.frame.contains(anchor) } ?? NSScreen.main
        let area = (screen?.visibleFrame ?? .zero).insetBy(dx: 8, dy: 8)
        let view = PopupView(text, hint: hint, maxHeight: area.height * 0.6)
        let size = view.frame.size
        var origin = NSPoint(x: anchor.x - size.width / 2, y: anchor.y + 25)
        if origin.y + size.height > area.maxY { origin.y = anchor.y - 30 - size.height } // no room above
        origin.x = max(area.minX, min(origin.x, area.maxX - size.width))
        origin.y = max(area.minY, min(origin.y, area.maxY - size.height))

        panel.contentView = view
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}
