import AppKit

/// A square button with an ink edge, or filled with blue when it's the main one.
final class BoxButton: NSButton {
    private var isMain = false

    convenience init(_ title: String, main: Bool = false, target: AnyObject, action: Selector) {
        self.init(title: title, target: target, action: action)
        isMain = main
        isBordered = false
        heightAnchor.constraint(equalToConstant: 28).isActive = true
    }

    private var label: NSAttributedString {
        // Shortcuts are short, so they are drawn bigger than words.
        let font = NSFont.mono(Pixels.hasKeys(title) ? 15 : 12, bold: isMain)
        return Pixels.text(title, [.font: font, .foregroundColor: isMain ? NSColor.paper : .ink])
    }

    override var intrinsicContentSize: NSSize { NSSize(width: ceil(label.size().width) + 30, height: 28) }

    override func draw(_ dirtyRect: NSRect) {
        (isMain ? NSColor.accent : .ink).setFill()
        if isMain { bounds.fill() } else { bounds.frame() }
        if isHighlighted {
            NSColor.ink.withAlphaComponent(0.15).setFill()
            bounds.fill()
        }
        let text = label, size = text.size()
        text.draw(at: NSPoint(x: ((bounds.width - size.width) / 2).rounded(), y: ((bounds.height - size.height) / 2).rounded()))
    }

    override func drawFocusRingMask() { bounds.fill() }
}

/// A square on/off switch.
final class BoxSwitch: NSButton {
    convenience init(target: AnyObject, action: Selector) {
        self.init(title: "", target: target, action: action)
        setButtonType(.pushOnPushOff)
        isBordered = false
        setAccessibilityRole(.checkBox)
        setAccessibilitySubrole(.switch)
        widthAnchor.constraint(equalToConstant: 40).isActive = true
        heightAnchor.constraint(equalToConstant: 22).isActive = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let on = state == .on
        (on ? NSColor.accent : .ink).setFill()
        if on { bounds.fill() } else { bounds.frame() }
        (on ? NSColor.paper : .ink).setFill()
        NSRect(x: on ? 22 : 4, y: 4, width: 14, height: 14).fill()
    }

    override func drawFocusRingMask() { bounds.fill() }
}

/// The blue pixel comma.
final class CommaView: NSView {
    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: 20, height: 28) }
    override func draw(_ dirtyRect: NSRect) { Pixels.draw(Pixels.comma, at: .zero, pixel: 4, color: .accent) }
}

extension NSBox {
    /// A square box around a text field.
    static func field(_ content: NSView, height: CGFloat, margins: NSSize) -> NSBox {
        let box = NSBox()
        box.boxType = .custom
        box.borderColor = .ink
        box.fillColor = .field
        box.contentViewMargins = margins
        box.contentView = content
        box.heightAnchor.constraint(equalToConstant: height).isActive = true
        return box
    }
}
