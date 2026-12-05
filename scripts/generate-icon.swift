#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates macOS AppIcon.png (1024x1024) and AppIcon.icns using Apple HIG icon grid geometry.

let rootDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : FileManager.default.currentDirectoryPath)
let resourcesDir = rootDir.appendingPathComponent("Resources", isDirectory: true)
let pngOutputURL = resourcesDir.appendingPathComponent("AppIcon.png")
let icnsOutputURL = resourcesDir.appendingPathComponent("AppIcon.icns")

func makeContinuousRoundedRectPath(in rect: CGRect, cornerRadius r: CGFloat) -> CGPath {
    // Apple-style continuous squircle approximation using cubic Bezier curves
    let path = CGMutablePath()
    let minX = rect.minX
    let maxX = rect.maxX
    let minY = rect.minY
    let maxY = rect.maxY

    // Apple macOS icon squircle: ~22.5% corner radius with smooth continuous curvature
    let d = min(r * 1.14, min(rect.width, rect.height) * 0.5)
    let c = r * 0.42

    path.move(to: CGPoint(x: minX + d, y: minY))
    path.addLine(to: CGPoint(x: maxX - d, y: minY))
    path.addCurve(
        to: CGPoint(x: maxX, y: minY + d),
        control1: CGPoint(x: maxX - c, y: minY),
        control2: CGPoint(x: maxX, y: minY + c)
    )
    path.addLine(to: CGPoint(x: maxX, y: maxY - d))
    path.addCurve(
        to: CGPoint(x: maxX - d, y: maxY),
        control1: CGPoint(x: maxX, y: maxY - c),
        control2: CGPoint(x: maxX - c, y: maxY)
    )
    path.addLine(to: CGPoint(x: minX + d, y: maxY))
    path.addCurve(
        to: CGPoint(x: minX, y: maxY - d),
        control1: CGPoint(x: minX + c, y: maxY),
        control2: CGPoint(x: minX, y: maxY - c)
    )
    path.addLine(to: CGPoint(x: minX, y: minY + d))
    path.addCurve(
        to: CGPoint(x: minX + d, y: minY),
        control1: CGPoint(x: minX, y: minY + c),
        control2: CGPoint(x: minX + c, y: minY)
    )
    path.closeSubpath()
    return path
}

func drawLinearGradient(
    in ctx: CGContext,
    colors: [CGColor],
    locations: [CGFloat],
    start: CGPoint,
    end: CGPoint
) {
    let space = CGColorSpaceCreateDeviceRGB()
    guard let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations) else { return }
    ctx.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func drawRadialGradient(
    in ctx: CGContext,
    colors: [CGColor],
    locations: [CGFloat],
    center: CGPoint,
    radius: CGFloat
) {
    let space = CGColorSpaceCreateDeviceRGB()
    guard let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations) else { return }
    ctx.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: 0,
        endCenter: center,
        endRadius: radius,
        options: [.drawsAfterEndLocation]
    )
}

func renderIcon(pixelSize: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixelSize, height: pixelSize)

    guard let graphicsContext = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("Unable to create graphics context")
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = graphicsContext
    let ctx = graphicsContext.cgContext

    // Normalize coordinate system to 1024x1024 logical canvas (origin bottom-left)
    let scale = CGFloat(pixelSize) / 1024.0
    ctx.scaleBy(x: scale, y: scale)
    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // macOS HIG icon body: 824x824 centered in 1024x1024 canvas
    let bodyRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let cornerRadius: CGFloat = 185
    let bodyPath = makeContinuousRoundedRectPath(in: bodyRect, cornerRadius: cornerRadius)

    // 1. Outer drop shadow (macOS standard soft elevation)
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -18),
        blur: 32,
        color: CGColor(red: 0.0, green: 0.03, blue: 0.12, alpha: 0.36)
    )
    ctx.addPath(bodyPath)
    ctx.setFillColor(CGColor(red: 0.07, green: 0.13, blue: 0.32, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle body
    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()

    // 2. Rich deep blue / indigo macOS background gradient
    drawLinearGradient(
        in: ctx,
        colors: [
            CGColor(red: 0.15, green: 0.38, blue: 0.85, alpha: 1.0), // Top bright cobalt
            CGColor(red: 0.09, green: 0.21, blue: 0.56, alpha: 1.0), // Mid sapphire
            CGColor(red: 0.05, green: 0.10, blue: 0.28, alpha: 1.0)  // Bottom deep navy
        ],
        locations: [0.0, 0.52, 1.0],
        start: CGPoint(x: 512, y: bodyRect.maxY),
        end: CGPoint(x: 512, y: bodyRect.minY)
    )

    // Ambient top-left cyan glow
    drawRadialGradient(
        in: ctx,
        colors: [
            CGColor(red: 0.30, green: 0.72, blue: 1.0, alpha: 0.34),
            CGColor(red: 0.30, green: 0.72, blue: 1.0, alpha: 0.0)
        ],
        locations: [0.0, 1.0],
        center: CGPoint(x: 280, y: 780),
        radius: 440
    )

    // Subtle bottom-right magenta/violet warmth
    drawRadialGradient(
        in: ctx,
        colors: [
            CGColor(red: 0.45, green: 0.28, blue: 0.92, alpha: 0.22),
            CGColor(red: 0.45, green: 0.28, blue: 0.92, alpha: 0.0)
        ],
        locations: [0.0, 1.0],
        center: CGPoint(x: 780, y: 220),
        radius: 420
    )

    // 3. Snapped macOS window tiles (Left half + Right top/bottom quarters)
    let tilePadding: CGFloat = 188
    let tileGap: CGFloat = 24
    let innerArea = CGRect(
        x: tilePadding,
        y: tilePadding,
        width: 1024 - tilePadding * 2,
        height: 1024 - tilePadding * 2
    )
    let leftWidth = (innerArea.width - tileGap) * 0.50
    let rightWidth = innerArea.width - tileGap - leftWidth
    let halfHeight = (innerArea.height - tileGap) * 0.50

    let leftWindow = CGRect(
        x: innerArea.minX,
        y: innerArea.minY,
        width: leftWidth,
        height: innerArea.height
    )
    let topRightWindow = CGRect(
        x: innerArea.minX + leftWidth + tileGap,
        y: innerArea.minY + halfHeight + tileGap,
        width: rightWidth,
        height: halfHeight
    )
    let bottomRightWindow = CGRect(
        x: innerArea.minX + leftWidth + tileGap,
        y: innerArea.minY,
        width: rightWidth,
        height: halfHeight
    )

    func drawGlassWindow(_ rect: CGRect, highlight: Bool, showTrafficLights: Bool) {
        let path = CGPath(roundedRect: rect, cornerWidth: 44, cornerHeight: 44, transform: nil)

        // Subtle drop shadow under window tile
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -10),
            blur: 20,
            color: CGColor(red: 0.01, green: 0.04, blue: 0.14, alpha: 0.38)
        )
        ctx.addPath(path)
        ctx.setFillColor(
            highlight
                ? CGColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 0.24)
                : CGColor(red: 0.78, green: 0.89, blue: 1.0, alpha: 0.15)
        )
        ctx.fillPath()
        ctx.restoreGState()

        // Inner gradient sheen
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            in: ctx,
            colors: highlight
                ? [
                    CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.34),
                    CGColor(red: 0.68, green: 0.86, blue: 1.0, alpha: 0.14)
                ]
                : [
                    CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.22),
                    CGColor(red: 0.62, green: 0.80, blue: 1.0, alpha: 0.08)
                ],
            locations: [0.0, 1.0],
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.maxX, y: rect.minY)
        )

        // Subtle title bar strip
        let titleBarRect = CGRect(x: rect.minX, y: rect.maxY - 58, width: rect.width, height: 58)
        ctx.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.12))
        ctx.fill(titleBarRect)

        // Traffic light dots
        if showTrafficLights {
            let dotColors: [CGColor] = [
                CGColor(red: 1.0, green: 0.38, blue: 0.34, alpha: 0.95),
                CGColor(red: 1.0, green: 0.76, blue: 0.22, alpha: 0.95),
                CGColor(red: 0.22, green: 0.82, blue: 0.38, alpha: 0.95)
            ]
            let dotSize: CGFloat = 17
            let dotY = rect.maxY - 29 - dotSize / 2
            for (idx, dotColor) in dotColors.enumerated() {
                let dotX = rect.minX + 28 + CGFloat(idx) * 28
                ctx.setFillColor(dotColor)
                ctx.fillEllipse(in: CGRect(x: dotX, y: dotY, width: dotSize, height: dotSize))
            }
        }
        ctx.restoreGState()

        // Crisp frosted glass border
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(
            highlight
                ? CGColor(red: 0.84, green: 0.95, blue: 1.0, alpha: 0.58)
                : CGColor(red: 0.78, green: 0.90, blue: 1.0, alpha: 0.34)
        )
        ctx.setLineWidth(4.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    drawGlassWindow(leftWindow, highlight: true, showTrafficLights: true)
    drawGlassWindow(topRightWindow, highlight: false, showTrafficLights: true)
    drawGlassWindow(bottomRightWindow, highlight: false, showTrafficLights: false)

    // 4. Prominent Horseshoe Magnet centered over the snap seam
    ctx.saveGState()
    // Slightly tilt the magnet for dynamic energy
    ctx.translateBy(x: 512, y: 500)
    ctx.rotate(by: -0.26) // ~ -15 degrees

    // Soft glow behind magnet
    drawRadialGradient(
        in: ctx,
        colors: [
            CGColor(red: 1.0, green: 0.30, blue: 0.36, alpha: 0.38),
            CGColor(red: 1.0, green: 0.30, blue: 0.36, alpha: 0.0)
        ],
        locations: [0.0, 1.0],
        center: CGPoint(x: 0, y: 0),
        radius: 260
    )

    // Horseshoe geometry: U-shape opening upward (poles at top, curved arch at bottom)
    let outerRadius: CGFloat = 176
    let innerRadius: CGFloat = 86
    let armHeight: CGFloat = 148
    let poleHeight: CGFloat = 78
    let armWidth = outerRadius - innerRadius // 90

    func makeHorseshoePath() -> CGPath {
        let p = CGMutablePath()
        let tipR: CGFloat = 14
        // Start at top-left outer corner (rounded tip)
        p.move(to: CGPoint(x: -outerRadius + tipR, y: armHeight))
        p.addArc(
            tangent1End: CGPoint(x: -outerRadius, y: armHeight),
            tangent2End: CGPoint(x: -outerRadius, y: 0),
            radius: tipR
        )
        // Down outer left arm to arch start
        p.addLine(to: CGPoint(x: -outerRadius, y: 0))
        // Bottom outer semicircle (pi to 0, counter-clockwise)
        p.addArc(center: .zero, radius: outerRadius, startAngle: .pi, endAngle: 0, clockwise: false)
        // Up outer right arm to rounded top-right outer corner
        p.addArc(
            tangent1End: CGPoint(x: outerRadius, y: armHeight),
            tangent2End: CGPoint(x: innerRadius, y: armHeight),
            radius: tipR
        )
        // Across top of right arm to rounded top-right inner corner
        p.addArc(
            tangent1End: CGPoint(x: innerRadius, y: armHeight),
            tangent2End: CGPoint(x: innerRadius, y: 0),
            radius: tipR
        )
        // Down inner right arm
        p.addLine(to: CGPoint(x: innerRadius, y: 0))
        // Bottom inner semicircle (0 to pi, clockwise)
        p.addArc(center: .zero, radius: innerRadius, startAngle: 0, endAngle: .pi, clockwise: true)
        // Up inner left arm to rounded top-left inner corner
        p.addArc(
            tangent1End: CGPoint(x: -innerRadius, y: armHeight),
            tangent2End: CGPoint(x: -outerRadius, y: armHeight),
            radius: tipR
        )
        p.closeSubpath()
        return p
    }

    let magnetPath = makeHorseshoePath()

    // Magnet drop shadow
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -20),
        blur: 32,
        color: CGColor(red: 0.02, green: 0.04, blue: 0.14, alpha: 0.58)
    )
    ctx.addPath(magnetPath)
    ctx.setFillColor(CGColor(red: 0.90, green: 0.16, blue: 0.24, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to horseshoe body and shade with rich 3D red gradient + metallic silver tips
    ctx.saveGState()
    ctx.addPath(magnetPath)
    ctx.clip()

    // Red body gradient
    drawLinearGradient(
        in: ctx,
        colors: [
            CGColor(red: 1.0, green: 0.34, blue: 0.34, alpha: 1.0), // Top vibrant coral-red
            CGColor(red: 0.92, green: 0.14, blue: 0.22, alpha: 1.0), // Mid crimson
            CGColor(red: 0.68, green: 0.06, blue: 0.16, alpha: 1.0)  // Bottom deep ruby
        ],
        locations: [0.0, 0.55, 1.0],
        start: CGPoint(x: -outerRadius, y: armHeight),
        end: CGPoint(x: outerRadius, y: -outerRadius)
    )

    // Specular highlight along outer curve
    ctx.saveGState()
    ctx.addArc(center: CGPoint(x: -14, y: 12), radius: outerRadius - 22, startAngle: .pi * 1.1, endAngle: .pi * 1.85, clockwise: false)
    ctx.setStrokeColor(CGColor(red: 1.0, green: 0.72, blue: 0.72, alpha: 0.32))
    ctx.setLineWidth(18)
    ctx.setLineCap(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Metallic silver poles at the top of both arms
    let leftPoleRect = CGRect(x: -outerRadius - 4, y: armHeight - poleHeight, width: armWidth + 8, height: poleHeight + 6)
    let rightPoleRect = CGRect(x: innerRadius - 4, y: armHeight - poleHeight, width: armWidth + 8, height: poleHeight + 6)

    for poleRect in [leftPoleRect, rightPoleRect] {
        ctx.saveGState()
        ctx.clip(to: poleRect)
        drawLinearGradient(
            in: ctx,
            colors: [
                CGColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0),
                CGColor(red: 0.82, green: 0.86, blue: 0.92, alpha: 1.0),
                CGColor(red: 0.64, green: 0.70, blue: 0.78, alpha: 1.0)
            ],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: poleRect.minX, y: poleRect.maxY),
            end: CGPoint(x: poleRect.maxX, y: poleRect.minY)
        )
        // Crisp dark seam separating silver pole from red magnet body
        ctx.setFillColor(CGColor(red: 0.25, green: 0.08, blue: 0.14, alpha: 0.35))
        ctx.fill(CGRect(x: poleRect.minX, y: poleRect.minY, width: poleRect.width, height: 6))
        ctx.restoreGState()
    }

    ctx.restoreGState() // end magnet clip

    // Subtle crisp white specular edge around horseshoe
    ctx.saveGState()
    ctx.addPath(magnetPath)
    ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.35))
    ctx.setLineWidth(4.5)
    ctx.strokePath()
    ctx.restoreGState()

    // Subtle magnetic energy arcs above the poles
    ctx.saveGState()
    ctx.setLineCap(.round)
    let arcConfigs: [(radius: CGFloat, width: CGFloat, alpha: CGFloat)] = [
        (66, 10, 0.90),
        (114, 9, 0.52)
    ]
    for cfg in arcConfigs {
        ctx.beginPath()
        ctx.addArc(
            center: CGPoint(x: 0, y: armHeight + 18),
            radius: cfg.radius,
            startAngle: .pi * 0.22,
            endAngle: .pi * 0.78,
            clockwise: false
        )
        ctx.setStrokeColor(CGColor(red: 0.58, green: 0.92, blue: 1.0, alpha: cfg.alpha))
        ctx.setLineWidth(cfg.width)
        ctx.strokePath()
    }
    ctx.restoreGState()

    ctx.restoreGState() // end magnet transform

    // 5. Inner squircle rim highlight (classic Apple icon polish)
    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.24))
    ctx.setLineWidth(6.0)
    ctx.strokePath()
    ctx.restoreGState()

    ctx.restoreGState() // end squircle clip
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func savePNG(_ rep: NSBitmapImageRep, to url: URL) throws {
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG"])
    }
    try data.write(to: url)
}

do {
    try FileManager.default.createDirectory(at: resourcesDir, withIntermediateDirectories: true)

    // Create temporary .iconset directory
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("MacMagnetIcon-\(UUID().uuidString)", isDirectory: true)
    let iconsetURL = tempDir.appendingPathComponent("AppIcon.iconset", isDirectory: true)
    try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let entries: [(filename: String, pixels: Int)] = [
        ("icon_16x16.png", 16),
        ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32),
        ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128),
        ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256),
        ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512),
        ("icon_512x512@2x.png", 1024)
    ]

    var cache: [Int: NSBitmapImageRep] = [:]
    for entry in entries {
        let rep: NSBitmapImageRep
        if let existing = cache[entry.pixels] {
            rep = existing
        } else {
            rep = renderIcon(pixelSize: entry.pixels)
            cache[entry.pixels] = rep
        }
        try savePNG(rep, to: iconsetURL.appendingPathComponent(entry.filename))
    }

    // Save 1024x1024 master PNG
    if let master = cache[1024] {
        try savePNG(master, to: pngOutputURL)
    }

    // Convert .iconset -> .icns using iconutil
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    process.arguments = ["-c", "icns", iconsetURL.path, "-o", icnsOutputURL.path]
    let pipe = Pipe()
    process.standardError = pipe
    try process.run()
    process.waitUntilExit()

    if process.terminationStatus != 0 {
        let errData = pipe.fileHandleForReading.readDataToEndOfFile()
        let errText = String(data: errData, encoding: .utf8) ?? "Unknown error"
        throw NSError(domain: "IconGen", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: "iconutil failed: \(errText)"])
    }

    print("Generated:")
    print("  - \(pngOutputURL.path)")
    print("  - \(icnsOutputURL.path)")
} catch {
    fputs("Error: \(error.localizedDescription)\n", stderr)
    exit(1)
}
