import Foundation

public struct PhotoAsset: Equatable, Sendable {
    public let id: String
    public let localIdentifier: String
    public let creationDate: Date?

    public init(id: String, localIdentifier: String, creationDate: Date?) {
        self.id = id
        self.localIdentifier = localIdentifier
        self.creationDate = creationDate
    }
}

public struct EmbeddingRecord: Equatable, Sendable {
    public let assetId: String
    public let vector: [Float]
    public let updatedAt: Date

    public init(assetId: String, vector: [Float], updatedAt: Date = Date()) {
        self.assetId = assetId
        self.vector = vector
        self.updatedAt = updatedAt
    }
}

public struct RecommendationRequest: Equatable, Sendable {
    public let seedAssetId: String
    public let limit: Int
    public let excludeAssetIds: Set<String>

    public init(seedAssetId: String, limit: Int = 10, excludeAssetIds: Set<String> = []) {
        self.seedAssetId = seedAssetId
        self.limit = max(1, limit)
        self.excludeAssetIds = excludeAssetIds
    }
}

public struct RecommendationResult: Equatable, Sendable {
    public let assetId: String
    public let score: Float

    public init(assetId: String, score: Float) {
        self.assetId = assetId
        self.score = score
    }
}

public enum GyeolCoreError: Error, Equatable, Sendable {
    case seedAssetNotFound(String)
}
