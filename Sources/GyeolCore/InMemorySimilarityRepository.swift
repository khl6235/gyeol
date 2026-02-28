import Foundation

public actor InMemorySimilarityRepository: SimilarityRepository {
    private var recordsById: [String: EmbeddingRecord]
    private let engine: RecommendationEngine

    public init(records: [EmbeddingRecord] = [], metric: DistanceMetric = .cosine) {
        self.recordsById = Dictionary(uniqueKeysWithValues: records.map { ($0.assetId, $0) })
        self.engine = RecommendationEngine(metric: metric)
    }

    public func replace(with records: [EmbeddingRecord]) {
        recordsById = Dictionary(uniqueKeysWithValues: records.map { ($0.assetId, $0) })
    }

    public func upsert(_ record: EmbeddingRecord) {
        recordsById[record.assetId] = record
    }

    public func recommendations(_ request: RecommendationRequest) async throws -> [RecommendationResult] {
        let records = Array(recordsById.values)
        return try engine.recommend(
            seedAssetId: request.seedAssetId,
            embeddings: records,
            limit: request.limit,
            excluding: request.excludeAssetIds
        )
    }
}
