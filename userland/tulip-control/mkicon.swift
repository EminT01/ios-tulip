import AppKit
let s: CGFloat = 180
let img = NSImage(size: NSSize(width: s, height: s))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [NSColor(red:0.05,green:0.08,blue:0.15,alpha:1).cgColor, NSColor(red:0.02,green:0.03,blue:0.06,alpha:1).cgColor] as CFArray, locations: [0,1])!
ctx.drawLinearGradient(g, start: CGPoint(x:0,y:s), end: CGPoint(x:s,y:0), options: [])
ctx.setStrokeColor(NSColor(red:0.2,green:0.85,blue:1,alpha:0.2).cgColor)
ctx.setLineWidth(12); ctx.addArc(center: CGPoint(x:90,y:90), radius: 62, startAngle: -0.6, endAngle: 3.74, clockwise: false); ctx.strokePath()
ctx.setLineCap(.round); ctx.setStrokeColor(NSColor(red:0.19,green:0.82,blue:0.35,alpha:1).cgColor)
ctx.addArc(center: CGPoint(x:90,y:90), radius: 62, startAngle: 0.4, endAngle: 3.74, clockwise: false); ctx.strokePath()
ctx.setStrokeColor(NSColor(red:1,green:0.27,blue:0.23,alpha:1).cgColor)
ctx.addArc(center: CGPoint(x:90,y:90), radius: 62, startAngle: -0.6, endAngle: 0.25, clockwise: false); ctx.strokePath()
ctx.setStrokeColor(NSColor(red:1,green:0.65,blue:0.1,alpha:1).cgColor); ctx.setLineWidth(7)
ctx.move(to: CGPoint(x:90,y:90)); ctx.addLine(to: CGPoint(x:128,y:126)); ctx.strokePath()
ctx.setFillColor(NSColor.white.cgColor); ctx.fillEllipse(in: CGRect(x:81,y:81,width:18,height:18))
("636" as NSString).draw(at: CGPoint(x:68,y:24), withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: 22, weight: .bold), .foregroundColor: NSColor(red:0.4,green:0.85,blue:1,alpha:1)])
img.unlockFocus()
try! NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
