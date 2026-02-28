public protocol SimilarityRepository: Sendable {
    func recommendations(_ request: RecommendationRequest) async throws -> [RecommendationResult]
}
