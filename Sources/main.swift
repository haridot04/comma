import AppKit
import ApplicationServices

@MainActor
final class Comma: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private struct Fix {
        let mode: Mode
        let selection: Selection
        let result: String
    }

    private enum State {
        case idle
        case busy // reading or replacing text: ignore everything until it's done
        case checking(Mode)
        case showing(Fix)
    }

    private var state = State.idle
    private var task: Task<Void, Never>?
    private var hideTimer: Timer?
    private var inputMonitor: Any?
    private var settings = Settings()
    private var shortcuts: [Mode: Shortcut] = [:]
    private var warnings: [String] = []
    private lazy var popup = Popup { [weak self] in self?.clickPopup() }
    private lazy var settingsWindow = SettingsWindow(actions: .init(
        save: { [weak self] in self?.change($0, to: $1) },
        recording: { [weak self] in self?.recordingShortcut($0) },
        changeKey: { [weak self] in self?.askForKey() },
        openFile: { [weak self] in self?.openSettingsFile() }
    ))
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.image = Self.icon
        statusItem.menu = NSMenu()
        statusItem.menu?.delegate = self
        addEditMenu()
        loadSettings()
        if !warnings.isEmpty {
            popup.followPointer()
            showMessage(warnings[0], seconds: 5)
        }
        if settings["openAtLogin"] == "yes" { LoginItem.turnOnIfNew() }
        if settings["apiKey"].isEmpty { askForKey() } else if !AXIsProcessTrusted() { askForAccess() }
    }

    /// Opening the app again while it's running shows its settings.
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { showSettings() }
        return true
    }

    // MARK: Checking and applying

    private func press(_ mode: Mode) {
        switch state {
        case .busy: return
        case .checking(let current) where current == mode: return
        case .showing(let fix) where fix.mode == mode: apply(fix)
        default: check(mode)
        }
    }

    /// Clicking a fix applies it. Clicking any other message closes it.
    private func clickPopup() {
        if case .showing(let fix) = state { apply(fix) } else { dismiss() }
    }

    private func check(_ mode: Mode) {
        dismiss()
        guard !NSApp.isActive else { return } // the user is in a comma window
        loadSettings()
        guard !settings["apiKey"].isEmpty else { return askForKey() }
        guard AXIsProcessTrusted() else { return askForAccess() }

        popup.followPointer()
        state = .busy
        task = Task {
            do {
                let selection = try await Selection.read()
                let text = selection.text.trimmingCharacters(in: .whitespacesAndNewlines)
                if text.isEmpty { throw Problem.message("Select some text first") }
                if text.count > Engine.maxLength { throw Problem.message("Select a shorter piece") }

                state = .checking(mode)
                show(PopupText.checking, seconds: 30)
                let result = try await Engine.run(mode, text: text, settings: settings)
                if Task.isCancelled { return }

                let parts = Diff.compare(text, result)
                if parts.allSatisfy({ $0.kind == .same }) {
                    state = .idle
                    return show(PopupText.plain("Looks good", color: .added, weight: .semibold), seconds: 1.5)
                }
                // Keep the spaces and line breaks around the selection.
                let full = selection.text.replacingOccurrences(of: text, with: result)
                state = .showing(Fix(mode: mode, selection: selection, result: full))
                show(PopupText.diff(parts), hint: "\(label(mode)) to apply · Esc to dismiss", seconds: 30)
            } catch {
                if !Task.isCancelled { report(error) }
            }
        }
    }

    private func apply(_ fix: Fix) {
        dismiss()
        state = .busy
        task = Task {
            do {
                try await fix.selection.replace(with: fix.result, hotkey: label(fix.mode))
                state = .idle
            } catch {
                report(error)
            }
        }
    }

    private func report(_ error: Error) {
        state = .idle
        switch error as? Problem {
        case .badKey:
            popup.hide()
            askForKey()
        case .message(let text): showMessage(text)
        case nil: showMessage("Couldn't fix this one")
        }
    }

    // MARK: Popup

    private func showMessage(_ text: String, seconds: Double = 2.5) {
        show(PopupText.message(text), seconds: seconds)
    }

    private func show(_ text: NSAttributedString, hint: String? = nil, seconds: Double) {
        popup.show(text, hint: hint)
        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
        guard inputMonitor == nil else { return }
        // Any other key or click dismisses. Esc is caught here so the app in front doesn't also react to it.
        _ = Hotkeys.set(3, keyCode: Hotkeys.escape, modifiers: 0) { [weak self] in self?.dismiss() }
        inputMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] event in
            guard let self, event.cgEvent?.getIntegerValueField(.eventSourceUserData) != Clipboard.eventTag,
                  !self.shortcuts.values.contains(where: { $0.matches(event) }) else { return }
            self.dismiss()
        }
    }

    private func dismiss() {
        if case .busy = state { return }
        state = .idle
        task?.cancel()
        hideTimer?.invalidate()
        if let inputMonitor { NSEvent.removeMonitor(inputMonitor) }
        inputMonitor = nil
        Hotkeys.remove(3)
        popup.hide()
    }

    // MARK: Settings

    private func loadSettings() {
        warnings = []
        if let loaded = Settings.load() { settings = loaded } else { warnings.append("The settings file has a mistake") }
        for (id, mode, name) in [(UInt32(1), Mode.grammar, "grammarHotkey"), (2, .rewrite, "rewriteHotkey")] {
            guard let shortcut = Shortcut(settings[name]) else {
                warnings.append("\(name) isn't a valid shortcut")
                continue
            }
            shortcuts[mode] = shortcut
            if !Hotkeys.set(id, keyCode: shortcut.keyCode, modifiers: shortcut.carbonModifiers, action: { [weak self] in
                self?.press(mode)
            }) {
                warnings.append("\(shortcut.label) is used by another app")
            }
        }
    }

    /// Saves one setting. Reads the file first, so edits made there are kept.
    @discardableResult
    private func change(_ name: String, to value: String) -> Bool {
        popup.followPointer()
        guard var saved = Settings.load() else {
            showMessage("The settings file has a mistake")
            return false
        }
        saved.values[name] = value
        do { try saved.save() } catch {
            showMessage("Couldn't save your settings")
            return false
        }
        settings = saved
        return true
    }

    /// The current shortcuts are switched off while a new one is being pressed.
    private func recordingShortcut(_ recording: Bool) {
        if recording { return [1, 2].forEach { Hotkeys.remove($0) } }
        loadSettings()
        if let warning = warnings.first {
            popup.followPointer()
            showMessage(warning)
        }
    }

    private func label(_ mode: Mode) -> String { shortcuts[mode]?.label ?? "the shortcut" }

    private func askForKey() {
        Dialog.show(title: "Paste your Groq API key", message: "Create a free one at console.groq.com.", field: true,
                    cancel: "Cancel", confirm: "Save") { [weak self] key in
            guard let self, self.change("apiKey", to: key) else { return }
            if !AXIsProcessTrusted() { self.askForAccess() }
        }
    }

    private func askForAccess() {
        Dialog.show(title: "comma needs Accessibility access", message: "So it can read your selection and replace it.",
                    cancel: "Not now", confirm: "Open System Settings") { _ in
            // Asking macOS is what adds comma to the list in System Settings.
            AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        dismiss()
        loadSettings() // picks up edits to the settings file
        menu.removeAllItems()
        for warning in warnings { menu.addItem(withTitle: warning, action: nil, keyEquivalent: "") }
        if !warnings.isEmpty { menu.addItem(.separator()) }
        for (title, mode, action) in [("Fix Grammar", Mode.grammar, #selector(fixGrammar)), ("Rewrite", .rewrite, #selector(rewrite))] {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: shortcuts[mode]?.key ?? "")
            item.keyEquivalentModifierMask = shortcuts[mode]?.modifiers ?? []
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit comma", action: #selector(NSApplication.terminate), keyEquivalent: "")
        for item in menu.items where item.action != #selector(NSApplication.terminate) { item.target = self }
    }

    @objc private func fixGrammar() { press(.grammar) }
    @objc private func rewrite() { press(.rewrite) }
    @objc private func showSettings() { settingsWindow.show(settings) }

    private func openSettingsFile() {
        if !FileManager.default.fileExists(atPath: Settings.file.path) { try? settings.save() }
        let editor = URL(fileURLWithPath: "/System/Applications/TextEdit.app")
        NSWorkspace.shared.open([Settings.file], withApplicationAt: editor, configuration: NSWorkspace.OpenConfiguration())
    }

    /// Never visible, but without it Cmd+V doesn't work in comma's own windows.
    private func addEditMenu() {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        let main = NSMenu()
        main.addItem(NSMenuItem()) // the first menu is always the app's own
        main.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
        NSApp.mainMenu = main
    }

    private static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            Pixels.draw(Pixels.comma, at: NSPoint(x: 4, y: 2), pixel: 2, color: .black)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "comma"
        return image
    }()
}

let app = NSApplication.shared
let comma = MainActor.assumeIsolated { Comma() }
app.delegate = comma
app.setActivationPolicy(.accessory)
app.run()
