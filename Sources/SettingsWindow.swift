import AppKit
import ServiceManagement

/// Starting comma when the Mac starts.
enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    /// Turns it on the first time. If the user switched it off in System Settings, that choice stays.
    static func turnOnIfNew() {
        if [.notRegistered, .notFound].contains(SMAppService.mainApp.status) { try? SMAppService.mainApp.register() }
    }

    static func set(_ on: Bool) {
        if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
        if on, SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}

/// Every change is saved straight away, like other Mac settings.
final class SettingsWindow: NSObject, NSWindowDelegate, NSTextViewDelegate {
    struct Actions {
        let save: (_ name: String, _ value: String) -> Void
        let recording: (Bool) -> Void
        let changeKey: () -> Void
        let openFile: () -> Void
    }

    let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: true)
    private let actions: Actions
    private let preferences = PreferencesView()
    private lazy var loginSwitch = BoxSwitch(target: self, action: #selector(toggleLogin))
    private var shortcutButtons: [String: NSButton] = [:]
    private var shortcuts: [String: String] = [:]
    private var recorder: (name: String, monitor: Any)?

    init(actions: Actions) {
        self.actions = actions
        super.init()

        let header = HeaderView()
        header.heightAnchor.constraint(equalToConstant: 216).isActive = true
        let heading = NSTextField(labelWithString: "How I like to write")
        heading.font = .systemFont(ofSize: 15, weight: .semibold)
        heading.textColor = .ink
        let detail = NSTextField(labelWithString: "comma follows this in every fix and rewrite.")
        detail.textColor = .hint

        let scroller = NSScrollView()
        scroller.documentView = preferences
        scroller.hasVerticalScroller = true
        scroller.drawsBackground = false
        let box = NSBox.field(scroller, height: 112, margins: NSSize(width: 4, height: 4))
        preferences.delegate = self

        let rows = [
            row("Fix grammar", shortcutButton("grammarHotkey")),
            row("Rewrite", shortcutButton("rewriteHotkey")),
            row("Open when my Mac starts", loginSwitch),
            row("Groq API key", button("Change", #selector(changeKey))),
            row("AI models and provider", button("Open settings file", #selector(openFile))),
        ]
        let stack = NSStackView(views: [heading, detail, box] + rows)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0
        stack.setCustomSpacing(4, after: heading)
        stack.setCustomSpacing(12, after: detail)
        stack.setCustomSpacing(20, after: box)
        for view in [box] + rows { view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }

        let content = NSView()
        for view in [header, stack] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            content.widthAnchor.constraint(equalToConstant: 518),
            header.topAnchor.constraint(equalTo: content.topAnchor),
            header.widthAnchor.constraint(equalTo: content.widthAnchor),
            stack.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
        ])

        window.title = "comma Settings"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .paper
        window.isReleasedWhenClosed = false
        window.contentView = content
        window.setContentSize(content.fittingSize)
        window.initialFirstResponder = preferences
        window.delegate = self
        window.center()
    }

    func show(_ settings: Settings) {
        preferences.string = settings["writingPreferences"]
        loginSwitch.state = LoginItem.isOn ? .on : .off
        for name in shortcutButtons.keys { shortcuts[name] = settings[name] }
        showShortcuts()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: Rows

    private func row(_ title: String, _ control: NSView) -> NSView {
        let line = NSBox()
        line.boxType = .custom
        line.borderWidth = 0
        line.fillColor = .divider
        let label = NSTextField(labelWithString: title)
        label.textColor = .ink
        control.setAccessibilityLabel(title)
        let row = NSView()
        for view in [line, label, control] {
            view.translatesAutoresizingMaskIntoConstraints = false
            row.addSubview(view)
        }
        NSLayoutConstraint.activate([
            row.heightAnchor.constraint(equalToConstant: 48),
            line.topAnchor.constraint(equalTo: row.topAnchor),
            line.heightAnchor.constraint(equalToConstant: 1),
            line.widthAnchor.constraint(equalTo: row.widthAnchor),
            label.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            control.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            control.centerYAnchor.constraint(equalTo: row.centerYAnchor),
        ])
        return row
    }

    private func button(_ title: String, _ action: Selector) -> NSButton {
        let button = BoxButton(title, target: self, action: action)
        button.widthAnchor.constraint(equalToConstant: 152).isActive = true
        return button
    }

    private func shortcutButton(_ name: String) -> NSButton {
        let button = button("", #selector(record))
        button.identifier = .init(name)
        shortcutButtons[name] = button
        return button
    }

    // MARK: Changes

    func textDidChange(_ notification: Notification) { actions.save("writingPreferences", preferences.string) }

    @objc private func toggleLogin() {
        let on = loginSwitch.state == .on
        actions.save("openAtLogin", on ? "yes" : "no")
        LoginItem.set(on)
        loginSwitch.state = LoginItem.isOn ? .on : .off
    }

    @objc private func changeKey() { actions.changeKey() }
    @objc private func openFile() { actions.openFile() }

    private func showShortcuts() {
        for (name, button) in shortcutButtons { button.title = Shortcut(shortcuts[name] ?? "")?.label ?? "Not set" }
    }

    /// Click a shortcut, then press the new keys. Esc keeps the old one.
    @objc private func record(_ sender: NSButton) {
        let name = sender.identifier?.rawValue ?? ""
        let wasRecording = recorder?.name
        stopRecording()
        if wasRecording == name { return }

        sender.title = "Press keys"
        actions.recording(true)
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if UInt32(event.keyCode) == Hotkeys.escape {
                self.stopRecording()
            } else if let new = Shortcut.text(for: event), !self.shortcuts.contains(where: { $0.key != name && $0.value == new }) {
                self.shortcuts[name] = new
                self.actions.save(name, new)
                self.stopRecording()
            } else {
                NSSound.beep()
            }
            return nil
        }
        if let monitor { recorder = (name, monitor) }
    }

    private func stopRecording() {
        guard let recorder else { return }
        NSEvent.removeMonitor(recorder.monitor)
        self.recorder = nil
        showShortcuts()
        actions.recording(false)
    }

    func windowDidResignKey(_ notification: Notification) { stopRecording() }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
        NSApp.hideAfterClosing(window)
    }
}

/// A plain text box with an example while it's empty.
private final class PreferencesView: NSTextView {
    convenience init() {
        self.init(frame: NSRect(x: 0, y: 0, width: 420, height: 118))
        font = .systemFont(ofSize: 13)
        textColor = .ink
        isRichText = false
        allowsUndo = true
        drawsBackground = false
        isVerticallyResizable = true
        autoresizingMask = .width
        textContainerInset = NSSize(width: 3, height: 5)
        setAccessibilityLabel("How I like to write")
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard string.isEmpty else { return }
        let example = "For example: Keep it casual and short. Use Indian English spellings. Don't use em dashes."
        example.draw(in: bounds.insetBy(dx: 8, dy: 5),
                     withAttributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.hint])
    }

    override func didChangeText() {
        super.didChangeText()
        needsDisplay = true
    }
}
