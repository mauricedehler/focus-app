#!/usr/bin/env swift
// Reproducible build of the page backgrounds (06.11.2026, docs/NATURE_BACKGROUNDS.md).
//
// Reads the unchanged originals from design/nature/originals/, cuts one rectangle of the original (full height, a
// horizontal band as listed below), scales it proportionally and writes a JPEG to Sources/FocusUI/Resources/. Nothing
// else is changed: no colour filter, no retouching, no generative content, no distortion. Darkening for readability is
// NOT baked in – the app adds it as a layer at runtime. The app crops the rest with a focus point (NaturePhoto.focus).
//
// Usage (macOS, no dependencies):  swift design/nature/make_nature_backgrounds.swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct Spec {
    let original: String      // design/nature/originals/<original>
    let output: String        // Sources/FocusUI/Resources/<output>
    /// Horizontal band of the original that is kept (fractions of the width); always the full height.
    let band: ClosedRange<Double>
    /// Height of the result in px; nil = keep the original's height (never enlarged).
    let height: Int?
    /// JPEG quality of a re-encoded result.
    var quality: Double = 0.9
}

let specs = [
    // Breathwork (06.11.2026): the user's own photograph (iPhone 16, 21.05.2026), 3024 × 4032 – only scaled down to
    // 2868 px height for the asset catalog, colours and colour space (Display P3) unchanged, nothing cut.
    Spec(original: "breathwork-waterfall-IMG_7392.jpeg",
         output: "FocusBackgrounds.xcassets/FocusBreathworkWaterfall.imageset/FocusBreathworkWaterfall.jpg", band: 0...1, height: 2868, quality: 0.92),
]

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
for spec in specs {
    let source = root.appendingPathComponent("design/nature/originals/\(spec.original)")
    guard let src = CGImageSourceCreateWithURL(source as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        fatalError("missing original \(spec.original)")
    }
    let out = root.appendingPathComponent("Sources/FocusUI/Resources/\(spec.output)")
    if spec.band == 0...1 && spec.height == nil {
        // Nothing to cut or scale: the original's bytes, unchanged (no second JPEG generation).
        try? FileManager.default.removeItem(at: out)
        try! FileManager.default.copyItem(at: source, to: out)
        print("\(spec.output): \(image.width) × \(image.height) px, original bytes from \(spec.original)")
        continue
    }
    let x0 = Int((Double(image.width) * spec.band.lowerBound).rounded()), x1 = Int((Double(image.width) * spec.band.upperBound).rounded())
    guard let cut = image.cropping(to: CGRect(x: x0, y: 0, width: x1 - x0, height: image.height)) else { fatalError("crop") }
    let height = min(spec.height ?? image.height, image.height)
    let width = Int((Double(cut.width) * Double(height) / Double(cut.height)).rounded())
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: image.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(cut, in: CGRect(x: 0, y: 0, width: width, height: height))
    let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, [kCGImageDestinationLossyCompressionQuality: spec.quality] as CFDictionary)
    guard CGImageDestinationFinalize(dest) else { fatalError("write \(spec.output)") }
    print("\(spec.output): \(width) × \(height) px from \(spec.original) (band \(spec.band), \(image.width) × \(image.height))")
}
