#!/usr/bin/env swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import AppKit

// Daily Actions の App Icon を 1024x1024 で 3 バリアント生成する。
// 使い方:  swift Tools/GenerateAppIcon.swift <出力ディレクトリ>

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    print("Usage: swift Tools/GenerateAppIcon.swift <output-directory>")
    exit(1)
}

let outputDir = (arguments[1] as NSString).expandingTildeInPath
let outputURL = URL(fileURLWithPath: outputDir, isDirectory: true)
try? FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

enum Variant: String {
    case light, dark, tinted
}

func gradientColors(_ variant: Variant) -> [CGColor] {
    switch variant {
    case .light:
        return [
            CGColor(red: 0.36, green: 0.78, blue: 0.55, alpha: 1.0),
            CGColor(red: 0.10, green: 0.55, blue: 0.40, alpha: 1.0)
        ]
    case .dark:
        return [
            CGColor(red: 0.15, green: 0.20, blue: 0.30, alpha: 1.0),
            CGColor(red: 0.05, green: 0.08, blue: 0.13, alpha: 1.0)
        ]
    case .tinted:
        return [
            CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
            CGColor(red: 0.85, green: 0.85, blue: 0.85, alpha: 1.0)
        ]
    }
}

func foregroundColor(_ variant: Variant) -> CGColor {
    switch variant {
    case .light: return CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    case .dark:  return CGColor(red: 0.55, green: 0.95, blue: 0.75, alpha: 1)
    case .tinted: return CGColor(red: 0.10, green: 0.10, blue: 0.10, alpha: 1)
    }
}

func generate(variant: Variant) -> CGImage? {
    let size = 1024
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    // Background gradient
    let colors = gradientColors(variant)
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: [0, 1]) {
        context.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: CGFloat(size)),
            end: CGPoint(x: CGFloat(size), y: 0),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }

    // 動きの軌跡（swoosh）: チェックマークの後ろに横方向に伸びる弧を描画
    let foreground = foregroundColor(variant)
    drawMotionTrail(in: context, size: CGFloat(size), color: foreground)

    // Center checkmark glyph drawn with NSAttributedString
    let glyph = "✓"
    let fontSize: CGFloat = 700
    let nsColor = NSColor(
        red: foreground.components?[0] ?? 1,
        green: foreground.components?[1] ?? 1,
        blue: foreground.components?[2] ?? 1,
        alpha: 1
    )
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: fontSize, weight: .heavy),
        .foregroundColor: nsColor
    ]
    let attributed = NSAttributedString(string: glyph, attributes: attributes)
    let line = CTLineCreateWithAttributedString(attributed)
    let bounds = CTLineGetImageBounds(line, context)

    // 中心からやや右にオフセットして、軌跡が左から伸びるように見せる
    let offsetX: CGFloat = 30
    let x = (CGFloat(size) - bounds.width) / 2 - bounds.minX + offsetX
    let y = (CGFloat(size) - bounds.height) / 2 - bounds.minY
    context.textPosition = CGPoint(x: x, y: y)
    CTLineDraw(line, context)

    // ハイライト光: 上部の柔らかい弧
    if variant != .tinted {
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
        context.fillEllipse(in: CGRect(x: -200, y: 720, width: 700, height: 700))
    }

    return context.makeImage()
}

/// チェックマークから左方向に伸びる「動きの軌跡」を 3 本の弧で描画
func drawMotionTrail(in context: CGContext, size: CGFloat, color: CGColor) {
    let centerY: CGFloat = size / 2
    let alpha: CGFloat = 0.28

    let trailColor = CGColor(
        red: color.components?[0] ?? 1,
        green: color.components?[1] ?? 1,
        blue: color.components?[2] ?? 1,
        alpha: alpha
    )

    context.saveGState()
    context.setStrokeColor(trailColor)
    context.setLineCap(.round)

    // 3 本の軌跡を異なる長さ/太さで描画
    let trails: [(yOffset: CGFloat, length: CGFloat, width: CGFloat)] = [
        (-50, 240, 36),
        (10,  340, 50),
        (80,  220, 30)
    ]
    for trail in trails {
        let startX = size * 0.18
        let endX = startX + trail.length
        let y = centerY + trail.yOffset
        context.setLineWidth(trail.width)
        context.move(to: CGPoint(x: startX, y: y))
        context.addLine(to: CGPoint(x: endX, y: y))
        context.strokePath()
    }
    context.restoreGState()
}

func writePNG(_ image: CGImage, to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AppIcon", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create destination"])
    }
    CGImageDestinationAddImage(destination, image, nil)
    if !CGImageDestinationFinalize(destination) {
        throw NSError(domain: "AppIcon", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to finalize image"])
    }
}

for variant in [Variant.light, .dark, .tinted] {
    guard let image = generate(variant: variant) else {
        print("Failed to generate \(variant.rawValue)")
        exit(2)
    }
    let url = outputURL.appendingPathComponent("AppIcon-\(variant.rawValue).png")
    do {
        try writePNG(image, to: url)
        print("Generated: \(url.path)")
    } catch {
        print("Error writing \(variant.rawValue): \(error)")
        exit(3)
    }
}

print("Done.")
