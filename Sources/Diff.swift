import Foundation

/// Word-level comparison of the original text and the result.
enum Diff {
    enum Kind { case same, removed, added }
    struct Part: Equatable {
        let kind: Kind
        var text: String
    }

    /// Words, with each line break as its own token.
    static func words(_ text: String) -> [String] {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false)
        return Array(lines.flatMap { $0.split(whereSeparator: \.isWhitespace).map(String.init) + ["\n"] }.dropLast())
    }

    static func compare(_ old: String, _ new: String) -> [Part] {
        let a = words(old), b = words(new)
        // common[i][j] = length of the longest common run of words in a[i...] and b[j...]
        var common = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in a.indices.reversed() {
            for j in b.indices.reversed() {
                common[i][j] = a[i] == b[j] ? common[i + 1][j + 1] + 1 : max(common[i + 1][j], common[i][j + 1])
            }
        }

        var parts: [Part] = [], removed: [String] = [], added: [String] = [], same: [String] = []
        func flush(_ kind: Kind, _ words: inout [String]) {
            if !words.isEmpty { parts.append(Part(kind: kind, text: join(words, showBreaks: kind != .same))) }
            words = []
        }
        var i = 0, j = 0
        while i < a.count || j < b.count {
            if i < a.count, j < b.count, a[i] == b[j] {
                flush(.removed, &removed)
                flush(.added, &added)
                same.append(a[i])
                i += 1
                j += 1
            } else {
                flush(.same, &same)
                if j == b.count || (i < a.count && common[i + 1][j] >= common[i][j + 1]) {
                    removed.append(a[i])
                    i += 1
                } else {
                    added.append(b[j])
                    j += 1
                }
            }
        }
        flush(.same, &same)
        flush(.removed, &removed)
        flush(.added, &added)
        return parts
    }

    private static func join(_ words: [String], showBreaks: Bool) -> String {
        words.map { $0 == "\n" && showBreaks ? "↵" : $0 }
            .joined(separator: " ")
            .replacingOccurrences(of: " ?\n ?", with: "\n", options: .regularExpression)
    }
}
