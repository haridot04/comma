// Draws comma.icns. To run it from the project folder:
//   swiftc Icon/main.swift Sources/Style.swift -o $TMPDIR/icon && $TMPDIR/icon && iconutil -c icns $TMPDIR/comma.iconset -o comma.icns
import AppKit

let folder = FileManager.default.temporaryDirectory.appendingPathComponent("comma.iconset")
let art = """
        ,ommacomm,
      ;ommacommacom;
    .ommacommacommaco.
   .mmacommacommacomma.
   macommacommacommacom
  ,commacommacommacomma,
  ommacommacommacommacom
 .macommacommacommacomma.
 .commacommacommacommaco.
 .mmacommacommacommacomm.
  acommacommacommacommac.
  ,mmacommacommacommacom.
   acommacommacommacomma.
   .mmacommacommacommaco
    .commacommacommacom,
      ,acommacommacomma.
        .;acommacommac;
              commacom.
             .mmacomm,
             ,acomma;
             commac;
            ,mmaco;
           ,macom,
          ;acomm,
        ,acomma.
     .,acomma,
    .acomma,
     ,mma,
"""

func draw(_ size: CGFloat) {
    let edge = (size * 0.0977).rounded(), tile = size - edge * 2
    NSColor(srgbRed: 0x12 / 255, green: 0x40 / 255, blue: 0xF0 / 255, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: edge, y: edge, width: tile, height: tile), xRadius: tile * 0.225, yRadius: tile * 0.225).fill()
    let light = NSColor(srgbRed: 0xEF / 255, green: 0xEB / 255, blue: 0xE2 / 255, alpha: 1)

    if size < 256 { // letters would be too small to see
        let pixel = max(1, (tile * 5 / 64).rounded())
        let origin = NSPoint(x: ((size - pixel * 5) / 2).rounded(), y: ((size - pixel * 7) / 2).rounded())
        return Pixels.draw(Pixels.comma, at: origin, pixel: pixel, color: light)
    }
    let scale = tile / 320
    let lines = NSMutableParagraphStyle()
    lines.minimumLineHeight = 7.8 * scale
    lines.maximumLineHeight = 7.8 * scale
    let text = NSAttributedString(string: art, attributes: [
        .font: NSFont.mono(10 * scale, bold: true), .foregroundColor: light, .paragraphStyle: lines,
    ])
    let box = text.size()
    text.draw(at: NSPoint(x: (size - box.width) / 2, y: (size - box.height) / 2))
}

try? FileManager.default.removeItem(at: folder)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let size = points * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                                     hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: image)!
        let flip = NSAffineTransform()
        flip.translateX(by: 0, yBy: CGFloat(size))
        flip.scaleX(by: 1, yBy: -1)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context.cgContext, flipped: true)
        flip.concat()
        draw(CGFloat(size))
        NSGraphicsContext.current?.flushGraphics()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
