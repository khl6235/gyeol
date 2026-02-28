import Foundation
import Testing
@testable import GyeolCore

@Test
func recommendationsAreSortedBySimilarity() async throws {
    let repo = InMemorySimilarityRepository(
        records: [
            EmbeddingRecord(assetId: "seed", vector: [1, 0]),
            EmbeddingRecord(assetId: "close", vector: [0.98, 0.2]),
            EmbeddingRecord(assetId: "mid", vector: [0.7, 0.7]),
            EmbeddingRecord(assetId: "far", vector: [-1, 0])
        ]
    )

    let results = try await repo.recommendations(
        RecommendationRequest(seedAssetId: "seed", limit: 3)
    )

    #expect(results.map(\.assetId) == ["close", "mid", "far"])
}

@Test
func refreshStateExcludesPreviouslyShownAssets() async throws {
    let repo = InMemorySimilarityRepository(
        records: [
            EmbeddingRecord(assetId: "seed", vector: [1, 0]),
            EmbeddingRecord(assetId: "a", vector: [0.99, 0.1]),
            EmbeddingRecord(assetId: "b", vector: [0.95, 0.2]),
            EmbeddingRecord(assetId: "c", vector: [0.85, 0.4]),
            EmbeddingRecord(assetId: "d", vector: [0.7, 0.7])
        ]
    )

    var refreshState = RefreshState()

    let first = try await repo.recommendations(
        refreshState.nextRequest(seedAssetId: "seed", limit: 2)
    )
    refreshState.markSeen(first)

    let second = try await repo.recommendations(
        refreshState.nextRequest(seedAssetId: "seed", limit: 2)
    )

    let overlap = Set(first.map(\.assetId)).intersection(Set(second.map(\.assetId)))
    #expect(overlap.isEmpty)
}

@Test
func recentOneYearScopeFiltersOlderAssets() {
    let now = ISO8601DateFormatter().date(from: "2026-02-28T00:00:00Z")!
    let calendar = Calendar(identifier: .gregorian)

    let assets = [
        PhotoAsset(
            id: "recent-a",
            localIdentifier: "recent-a",
            creationDate: calendar.date(byAdding: .day, value: -30, to: now)
        ),
        PhotoAsset(
            id: "recent-b",
            localIdentifier: "recent-b",
            creationDate: calendar.date(byAdding: .day, value: -340, to: now)
        ),
        PhotoAsset(
            id: "old",
            localIdentifier: "old",
            creationDate: calendar.date(byAdding: .day, value: -500, to: now)
        ),
        PhotoAsset(id: "undated", localIdentifier: "undated", creationDate: nil)
    ]

    let filtered = IndexingScope.recentOneYear(includeUndated: true).filter(assets, referenceDate: now)

    #expect(filtered.map(\.id) == ["recent-a", "recent-b", "undated"])
}
