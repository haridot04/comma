import AppKit

extension NSColor {
    convenience init(light: UInt32, dark: UInt32) {
        self.init(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
    }
    static let paper = NSColor(light: 0xEFEBE2, dark: 0x1F1D19)
    static let ground = NSColor(light: 0xDCD7CB, dark: 0x151411)
    static let field = NSColor(light: 0xFFFFFF, dark: 0x151411)
    static let ink = NSColor(light: 0x111111, dark: 0xEFEBE2)
    static let divider = NSColor(light: 0xCFC9BB, dark: 0x3D3A33)
    static let hint = NSColor(light: 0x5C584F, dark: 0xB8B2A4)
    static let removed = NSColor(light: 0x6B675D, dark: 0xA39D8F)
    static let added = NSColor(light: 0x1240F0, dark: 0x8FA8FF)
    static let accent = NSColor(light: 0x1240F0, dark: 0x7F9BFF)
}

extension NSFont {
    static func mono(_ size: CGFloat, bold: Bool = false) -> NSFont {
        NSFont(name: bold ? "Menlo-Bold" : "Menlo-Regular", size: size) ?? .monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
    }
}

/// Small pictures made of square pixels.
enum Pixels {
    static let comma = [".###.", "#####", "#####", ".####", "...##", "..##.", "##..."]

    private static let keys: [Character: [String]] = [
        "⌃": [".......", "...#...", "..###..", ".##.##.", "##...##", ".......", "......."],
        "⇧": ["...#...", "..###..", ".#####.", "#######", "..###..", "..###..", "..###.."],
        "⌥": [".......", "###.###", "..#....", "..##...", "...#...", "...####", "......."],
        "⌘": [".#...#.", "#.#.#.#", ".#####.", "..#.#..", ".#####.", "#.#.#.#", ".#...#."],
    ]

    static func hasKeys(_ text: String) -> Bool { text.contains { keys[$0] != nil } }

    /// Draws in a flipped view, where y grows downwards.
    static func draw(_ rows: [String], at origin: NSPoint, pixel: CGFloat, color: NSColor) {
        color.setFill()
        for (y, row) in rows.enumerated() {
            for (x, mark) in row.enumerated() where mark == "#" {
                NSRect(x: origin.x + CGFloat(x) * pixel, y: origin.y + CGFloat(y) * pixel, width: pixel, height: pixel).fill()
            }
        }
    }

    /// Text with ⌃ ⌥ ⇧ ⌘ drawn as pixel arrows and signs.
    static func text(_ text: String, _ style: [NSAttributedString.Key: Any]) -> NSAttributedString {
        let font = style[.font] as? NSFont ?? .mono(12), color = style[.foregroundColor] as? NSColor ?? .ink
        let result = NSMutableAttributedString()
        for character in text {
            guard let rows = keys[character] else {
                result.append(NSAttributedString(string: String(character), attributes: style))
                continue
            }
            let size = NSSize(width: 14 + (font.pointSize * 0.45).rounded(), height: 14)
            let key = NSTextAttachment()
            key.image = NSImage(size: size, flipped: true) { _ in
                draw(rows, at: .zero, pixel: 2, color: color)
                return true
            }
            key.bounds = NSRect(origin: NSPoint(x: 0, y: (font.capHeight / 2 - 7).rounded()), size: size)
            let part = NSMutableAttributedString(attachment: key)
            part.addAttributes(style, range: NSRange(location: 0, length: part.length))
            result.append(part)
        }
        return result
    }
}
