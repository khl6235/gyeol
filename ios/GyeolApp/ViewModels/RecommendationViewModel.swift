#if os(iOS)
import Foundation
import UIKit
import GyeolCore

@MainActor
final class RecommendationViewModel: ObservableObject {
    @Published private(set) var assets: [PhotoAsset] = []
    @Published private(set) var recommendations: [PhotoAsset] = []
    @Published private(set) var seedAsset: PhotoAsset?
    @Published private(set) var isLoadingRecommendations = false
    @Published var errorMessage: String?

    private let photoLibraryService: PhotoLibraryService
    private let store: SQLiteEmbeddingStore
    private let embeddingService: VisionEmbeddingService
    private let repository = InMemorySimilarityRepository()

    private var refreshState = RefreshState()
    private var assetsById: [String: PhotoAsset] = [:]
    private var rankedResults: [RecommendationResult] = []
    private var refreshExpansionStep = 0

    init(
        photoLibraryService: PhotoLibraryService,
        store: SQLiteEmbeddingStore,
        embeddingService: VisionEmbeddingService = VisionEmbeddingService()
    ) {
        self.photoLibraryService = photoLibraryService
        self.store = store
        self.embeddingService = embeddingService
    }

    func reloadAssets(scope: IndexingScope = .recentOneYear()) async {
        let fetched = photoLibraryService.fetchAssets(scope: scope)
        assets = fetched
        assetsById = Dictionary(uniqueKeysWithValues: fetched.map { ($0.id, $0) })
        rankedResults = []
        refreshExpansionStep = 0

        if let seedAsset, assetsById[seedAsset.id] == nil {
            self.seedAsset = nil
            recommendations = []
        }

        await refreshRepository()
    }

    func selectSeed(_ asset: PhotoAsset) async {
        seedAsset = asset
        refreshState = RefreshState()
        rankedResults = []
        refreshExpansionStep = 0
        await recommendCurrentSeed()
    }

    func refreshRecommendations() async {
        await recommendCurrentSeed(isRefresh: true)
    }

    func thumbnail(for asset: PhotoAsset, targetSize: CGSize = CGSize(width: 360, height: 360)) async throws -> UIImage {
        try await photoLibraryService.thumbnail(for: asset.localIdentifier, targetSize: targetSize)
    }

    func fullImage(for asset: PhotoAsset) async throws -> UIImage {
        try await photoLibraryService.fullImage(for: asset.localIdentifier)
    }

    private func refreshRepository() async {
        do {
            let records = try await store.loadAll()
            await repository.replace(with: records)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func recommendCurrentSeed(isRefresh: Bool = false) async {
        guard let seedAsset else { return }

        isLoadingRecommendations = true
        defer { isLoadingRecommendations = false }

        errorMessage = nil
        await refreshRepository()

        do {
            if rankedResults.isEmpty {
                rankedResults = try await loadRankedResults(seedAssetId: seedAsset.id)
            }

            let results = nextResultsFromRanked(isRefresh: isRefresh)
            apply(results: results)
        } catch let coreError as GyeolCoreError where coreError == .seedAssetNotFound(seedAsset.id) {
            do {
                try await ensureEmbeddingExists(for: seedAsset)
                await refreshRepository()
                rankedResults = try await loadRankedResults(seedAssetId: seedAsset.id)
                refreshState = RefreshState()
                refreshExpansionStep = 0
                let retryResults = nextResultsFromRanked(isRefresh: isRefresh)
                apply(results: retryResults)
            } catch {
                errorMessage = error.localizedDescription
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadRankedResults(seedAssetId: String) async throws -> [RecommendationResult] {
        let totalLimit = max(10, assets.count)
        return try await repository.recommendations(
            RecommendationRequest(seedAssetId: seedAssetId, limit: totalLimit, excludeAssetIds: [])
        )
    }

    private func nextResultsFromRanked(isRefresh: Bool) -> [RecommendationResult] {
        guard !rankedResults.isEmpty else { return [] }

        let batchSize = 10
        if !isRefresh {
            let initial = Array(rankedResults.prefix(batchSize))
            return initial
        }

        refreshExpansionStep += 1
        let initialWindow = 16
        let windowGrowth = 8
        let maxWindow = min(
            rankedResults.count,
            initialWindow + (refreshExpansionStep * windowGrowth)
        )

        let seen = refreshState.seenAssetIds
        var candidates = Array(rankedResults.prefix(maxWindow))
            .filter { !seen.contains($0.assetId) }

        if candidates.count < batchSize {
            candidates = rankedResults.filter { !seen.contains($0.assetId) }
        }

        if candidates.isEmpty {
            // Restart from most similar cluster instead of jumping to very distant photos.
            refreshState = RefreshState()
            refreshExpansionStep = 0
            candidates = Array(rankedResults.prefix(min(batchSize, rankedResults.count)))
        }

        return Array(candidates.prefix(batchSize))
    }

    private func ensureEmbeddingExists(for asset: PhotoAsset) async throws {
        let image = try await photoLibraryService.thumbnail(
            for: asset.localIdentifier,
            targetSize: CGSize(width: 512, height: 512)
        )
        let vector = try embeddingService.makeEmbedding(from: image)
        try await store.upsert(
            EmbeddingRecord(assetId: asset.id, vector: vector)
        )
    }

    private func apply(results: [RecommendationResult]) {
        refreshState.markSeen(results)
        recommendations = results.compactMap { assetsById[$0.assetId] }
    }
}
#endif
