import Foundation

public enum DistanceMetric: Sendable {
    case cosine
    case euclidean

    func distance(_ lhs: [Float], _ rhs: [Float]) -> Float {
        guard lhs.count == rhs.count, !lhs.isEmpty else {
            return .infinity
        }

        switch self {
        case .cosine:
            var dot: Float = 0
            var lhsNorm: Float = 0
            var rhsNorm: Float = 0

            for i in lhs.indices {
                dot += lhs[i] * rhs[i]
                lhsNorm += lhs[i] * lhs[i]
                rhsNorm += rhs[i] * rhs[i]
            }

            let denominator = (lhsNorm.squareRoot() * rhsNorm.squareRoot())
            guard denominator > 0 else {
                return .infinity
            }
            return 1 - (dot / denominator)

        case .euclidean:
            var sum: Float = 0
            for i in lhs.indices {
                let diff = lhs[i] - rhs[i]
                sum += diff * diff
            }
            return sum.squareRoot()
        }
    }
}

public struct RecommendationEngine: Sendable {
    private let metric: DistanceMetric

    public init(metric: DistanceMetric = .cosine) {
        self.metric = metric
    }

    public func recommend(
        seedAssetId: String,
        embeddings: [EmbeddingRecord],
        limit: Int,
        excluding: Set<String> = []
    ) throws -> [RecommendationResult] {
        guard let seedRecord = embeddings.first(where: { $0.assetId == seedAssetId }) else {
            throw GyeolCoreError.seedAssetNotFound(seedAssetId)
        }

        let excluded = excluding.union([seedAssetId])

        let ranked = embeddings
            .lazy
            .filter { !excluded.contains($0.assetId) }
            .compactMap { record -> RecommendationResult? in
                let score = metric.distance(seedRecord.vector, record.vector)
                guard score.isFinite else {
                    return nil
                }
                return RecommendationResult(assetId: record.assetId, score: score)
            }
            .sorted { lhs, rhs in
                if lhs.score == rhs.score {
                    return lhs.assetId < rhs.assetId
                }
                return lhs.score < rhs.score
            }

        return Array(ranked.prefix(max(1, limit)))
    }
}
