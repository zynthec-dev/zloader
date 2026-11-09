// Static fallbacks for legacy alternate icons. The primary icon is the layered
// zLoaderIcon.icon document; Icon Composer owns its system appearances.
import AppKit
import CoreGraphics
let root = URL(fileURLWithPath: CommandLine.arguments[1])
func image(_ size: Int, _ variant: Int) -> Data {
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let side = CGFloat(size)
    let accent: [CGFloat] = [64/255, 181/255, 173/255, 1]
    let dark: [CGFloat] = [16/255, 44/255, 42/255, 1]
    let background = variant == 2 ? dark : variant == 1 ? [1, 1, 1, 1] : accent
    context.setFillColor(CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: background)!)
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    context.setStrokeColor(CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: variant == 0 ? dark : accent)!)
    context.setLineWidth(side * 88 / 1024)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.move(to: CGPoint(x: side * 300/1024, y: side * 694/1024))
    context.addLine(to: CGPoint(x: side * 704/1024, y: side * 694/1024))
    context.addLine(to: CGPoint(x: side * 300/1024, y: side * 330/1024))
    context.addLine(to: CGPoint(x: side * 704/1024, y: side * 330/1024))
    context.move(to: CGPoint(x: side * 300/1024, y: side * 694/1024))
    context.addLine(to: CGPoint(x: side * 300/1024, y: side * 330/1024))
    context.strokePath()
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}
for case let url as URL in FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)! where url.pathExtension == "png" {
    let size = NSBitmapImageRep(data: try Data(contentsOf: url))!.pixelsWide
    let variant = url.path.contains("Dark") || url.path.contains("Storm") ? 2 : url.path.contains("Snow") || url.path.contains("Winter") ? 1 : 0
    try image(size, variant).write(to: url)
}
