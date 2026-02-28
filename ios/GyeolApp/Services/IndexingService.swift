#if os(iOS)
import Foundation
import UIKit
import GyeolCore

@MainActor
final class IndexingService: ObservableObject {
    enum State: Equatable {
        case idle
        case running(progress: Double, processed: Int, total: Int)
        case completed(indexed: Int, skipped: Int)
        case failed(String)
    }

    @Published private(set) var state: State = .idle

    private let photoLibraryService: PhotoLibraryService
    private let embeddingService: VisionEmbeddingService
    private let store: SQLiteEmbeddingStore

    init(
        photoLibraryService: PhotoLibraryService,
        embeddingService: VisionEmbeddingService,
        store: SQLiteEmbeddingStore
    ) {
        self.photoLibraryService = photoLibraryService
        self.embeddingService = embeddingService
        self.store = store
    }

    func index(scope: IndexingScope = .recentOneYear()) async {
        let assets = photoLibraryService.fetchAssets(scope: scope)
        guard !assets.isEmpty else {
            state = .completed(indexed: 0, skipped: 0)
            return
        }

        var indexed = 0
        var skipped = 0

        state = .running(progress: 0, processed: 0, total: assets.count)

        for (idx, asset) in assets.enumerated() {
            do {
                let image = try await photoLibraryService.thumbnail(
                    for: asset.localIdentifier,
                    targetSize: CGSize(width: 512, height: 512)
                )
                let vector = try embeddingService.makeEmbedding(from: image)
                try await store.upsert(
                    EmbeddingRecord(assetId: asset.id, vector: vector)
                )
                indexed += 1
            } catch {
                skipped += 1
            }

            let processed = idx + 1
            let progress = Double(processed) / Double(assets.count)
            state = .running(progress: progress, processed: processed, total: assets.count)
        }

        state = .completed(indexed: indexed, skipped: skipped)
    }
}
#endif
