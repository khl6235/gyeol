#!/usr/bin/env swift

import AppKit
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let outputDir = root.appendingPathComponent("ios/DummyPhotos", isDirectory: true)

try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let existing = (try? FileManager.default.contentsOfDirectory(at: outputDir, includingPropertiesForKeys: nil)) ?? []
for file in existing where file.pathExtension.lowercased() == "jpg" {
    try? FileManager.default.removeItem(at: file)
}

enum Category: CaseIterable {
    case landscape
    case objects
    case portrait
    case outfit
    case food
    case cafe

    var folderName: String {
        switch self {
        case .landscape: return "landscape"
        case .objects: return "objects"
        case .portrait: return "portrait"
        case .outfit: return "outfit"
        case .food: return "food"
        case .cafe: return "cafe"
        }
    }
}

func rand(_ seed: Int, _ salt: Int) -> CGFloat {
    let value = sin(Double(seed * 11939 + salt * 92821)) * 43758.5453
    return CGFloat(value - floor(value))
}

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func cg(_ color: NSColor) -> CGColor {
    color.usingColorSpace(.deviceRGB)!.cgColor
}

func fillGradient(_ ctx: CGContext, rect: CGRect, colors: [NSColor], start: CGPoint, end: CGPoint) {
    let step = 1.0 / CGFloat(max(colors.count - 1, 1))
    let locations: [CGFloat] = (0..<colors.count).map { CGFloat($0) * step }
    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: colors.map(cg) as CFArray,
        locations: locations
    )!
    ctx.drawLinearGradient(gradient, start: start, end: end, options: [])
}

func fillRoundedRect(_ ctx: CGContext, _ rect: CGRect, radius: CGFloat, color: NSColor) {
    ctx.setFillColor(cg(color))
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(path)
    ctx.fillPath()
}

func addGrain(_ ctx: CGContext, rect: CGRect, seed: Int) {
    let count = 2200
    for i in 0..<count {
        let x = rect.minX + rect.width * rand(seed, 10_000 + i)
        let y = rect.minY + rect.height * rand(seed, 20_000 + i)
        let alpha = 0.02 + (0.04 * rand(seed, 30_000 + i))
        let shade = 0.35 + (0.45 * rand(seed, 40_000 + i))
        ctx.setFillColor(cg(NSColor(calibratedWhite: shade, alpha: alpha)))
        ctx.fill(CGRect(x: x, y: y, width: 1.5, height: 1.5))
    }
}

func addVignette(_ ctx: CGContext, rect: CGRect) {
    let colors = [
        NSColor(calibratedWhite: 0, alpha: 0.0),
        NSColor(calibratedWhite: 0, alpha: 0.18)
    ]
    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: colors.map(cg) as CFArray,
        locations: [0.55, 1.0]
    )!

    let center = CGPoint(x: rect.midX, y: rect.midY)
    ctx.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: rect.width * 0.15,
        endCenter: center,
        endRadius: rect.width * 0.75,
        options: [.drawsAfterEndLocation]
    )
}

func drawLandscape(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(245, 198, 154), rgb(140, 173, 212), rgb(70, 97, 133)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    let horizon = rect.height * (0.42 + 0.08 * rand(seed, 1))
    ctx.setFillColor(cg(rgb(58, 74, 95, 0.95)))
    ctx.beginPath()
    ctx.move(to: CGPoint(x: 0, y: horizon))
    ctx.addLine(to: CGPoint(x: rect.width * 0.23, y: rect.height * 0.68))
    ctx.addLine(to: CGPoint(x: rect.width * 0.5, y: horizon + rect.height * 0.12))
    ctx.addLine(to: CGPoint(x: rect.width * 0.82, y: rect.height * 0.7))
    ctx.addLine(to: CGPoint(x: rect.width, y: horizon + rect.height * 0.04))
    ctx.addLine(to: CGPoint(x: rect.width, y: 0))
    ctx.addLine(to: CGPoint(x: 0, y: 0))
    ctx.closePath()
    ctx.fillPath()

    fillRoundedRect(
        ctx,
        CGRect(x: 0, y: 0, width: rect.width, height: horizon * 0.5),
        radius: 0,
        color: rgb(46, 62, 82, 0.65)
    )

    let sunX = rect.width * (0.2 + 0.55 * rand(seed, 2))
    let sunY = rect.height * (0.68 + 0.18 * rand(seed, 3))
    ctx.setFillColor(cg(rgb(255, 239, 216, 0.7)))
    ctx.fillEllipse(in: CGRect(x: sunX, y: sunY, width: 120, height: 120))

    for i in 0..<6 {
        let treeX = rect.width * (CGFloat(i) * 0.17 + 0.03)
        let treeH = rect.height * (0.08 + 0.08 * rand(seed, 100 + i))
        ctx.setFillColor(cg(rgb(28, 39, 49, 0.75)))
        ctx.fill(CGRect(x: treeX, y: horizon - 20, width: 12, height: treeH))
        ctx.beginPath()
        ctx.move(to: CGPoint(x: treeX - 26, y: horizon + treeH * 0.2))
        ctx.addLine(to: CGPoint(x: treeX + 6, y: horizon + treeH))
        ctx.addLine(to: CGPoint(x: treeX + 38, y: horizon + treeH * 0.2))
        ctx.closePath()
        ctx.fillPath()
    }
}

func drawObjects(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(220, 210, 198), rgb(183, 168, 152)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    fillRoundedRect(ctx, CGRect(x: 160, y: 180, width: 860, height: 860), radius: 40, color: rgb(245, 236, 225, 0.95))
    fillRoundedRect(ctx, CGRect(x: 220, y: 520, width: 520, height: 360), radius: 22, color: rgb(255, 252, 247, 0.95)) // notebook
    fillRoundedRect(ctx, CGRect(x: 770, y: 520, width: 180, height: 340), radius: 14, color: rgb(43, 43, 45, 0.92)) // phone

    ctx.setStrokeColor(cg(rgb(60, 60, 60, 0.75)))
    ctx.setLineWidth(12)
    ctx.strokeEllipse(in: CGRect(x: 700, y: 230, width: 220, height: 220)) // cup rim
    ctx.setFillColor(cg(rgb(236, 226, 213, 0.9)))
    ctx.fillEllipse(in: CGRect(x: 720, y: 250, width: 180, height: 180))

    ctx.setStrokeColor(cg(rgb(80, 80, 83, 0.7)))
    ctx.setLineWidth(10)
    ctx.strokeEllipse(in: CGRect(x: 900, y: 285, width: 60, height: 120)) // cup handle

    fillRoundedRect(ctx, CGRect(x: 280, y: 300, width: 360, height: 18), radius: 9, color: rgb(76, 88, 102, 0.9)) // pen
    fillRoundedRect(ctx, CGRect(x: 330, y: 322, width: 260, height: 12), radius: 6, color: rgb(134, 147, 160, 0.9))

    ctx.setStrokeColor(cg(rgb(88, 88, 88, 0.6))) // glasses
    ctx.setLineWidth(8)
    ctx.strokeEllipse(in: CGRect(x: 270, y: 700, width: 120, height: 80))
    ctx.strokeEllipse(in: CGRect(x: 398, y: 700, width: 120, height: 80))
    ctx.move(to: CGPoint(x: 390, y: 740))
    ctx.addLine(to: CGPoint(x: 398, y: 740))
    ctx.strokePath()
}

func drawPortrait(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(213, 208, 204), rgb(170, 164, 162)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    // torso
    fillRoundedRect(ctx, CGRect(x: 300, y: 120, width: 600, height: 420), radius: 120, color: rgb(56, 62, 71, 0.96))

    // neck
    fillRoundedRect(ctx, CGRect(x: 535, y: 490, width: 130, height: 110), radius: 35, color: rgb(224, 188, 165, 1.0))

    // face
    ctx.setFillColor(cg(rgb(232, 196, 172, 1.0)))
    ctx.fillEllipse(in: CGRect(x: 410, y: 520, width: 380, height: 430))

    // hair
    ctx.setFillColor(cg(rgb(48, 39, 34, 0.98)))
    let hair = CGMutablePath()
    hair.move(to: CGPoint(x: 430, y: 780))
    hair.addCurve(to: CGPoint(x: 770, y: 790), control1: CGPoint(x: 490, y: 980), control2: CGPoint(x: 700, y: 990))
    hair.addLine(to: CGPoint(x: 790, y: 650))
    hair.addCurve(to: CGPoint(x: 420, y: 640), control1: CGPoint(x: 720, y: 700), control2: CGPoint(x: 500, y: 690))
    hair.closeSubpath()
    ctx.addPath(hair)
    ctx.fillPath()

    // eyes
    fillRoundedRect(ctx, CGRect(x: 500, y: 690, width: 85, height: 24), radius: 12, color: rgb(56, 43, 38, 0.95))
    fillRoundedRect(ctx, CGRect(x: 630, y: 690, width: 85, height: 24), radius: 12, color: rgb(56, 43, 38, 0.95))

    // lips
    fillRoundedRect(ctx, CGRect(x: 560, y: 590, width: 95, height: 22), radius: 11, color: rgb(160, 99, 94, 0.85))

    // light leak
    fillGradient(
        ctx,
        rect: CGRect(x: 0, y: 0, width: rect.width * 0.45, height: rect.height),
        colors: [rgb(255, 255, 255, 0.17), rgb(255, 255, 255, 0.01)],
        start: CGPoint(x: 0, y: 0),
        end: CGPoint(x: rect.width * 0.45, y: 0)
    )
}

func drawOutfit(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(232, 229, 224), rgb(200, 196, 190)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    // rack
    fillRoundedRect(ctx, CGRect(x: 170, y: 980, width: 860, height: 18), radius: 9, color: rgb(108, 108, 112, 0.95))
    fillRoundedRect(ctx, CGRect(x: 195, y: 180, width: 16, height: 810), radius: 8, color: rgb(108, 108, 112, 0.95))
    fillRoundedRect(ctx, CGRect(x: 1014, y: 180, width: 16, height: 810), radius: 8, color: rgb(108, 108, 112, 0.95))

    let clothColors = [
        rgb(214, 206, 195), rgb(62, 67, 76), rgb(184, 171, 156), rgb(240, 236, 230), rgb(130, 123, 116)
    ]

    for i in 0..<5 {
        let x = 260 + CGFloat(i) * 150
        fillRoundedRect(ctx, CGRect(x: x, y: 520, width: 120, height: 360), radius: 30, color: clothColors[i])
        fillRoundedRect(ctx, CGRect(x: x - 40, y: 690, width: 200, height: 80), radius: 35, color: clothColors[i].blended(withFraction: 0.2, of: .white) ?? clothColors[i])
        fillRoundedRect(ctx, CGRect(x: x + 48, y: 900, width: 24, height: 60), radius: 8, color: rgb(90, 90, 96, 0.9))
    }

    // shoes
    fillRoundedRect(ctx, CGRect(x: 380, y: 130, width: 170, height: 70), radius: 24, color: rgb(45, 45, 48, 0.95))
    fillRoundedRect(ctx, CGRect(x: 610, y: 130, width: 170, height: 70), radius: 24, color: rgb(236, 233, 226, 0.95))
}

func drawFood(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(190, 166, 145), rgb(151, 123, 101)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    // plate
    ctx.setFillColor(cg(rgb(245, 242, 237, 0.98)))
    ctx.fillEllipse(in: CGRect(x: 240, y: 220, width: 720, height: 720))
    ctx.setFillColor(cg(rgb(224, 219, 212, 0.55)))
    ctx.fillEllipse(in: CGRect(x: 300, y: 280, width: 600, height: 600))

    // food items (pasta + salad + toast)
    for i in 0..<18 {
        let angle = CGFloat(i) / 18.0 * .pi * 2
        let x = 600 + cos(angle) * 170
        let y = 600 + sin(angle) * 120
        fillRoundedRect(ctx, CGRect(x: x, y: y, width: 120, height: 20), radius: 10, color: rgb(235, 175, 92, 0.88))
    }

    for i in 0..<14 {
        let x = 470 + CGFloat(i * 37 % 220)
        let y = 470 + CGFloat(i * 29 % 180)
        ctx.setFillColor(cg(rgb(84, 126, 68, 0.9)))
        ctx.fillEllipse(in: CGRect(x: x, y: y, width: 45, height: 28))
    }

    fillRoundedRect(ctx, CGRect(x: 325, y: 420, width: 180, height: 120), radius: 20, color: rgb(194, 136, 77, 0.95))

    // drink
    fillRoundedRect(ctx, CGRect(x: 870, y: 280, width: 120, height: 220), radius: 26, color: rgb(245, 235, 224, 0.7))
    fillRoundedRect(ctx, CGRect(x: 895, y: 330, width: 70, height: 145), radius: 18, color: rgb(158, 103, 78, 0.8))
}

func drawCafe(_ ctx: CGContext, rect: CGRect, seed: Int) {
    fillGradient(
        ctx,
        rect: rect,
        colors: [rgb(145, 139, 133), rgb(96, 91, 87)],
        start: CGPoint(x: rect.minX, y: rect.maxY),
        end: CGPoint(x: rect.maxX, y: rect.minY)
    )

    // window frame
    fillRoundedRect(ctx, CGRect(x: 90, y: 540, width: 1020, height: 560), radius: 24, color: rgb(53, 52, 54, 0.88))
    fillRoundedRect(ctx, CGRect(x: 125, y: 575, width: 450, height: 490), radius: 16, color: rgb(193, 198, 201, 0.88))
    fillRoundedRect(ctx, CGRect(x: 625, y: 575, width: 450, height: 490), radius: 16, color: rgb(180, 186, 190, 0.88))

    // table
    fillRoundedRect(ctx, CGRect(x: 120, y: 120, width: 980, height: 250), radius: 26, color: rgb(92, 72, 56, 0.95))

    // coffee + dessert + book
    fillRoundedRect(ctx, CGRect(x: 260, y: 200, width: 220, height: 120), radius: 60, color: rgb(239, 232, 221, 0.98))
    fillRoundedRect(ctx, CGRect(x: 300, y: 225, width: 140, height: 70), radius: 34, color: rgb(120, 86, 62, 0.9))
    ctx.setStrokeColor(cg(rgb(240, 232, 223, 0.98)))
    ctx.setLineWidth(12)
    ctx.strokeEllipse(in: CGRect(x: 450, y: 215, width: 50, height: 85))

    fillRoundedRect(ctx, CGRect(x: 560, y: 190, width: 220, height: 100), radius: 30, color: rgb(201, 154, 102, 0.95))
    fillRoundedRect(ctx, CGRect(x: 820, y: 175, width: 210, height: 140), radius: 14, color: rgb(228, 221, 212, 0.96))
    fillRoundedRect(ctx, CGRect(x: 835, y: 238, width: 180, height: 12), radius: 6, color: rgb(186, 176, 165, 0.9))
}

func makeImage(category: Category, seed: Int) -> NSImage {
    let size = NSSize(width: 1440, height: 1440)
    let image = NSImage(size: size)
    image.lockFocus()

    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }

    let rect = CGRect(origin: .zero, size: size)

    switch category {
    case .landscape:
        drawLandscape(ctx, rect: rect, seed: seed)
    case .objects:
        drawObjects(ctx, rect: rect, seed: seed)
    case .portrait:
        drawPortrait(ctx, rect: rect, seed: seed)
    case .outfit:
        drawOutfit(ctx, rect: rect, seed: seed)
    case .food:
        drawFood(ctx, rect: rect, seed: seed)
    case .cafe:
        drawCafe(ctx, rect: rect, seed: seed)
    }

    addGrain(ctx, rect: rect, seed: seed)
    addVignette(ctx, rect: rect)

    image.unlockFocus()
    return image
}

func writeJPEG(_ image: NSImage, to url: URL, compression: CGFloat = 0.94) throws {
    guard
        let tiff = image.tiffRepresentation,
        let bitmap = NSBitmapImageRep(data: tiff),
        let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: compression])
    else {
        throw NSError(domain: "DummyImage", code: 1)
    }

    try jpeg.write(to: url)
}

var total = 0
for (categoryIndex, category) in Category.allCases.enumerated() {
    for variant in 1...4 {
        total += 1
        let seed = categoryIndex * 100 + variant
        let image = makeImage(category: category, seed: seed)
        let filename = "\(category.folderName)_\(String(format: "%02d", variant)).jpg"
        let fileURL = outputDir.appendingPathComponent(filename)
        try writeJPEG(image, to: fileURL)
    }
}

print("Generated \(total) themed dummy photos at \(outputDir.path)")
