import AppKit

extension NSApplication {
    /// Gives focus back to the app the user was in, unless another comma window is still open.
    func hideAfterClosing(_ closing: NSWindow) {
        if !windows.contains(where: { $0 !== closing && $0.isVisible && $0.styleMask.contains(.titled) }) { hide(nil) }
    }
}

/// The small setup windows: API key and Accessibility access.
final class Dialog: NSObject, NSWindowDelegate {
    private static var open: Dialog?

    let window: NSWindow
    private let field: NSSecureTextField?
    private let action: (String) -> Void

    static func show(title: String, message: String, field: Bool = false, cancel: String, confirm: String,
                     action: @escaping (String) -> Void) {
        if open == nil {
            open = Dialog(title: title, message: message, field: field, cancel: cancel, confirm: confirm, action: action)
            open?.window.center()
        }
        NSApp.activate(ignoringOtherApps: true)
        open?.window.makeKeyAndOrderFront(nil)
    }

    init(title: String, message: String, field hasField: Bool, cancel: String, confirm: String,
         action: @escaping (String) -> Void) {
        self.action = action
        field = hasField ? NSSecureTextField() : nil
        window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: true)
        super.init()

        let heading = NSTextField(labelWithString: title)
        heading.font = .systemFont(ofSize: 15, weight: .semibold)
        heading.textColor = .ink
        let detail = NSTextField(wrappingLabelWithString: message)
        detail.font = .systemFont(ofSize: 13)
        detail.textColor = .hint
        detail.isSelectable = false
        let words = NSStackView(views: [heading, detail])
        words.orientation = .vertical
        words.alignment = .leading
        words.spacing = 4

        field?.font = .mono(12)
        field?.textColor = .ink
        field?.isBordered = false
        field?.drawsBackground = false
        field?.focusRingType = .none
        field?.setAccessibilityLabel(title)
        let box = field.map { NSBox.field($0, height: 30, margins: NSSize(width: 8, height: 7)) }

        let no = BoxButton(cancel, target: self, action: #selector(close))
        no.keyEquivalent = "\u{1b}"
        let yes = BoxButton(confirm, main: true, target: self, action: #selector(accept))
        yes.keyEquivalent = "\r"
        let gap = NSView()
        gap.setContentHuggingPriority(.init(1), for: .horizontal)
        let buttons = NSStackView(views: [gap, no, yes])

        let rows = [words, box, buttons].compactMap { $0 }
        let stack = NSStackView(views: [CommaView()] + rows)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.widthAnchor.constraint(equalToConstant: 320),
        ] + rows.map { $0.widthAnchor.constraint(equalTo: stack.widthAnchor) })

        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        [.closeButton, .miniaturizeButton, .zoomButton].forEach { window.standardWindowButton($0)?.isHidden = true }
        window.backgroundColor = .paper
        window.contentView = content
        window.setContentSize(content.fittingSize)
        window.initialFirstResponder = field
        window.delegate = self
    }

    @objc private func accept() {
        let value = field?.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if field != nil, value.isEmpty { return NSSound.beep() }
        close()
        action(value)
    }

    @objc private func close() { window.close() }

    func windowWillClose(_ notification: Notification) {
        Self.open = nil
        NSApp.hideAfterClosing(window)
    }
}
