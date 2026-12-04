import Foundation

/// Settings live in one JSON file that only this user can read.
struct Settings {
    static var file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/comma")

    static let defaults = [
        "apiKey": "",
        "baseURL": "https://api.groq.com/openai/v1",
        "grammarModel": "openai/gpt-oss-20b",
        "rewriteModel": "openai/gpt-oss-120b",
        "grammarHotkey": "ctrl+g",
        "rewriteHotkey": "ctrl+shift+g",
        "writingPreferences": "",
        "openAtLogin": "yes",
    ]

    var values = defaults
    subscript(key: String) -> String { values[key] ?? "" }

    /// Returns nil when the file exists but isn't valid, so it is never overwritten by mistake.
    static func load() -> Settings? {
        guard FileManager.default.fileExists(atPath: file.path) else { return Settings() }
        guard let data = try? Data(contentsOf: file),
              let saved = try? JSONDecoder().decode([String: String].self, from: data) else { return nil }
        return Settings(values: defaults.merging(saved) { $1 })
    }

    func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(values)
        let files = FileManager.default
        try files.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !files.fileExists(atPath: Self.file.path) {
            files.createFile(atPath: Self.file.path, contents: nil, attributes: [.posixPermissions: 0o600])
        }
        try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: Self.file.path)
        try data.write(to: Self.file)
    }
}
