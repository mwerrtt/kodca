// Uygulama ikonunu çizer: swift scripts/make-icon.swift
import AppKit

let size = 1024
let ink = NSColor(srgbRed: 0x1A / 255, green: 0x1F / 255, blue: 0x4B / 255, alpha: 1)
let marker = NSColor(srgbRed: 1, green: 0xE1 / 255, blue: 0x4D / 255, alpha: 1)

// Alfa kanalı yok: App Store saydam ikon kabul etmiyor.
let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

ink.setFill()
NSRect(x: 0, y: 0, width: size, height: size).fill()

let stroke = NSBezierPath()
stroke.move(to: NSPoint(x: 190, y: 268))
stroke.line(to: NSPoint(x: 800, y: 290))
stroke.line(to: NSPoint(x: 846, y: 770))
stroke.line(to: NSPoint(x: 236, y: 742))
stroke.close()
marker.setFill()
stroke.fill()

// Uygulamanın kendi yazı tipi.
let fontFile = URL(fileURLWithPath: "Shared/Fonts/SchibstedGrotesk-ExtraBold.ttf")
CTFontManagerRegisterFontsForURL(fontFile as CFURL, .process, nil)

let letter = NSAttributedString(string: "K", attributes: [
    .font: NSFont(name: "SchibstedGrotesk-ExtraBold", size: 500)!, .foregroundColor: ink,
])
let box = letter.size()
letter.draw(at: NSPoint(x: (1024 - box.width) / 2 + 4, y: (1024 - box.height) / 2 + 2))

let output = "Kodca/Assets.xcassets/AppIcon.appiconset/icon.png"
let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
print(output)
