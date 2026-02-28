import Foundation

public struct RefreshState: Sendable {
    public private(set) var seenAssetIds: Set<String>

    public init(seenAssetIds: Set<String> = []) {
        self.seenAssetIds = seenAssetIds
    }

    public mutating func markSeen(_ results: [RecommendationResult]) {
        for result in results {
            seenAssetIds.insert(result.assetId)
        }
    }

    public func nextRequest(seedAssetId: String, limit: Int = 10) -> RecommendationRequest {
        RecommendationRequest(seedAssetId: seedAssetId, limit: limit, excludeAssetIds: seenAssetIds)
    }
}
