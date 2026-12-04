import AppKit

var failures = 0
func expect<T: Equatable>(_ name: String, _ actual: T, _ wanted: T) {
    if actual == wanted { return print("ok    \(name)") }
    failures += 1
    print("FAIL  \(name)\n      got    \(actual)\n      wanted \(wanted)")
}
func diff(_ old: String, _ new: String) -> String {
    Diff.compare(old, new).map { ["same": "", "removed": "-", "added": "+"]["\($0.kind)"]! + $0.text }.joined(separator: "|")
}

// Diff
expect("groups changed words", diff("We has went through and they looks fine.", "We have gone through and they look fine."),
       "We|-has went|+have gone|through and they|-looks|+look|fine.")
expect("no change", diff("All good 👍", "All good 👍"), "All good 👍")
expect("keeps line breaks", diff("Hi\n\nteh end", "Hi\n\nthe end"), "Hi\n\n|-teh|+the|end")
expect("shows a removed line break", diff("a\nb", "a b"), "a|-↵|b")
expect("starts with a line break", diff("\na", "\nb"), "\n|-a|+b")
expect("added at the end", diff("a", "a b"), "a|+b")
let spaced = PopupText.diff(Diff.compare("Hi\n\nteh end", "Hi\n\nthe end")).string
expect("popup spacing", spaced, "Hi\n\nteh the end")

// Model output
expect("strips tags", Engine.clean("<text>Hi there</text>", original: "hi there", mode: .grammar), "Hi there")
expect("strips thinking", Engine.clean("<think>hm</think>\nHi", original: "hi", mode: .grammar), "Hi")
expect("plain quotes", Engine.clean("It\u{2019}s well\u{2011}known", original: "its well-known", mode: .grammar), "It's well-known")
expect("keeps the writer's own curly quotes", Engine.clean("It\u{2019}s", original: "it\u{2019}s", mode: .grammar), "It\u{2019}s")
expect("empty output", Engine.clean("  ", original: "hi", mode: .grammar), nil)

// Writing preferences
expect("no preferences, no extra prompt", Engine.prompt(.grammar, preferences: " \n").contains("<preferences>"), false)
expect("preferences are sent", Engine.prompt(.rewrite, preferences: "Keep it short").hasSuffix("<preferences>Keep it short</preferences>"), true)

// Shortcuts
func press(_ code: UInt16, _ flags: NSEvent.ModifierFlags) -> String? {
    Shortcut.text(for: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
                                        context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code)!)
}
expect("recorded shortcut", press(5, [.control, .shift]), "ctrl+shift+g")
expect("recorded letter alone", press(5, []), nil)
expect("ctrl+shift+g", Shortcut("ctrl+shift+g")?.label, "⌃⇧G")
expect("no modifier", Shortcut("g")?.label, nil)
expect("shift only", Shortcut("shift+g")?.label, nil)

// Settings
Settings.file = FileManager.default.temporaryDirectory.appendingPathComponent("comma-\(UUID().uuidString)/comma")
var settings = Settings()
settings.values["apiKey"] = "test"
try settings.save()
expect("settings round trip", Settings.load()?["apiKey"], "test")
let mode = try FileManager.default.attributesOfItem(atPath: Settings.file.path)[.posixPermissions] as? Int
expect("only this user can read settings", mode, 0o600)
try Data("{oops".utf8).write(to: Settings.file)
expect("broken settings file", Settings.load() == nil, true)
try FileManager.default.removeItem(at: Settings.file.deletingLastPathComponent())

// Engine, against the fake server
@MainActor func ask(_ model: String, port: String = CommandLine.arguments[1]) async -> String {
    settings.values["baseURL"] = "http://127.0.0.1:\(port)"
    settings.values["grammarModel"] = model
    do { return try await Engine.run(.grammar, text: "We has went", settings: settings) } catch { return "\(error)" }
}
expect("fixes text", await ask("fix"), "We have gone")
expect("low reasoning effort for gpt-oss", await ask("openai/gpt-oss-20b"), "low")
expect("answer instead of a fix", await ask("long"), "message(\"Couldn\\'t fix this one\")")
expect("cut-off answer", await ask("cut"), "message(\"Couldn\\'t fix this one\")")
expect("bad key", await ask("401"), "badKey")
expect("rate limit", await ask("429"), "message(\"Limit reached, try in a minute\")")
expect("server down", await ask("500"), "message(\"Can\\'t reach 127.0.0.1\")")
expect("no connection", await ask("fix", port: "1"), "message(\"Can\\'t reach 127.0.0.1\")")

// Pictures of the popup, when a folder is given
if CommandLine.arguments.count > 2 {
    let long = Array(repeating: "This sentence are repeated to make a long selection.", count: 38).joined(separator: " ")
    let samples: [(String, NSAttributedString, String?)] = [
        ("fix", PopupText.diff(Diff.compare("We has went through the numbers and they looks fine.",
                                            "We have gone through the numbers and they look fine.")), "⌃G to apply · Esc to dismiss"),
        ("short", PopupText.diff(Diff.compare("teh", "the")), "⌃G to apply · Esc to dismiss"),
        ("message", PopupText.message("Text changed, press ⌃G again"), nil),
        ("checking", PopupText.checking, nil),
        ("good", PopupText.plain("Looks good", color: .added, weight: .semibold), nil),
        ("long", PopupText.diff(Diff.compare(long, long.replacingOccurrences(of: "are", with: "is"))), "⌃G to apply · Esc to dismiss"),
    ]
    for (look, name) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
        for (title, text, hint) in samples {
            let view = PopupView(text, hint: hint, maxHeight: 500)
            view.appearance = NSAppearance(named: look)
            let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.appearance = view.appearance
            window.contentView = view
            let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: image)
            try image.representation(using: .png, properties: [:])!
                .write(to: URL(fileURLWithPath: CommandLine.arguments[2]).appendingPathComponent("\(name)-\(title).png"))
            print("\(name) \(title): \(view.frame.size)")
        }
    }
}
print(failures == 0 ? "All passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
