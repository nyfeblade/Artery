import AppKit

// Vector artwork lives here so the stand-alone app can be rebuilt offline.
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,
                                     bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,
                                     colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:image)
        let t = NSAffineTransform()
        t.scale(by:CGFloat(n)/1024)
        t.concat()
        let base = NSBezierPath(roundedRect:.init(x:100,y:100,width:824,height:824),
                                xRadius:184,yRadius:184)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowOffset = .init(width:0,height:-14)
        shadow.shadowBlurRadius = CGFloat(n)*0.027
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.23)
        shadow.set()
        NSColor.white.setFill()
        base.fill()
        NSGraphicsContext.restoreGraphicsState()
        let blue = NSColor(srgbRed:0.765,green:0.826,blue:0.894,alpha:1)
        NSGradient(starting:blue,ending:NSColor(white:0.98,alpha:1))!.draw(in:base,angle:74)
        NSColor.white.withAlphaComponent(0.7).setStroke()
        base.lineWidth = 5
        base.stroke()
        let mark = NSBezierPath()
        for points in [[(0.0,22.0),(9,2),(13.6,2),(4.5,22)],[(7.2,22),(15,5.4),(22.7,22),(18,22),(15,15),(11.9,22)]] {
            for (idx,p) in points.enumerated() {
                let point = CGPoint(x:512+(p.0-11.35)*25,y:530+(12-p.1)*25)
                if idx == 0 { mark.move(to:point) } else { mark.line(to:point) }
            }
            mark.close()
        }
        NSColor(srgbRed:220/255,green:31/255,blue:58/255,alpha:1).setFill()
        mark.fill()
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 1 ? "" : "@2x"
        let url = URL(fileURLWithPath:".build/Artery.iconset/icon_\(size)x\(size)\(suffix).png")
        try image.representation(using:.png, properties:[:])!.write(to:url)
    }
}
