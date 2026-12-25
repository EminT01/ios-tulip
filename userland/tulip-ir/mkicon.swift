import AppKit
let img=NSImage(size:NSSize(width:180,height:180)); img.lockFocus()
let c=NSGraphicsContext.current!.cgContext
c.setFillColor(NSColor(red:0.05,green:0.06,blue:0.11,alpha:1).cgColor); c.fill(CGRect(x:0,y:0,width:180,height:180))
c.setStrokeColor(NSColor(red:0.2,green:0.85,blue:1,alpha:1).cgColor); c.setLineWidth(9); c.setLineCap(.round)
for r in [36.0,56.0]{c.addArc(center:CGPoint(x:90,y:76),radius:r,startAngle:0.65,endAngle:2.49,clockwise:false);c.strokePath()}
c.setFillColor(NSColor(red:1,green:0.27,blue:0.23,alpha:1).cgColor); c.fillEllipse(in:CGRect(x:72,y:52,width:36,height:36))
("IR" as NSString).draw(at:CGPoint(x:74,y:16),withAttributes:[.font:NSFont.monospacedSystemFont(ofSize:24,weight:.bold),.foregroundColor:NSColor.white])
img.unlockFocus()
try! NSBitmapImageRep(data:img.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
