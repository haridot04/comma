import AppKit
import Carbon.HIToolbox

/// A shortcut written like "ctrl+shift+g".
struct Shortcut {
    let key: String
    let modifiers: NSEvent.ModifierFlags
    let keyCode: UInt32

    private static let keyCodes: [String: UInt32] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12,
        "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23,
        "9": 25, "7": 26, "8": 28, "0": 29, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40,
        "n": 45, "m": 46,
    ]

    init?(_ text: String) {
        var parts = text.lowercased().split(separator: "+").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let key = parts.popLast(), let code = Self.keyCodes[key], !parts.isEmpty else { return nil }
        var modifiers: NSEvent.ModifierFlags = []
        for part in parts {
            switch part {
            case "ctrl", "control": modifiers.insert(.control)
            case "shift": modifiers.insert(.shift)
            case "alt", "option": modifiers.insert(.option)
            case "cmd", "command": modifiers.insert(.command)
            default: return nil
            }
        }
        // Shift alone would take over a normal capital letter.
        guard modifiers != .shift else { return nil }
        self.key = key
        self.modifiers = modifiers
        keyCode = code
    }

    /// The shortcut for a key press, or nil when it can't be used as one.
    static func text(for event: NSEvent) -> String? {
        guard let key = keyCodes.first(where: { $0.value == UInt32(event.keyCode) })?.key else { return nil }
        let names: [(NSEvent.ModifierFlags, String)] = [(.control, "ctrl"), (.option, "option"), (.shift, "shift"), (.command, "cmd")]
        let text = (names.filter { event.modifierFlags.contains($0.0) }.map(\.1) + [key]).joined(separator: "+")
        return Shortcut(text) == nil ? nil : text
    }

    /// Like "⌃⇧G", the way Mac menus write it.
    var label: String {
        let signs: [(NSEvent.ModifierFlags, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return signs.filter { modifiers.contains($0.0) }.map(\.1).joined() + key.uppercased()
    }

    var carbonModifiers: UInt32 {
        var flags = 0
        if modifiers.contains(.control) { flags |= controlKey }
        if modifiers.contains(.option) { flags |= optionKey }
        if modifiers.contains(.shift) { flags |= shiftKey }
        if modifiers.contains(.command) { flags |= cmdKey }
        return UInt32(flags)
    }

    func matches(_ event: NSEvent) -> Bool {
        event.type == .keyDown && UInt32(event.keyCode) == keyCode
            && event.modifierFlags.intersection([.control, .option, .shift, .command]) == modifiers
    }
}

/// System-wide hotkeys. A registered key is not passed on to the app in front.
enum Hotkeys {
    static let escape: UInt32 = 53
    private static var actions: [UInt32: () -> Void] = [:]
    private static var registered: [UInt32: (ref: EventHotKeyRef, keyCode: UInt32, modifiers: UInt32)] = [:]
    private static var listening = false

    /// Returns false when another app already owns the key.
    static func set(_ id: UInt32, keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) -> Bool {
        listen()
        // Leave an unchanged key registered: it may be held down right now.
        if let current = registered[id], current.keyCode == keyCode, current.modifiers == modifiers {
            actions[id] = action
            return true
        }
        remove(id)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, modifiers, EventHotKeyID(signature: 0x434F4D41, id: id),
                                         GetApplicationEventTarget(), 0, &ref)
        guard status == noErr, let ref else { return false }
        registered[id] = (ref, keyCode, modifiers)
        actions[id] = action
        return true
    }

    static func remove(_ id: UInt32) {
        if let old = registered.removeValue(forKey: id) { UnregisterEventHotKey(old.ref) }
        actions[id] = nil
    }

    private static func listen() {
        guard !listening else { return }
        listening = true
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            Hotkeys.actions[id.id]?()
            return noErr
        }, 1, &type, nil, nil)
    }
}
