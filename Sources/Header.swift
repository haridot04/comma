import AppKit

/// The top of the settings window: the name over the butterfly called the comma.
final class HeaderView: NSView {
    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.ground.setFill()
        bounds.fill()

        let lines = NSMutableParagraphStyle()
        lines.minimumLineHeight = 7.8
        lines.maximumLineHeight = 7.8
        NSGraphicsContext.saveGraphicsState()
        bounds.clip()
        Self.butterfly.draw(at: NSPoint(x: 222, y: 20), withAttributes: [
            .font: NSFont.mono(10, bold: true), .foregroundColor: NSColor.accent, .paragraphStyle: lines,
        ])
        NSGraphicsContext.restoreGraphicsState()

        let name = NSMutableAttributedString(string: "com", attributes: [.font: NSFont(name: "HelveticaNeue-Italic", size: 84)!])
        name.append(NSAttributedString(string: "ma", attributes: [.font: NSFont.systemFont(ofSize: 84, weight: .black)]))
        name.addAttributes([.foregroundColor: NSColor.ink, .kern: -5], range: NSRange(location: 0, length: name.length))
        name.draw(with: NSRect(x: 20, y: 198, width: 400, height: 0), options: [])

        NSColor.ink.setFill()
        NSRect(x: 0, y: bounds.height - 1, width: bounds.width, height: 1).fill()
    }

    private static let butterfly = """
                                   ;            ;
                                  ;m;          ;o;
         .,;;;;...                .c;          ;m.                ...;;;;,.
      .,;ommacomma;;;,              m          a              ,;;;macommaco;,.
      ;ommacommacommac;;.           ;o        c;           .;;ommacommacommac;
     .mmacomm .ommacommac;;.         m.      .m         .;;commacomma. mmacomm.
     .acomma   ;acommacommac;,       ;o      m;       ,;acommacommac;   commac.
     ,;mmaco;  commacommacomma;,      m.    .c      ,;acommacommacomm  ;mmaco;,
       ;commacommaco;;acommacomm;.    ;o    o;    .;acommacomm;;ommacommacom;
        ,;acommacom;  .mmacommaco;,    m.  .m    ,;commacomma.  ;acommacom;,
         .;mmacomma.   acom;;commac;.  .o  a.  .;commac;;maco   .ommacomm;.
          ,acommacom. comm;   macomma,  m;;o  ,commaco   ;omma .mmacommac,
           ;mmacommacommac.   ;ommacom, ;om; ,ommacom;   .macommacommaco;
           ,acommacommacomm  .mmacomma;.;ma;.;macommac.  acommacommacomm,
           ;ommacommacommacommacommacom;;co;;acommacommacommacommacommac;
          ;mmacommac;  .commacommacommacommacommacommacommac.  ;commacomm;
         ;macommacom    ;macommacommacommacommacommacommaco;    mmacommaco;
         ,commacomma    ;comm. .mmacommacommacommaco. .comm;    acommacomm,
          ,;;;;mmacom. ;ommac   acommacommacommacomm   mmaco; .commac;;;;,
           ....;commacommacomm;commacommacommacommaco;macommacommaco;....
               ;mmacommacommacommacommacommacommacommacommacommacomm;
               ,;;ommacommacommacommac;;maco;;acommacommacommacomm;;,
                 ....,,;;;;;;;;;;;;;;;;acomma;;;;;;;;;;;;;;;;,,....
                 .;;;;;commacommacommacommacommacommacommacom;;;;;.
               .;ommacommacommacommacommacommacommacommacommacommac;.
              ,ommacommacommacommacommacommacommacommacommacommacomma,
              ;macommacomm;;ommacommacommacommacommacomm;;ommacommaco;
             .acommacomma   .acommacomm;comm;commacomma.   acommacomma.
              ,;macommac;    ommacommac;mmac;mmacommaco    ;mmacomma;,
                ;ommacom;   ;macommacom;;co;;acommacomm;   ;acommac;
                 ;acomma; .macommacomma;;mm;;ommacommacom. ;ommaco;
                .;ommacom .commacommaco.;ac;.macommacomma. mmacomm;.
                .mmacommac  macommacom; ;om; ;ommacommac  macommaco.
                ;acommacomm. ;mmacomm;  ;ma;  ;acommac; .acommacomm;
                ;ommacommacommacommac,  ;co;  ,ommacommacommacommac;
               .mmac;.;acommacommaco;   ;mm;   ;acommacommaco;.;comm.
               ;aco;   .;macommacom;            ;mmacommaco;.   ;mac;
               ,;;;     ;comma,.;;;              ;;;.,acomm;     ;;;,
                 ..     .mmac;                        ;mmac.     ..
                        .aco;                          ;com.
                        .;;;,                          ,;;;.
    """
}
