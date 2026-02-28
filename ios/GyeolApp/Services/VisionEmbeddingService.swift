#if os(iOS)
import Foundation
import UIKit
import Vision
import CoreGraphics

enum VisionEmbeddingError: LocalizedError {
    case missingCGImage
    case unsupportedElementType
    case emptyFeaturePrint

    var errorDescription: String? {
        switch self {
        case .missingCGImage:
            return "임베딩 생성을 위한 이미지 포맷 변환에 실패했어요."
        case .unsupportedElementType:
            return "지원하지 않는 임베딩 타입이에요."
        case .emptyFeaturePrint:
            return "Vision feature print를 생성하지 못했어요."
        }
    }
}

struct VisionEmbeddingService {
    func makeEmbedding(from image: UIImage) throws -> [Float] {
        guard let cgImage = image.cgImage else {
            throw VisionEmbeddingError.missingCGImage
        }

        do {
            let request = VNGenerateImageFeaturePrintRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            guard let observation = request.results?.first as? VNFeaturePrintObservation else {
                throw VisionEmbeddingError.emptyFeaturePrint
            }

            return try vector(from: observation)
        } catch {
            // Some simulator/runtime environments fail to create Vision backend contexts.
            // Fall back to a lightweight color-distribution embedding so recommendations still work.
            return try fallbackEmbedding(from: cgImage)
        }
    }

    private func vector(from observation: VNFeaturePrintObservation) throws -> [Float] {
        let data = observation.data
        let count = observation.elementCount

        switch observation.elementType {
        case .float:
            return data.withUnsafeBytes { rawBuffer in
                let buffer = rawBuffer.bindMemory(to: Float.self)
                return Array(buffer.prefix(count))
            }

        case .double:
            return data.withUnsafeBytes { rawBuffer in
                let buffer = rawBuffer.bindMemory(to: Double.self)
                return Array(buffer.prefix(count).map(Float.init))
            }

        case .unknown:
            throw VisionEmbeddingError.unsupportedElementType

        @unknown default:
            throw VisionEmbeddingError.unsupportedElementType
        }
    }

    private func fallbackEmbedding(from cgImage: CGImage) throws -> [Float] {
        let width = 64
        let height = 64

        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            throw VisionEmbeddingError.missingCGImage
        }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        let simpleBins = 8
        var histR = [Float](repeating: 0, count: simpleBins)
        var histG = [Float](repeating: 0, count: simpleBins)
        var histB = [Float](repeating: 0, count: simpleBins)
        var histL = [Float](repeating: 0, count: simpleBins)

        let cubeBinsPerChannel = 4
        var cubeHistogram = [Float](repeating: 0, count: cubeBinsPerChannel * cubeBinsPerChannel * cubeBinsPerChannel)

        let gridSize = 4
        var gridMeans = [Float](repeating: 0, count: gridSize * gridSize * 4) // r,g,b,l
        var gridCounts = [Float](repeating: 0, count: gridSize * gridSize)

        var luminance = [Float](repeating: 0, count: width * height)

        var sumR: Float = 0
        var sumG: Float = 0
        var sumB: Float = 0
        var sumL: Float = 0

        let pixelCount = width * height
        for i in 0..<pixelCount {
            let base = i * 4
            let r = Float(pixels[base]) / 255
            let g = Float(pixels[base + 1]) / 255
            let b = Float(pixels[base + 2]) / 255
            let l = (0.299 * r) + (0.587 * g) + (0.114 * b)
            luminance[i] = l

            sumR += r
            sumG += g
            sumB += b
            sumL += l

            let rBin = min(simpleBins - 1, Int(r * Float(simpleBins)))
            let gBin = min(simpleBins - 1, Int(g * Float(simpleBins)))
            let bBin = min(simpleBins - 1, Int(b * Float(simpleBins)))
            let lBin = min(simpleBins - 1, Int(l * Float(simpleBins)))

            histR[rBin] += 1
            histG[gBin] += 1
            histB[bBin] += 1
            histL[lBin] += 1

            let cr = min(cubeBinsPerChannel - 1, Int(r * Float(cubeBinsPerChannel)))
            let cg = min(cubeBinsPerChannel - 1, Int(g * Float(cubeBinsPerChannel)))
            let cb = min(cubeBinsPerChannel - 1, Int(b * Float(cubeBinsPerChannel)))
            let cubeIdx = (cr * cubeBinsPerChannel * cubeBinsPerChannel) + (cg * cubeBinsPerChannel) + cb
            cubeHistogram[cubeIdx] += 1

            let x = i % width
            let y = i / width
            let gx = min(gridSize - 1, x * gridSize / width)
            let gy = min(gridSize - 1, y * gridSize / height)
            let gridIdx = gy * gridSize + gx
            let offset = gridIdx * 4
            gridMeans[offset] += r
            gridMeans[offset + 1] += g
            gridMeans[offset + 2] += b
            gridMeans[offset + 3] += l
            gridCounts[gridIdx] += 1
        }

        let invCount = 1 / Float(pixelCount)
        let meanR = sumR * invCount
        let meanG = sumG * invCount
        let meanB = sumB * invCount
        let meanL = sumL * invCount

        var varR: Float = 0
        var varG: Float = 0
        var varB: Float = 0
        var varL: Float = 0

        for i in 0..<pixelCount {
            let base = i * 4
            let r = Float(pixels[base]) / 255
            let g = Float(pixels[base + 1]) / 255
            let b = Float(pixels[base + 2]) / 255
            let l = (0.299 * r) + (0.587 * g) + (0.114 * b)

            varR += (r - meanR) * (r - meanR)
            varG += (g - meanG) * (g - meanG)
            varB += (b - meanB) * (b - meanB)
            varL += (l - meanL) * (l - meanL)
        }

        let stdR = (varR * invCount).squareRoot()
        let stdG = (varG * invCount).squareRoot()
        let stdB = (varB * invCount).squareRoot()
        let stdL = (varL * invCount).squareRoot()

        func normalize(_ hist: [Float]) -> [Float] {
            hist.map { $0 * invCount }
        }

        for i in 0..<gridCounts.count {
            let c = max(1, gridCounts[i])
            let offset = i * 4
            gridMeans[offset] /= c
            gridMeans[offset + 1] /= c
            gridMeans[offset + 2] /= c
            gridMeans[offset + 3] /= c
        }

        // Sobel-like gradient histogram for basic texture/structure clues.
        let edgeBins = 8
        var edgeHistogram = [Float](repeating: 0, count: edgeBins)
        var edgeEnergy: Float = 0
        if width > 2, height > 2 {
            for y in 1..<(height - 1) {
                for x in 1..<(width - 1) {
                    let idx = y * width + x
                    let left = luminance[idx - 1]
                    let right = luminance[idx + 1]
                    let up = luminance[idx - width]
                    let down = luminance[idx + width]

                    let gx = right - left
                    let gy = down - up
                    let magnitude = (gx * gx + gy * gy).squareRoot()
                    edgeEnergy += magnitude

                    var angle = atan2(gy, gx) // -pi...pi
                    if angle < 0 { angle += (.pi * 2) }
                    let bin = min(edgeBins - 1, Int((angle / (.pi * 2)) * Float(edgeBins)))
                    edgeHistogram[bin] += magnitude
                }
            }
        }

        let edgeSum = max(1e-6, edgeHistogram.reduce(0, +))
        edgeHistogram = edgeHistogram.map { $0 / edgeSum }
        let meanEdgeEnergy = edgeEnergy * invCount

        var vector: [Float] = []
        vector.reserveCapacity(
            9
            + histR.count + histG.count + histB.count + histL.count
            + cubeHistogram.count
            + gridMeans.count
            + edgeHistogram.count
        )

        vector.append(contentsOf: [meanR, meanG, meanB, meanL, stdR, stdG, stdB, stdL, meanEdgeEnergy])
        vector.append(contentsOf: normalize(histR))
        vector.append(contentsOf: normalize(histG))
        vector.append(contentsOf: normalize(histB))
        vector.append(contentsOf: normalize(histL))
        vector.append(contentsOf: normalize(cubeHistogram))
        vector.append(contentsOf: gridMeans)
        vector.append(contentsOf: edgeHistogram)

        // L2 normalization for stable cosine distance comparisons.
        var squaredSum: Float = 0
        for value in vector {
            squaredSum += value * value
        }
        let norm = sqrt(squaredSum)
        if norm > 0 {
            vector = vector.map { $0 / norm }
        }

        return vector
    }
}
#endif
