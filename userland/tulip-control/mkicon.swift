import CoreGraphics; import Foundation; import ImageIO; import UniformTypeIdentifiers
let s = 1024, cs = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(data: nil, width: s, height: s, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let g = CGGradient(colorsSpace: cs, colors: [CGColor(red:0.08,green:0.12,blue:0.24,alpha:1), CGColor(red:0.03,green:0.05,blue:0.10,alpha:1)] as CFArray, locations: [0,1])!
ctx.drawLinearGradient(g, start: CGPoint(x:0,y:1024), end: CGPoint(x:1024,y:0), options: [])
func pill(_ y: CGFloat, _ on: Bool, _ col: CGColor) {
  let r = CGRect(x: 192, y: y, width: 640, height: 240)
  ctx.setFillColor(col); ctx.addPath(CGPath(roundedRect: r, cornerWidth: 120, cornerHeight: 120, transform: nil)); ctx.fillPath()
  let kx: CGFloat = on ? 612 : 212
  ctx.setFillColor(CGColor(red:1,green:1,blue:1,alpha:1)); ctx.fillEllipse(in: CGRect(x: kx, y: y+20, width: 200, height: 200))
}
pill(564, true, CGColor(red:0.18,green:0.82,blue:0.44,alpha:1))
pill(220, false, CGColor(red:0.22,green:0.48,blue:0.96,alpha:1))
let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(d, ctx.makeImage()!, nil); CGImageDestinationFinalize(d)
