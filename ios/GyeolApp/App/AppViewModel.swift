#if os(iOS)
import Foundation
import Photos
import GyeolCore

@MainActor
final class AppViewModel: ObservableObject {
    enum LaunchState: Equatable {
        case checkingPermission
        case permissionNeeded
        case ready
    }

    @Published private(set) var launchState: LaunchState = .checkingPermission
    @Published var errorMessage: String?

    let recommendationViewModel: RecommendationViewModel
    let indexingService: IndexingService

    private let photoLibraryService: PhotoLibraryService
    private var hasPreparedMainFlow = false

    init() {
        let photoService = PhotoLibraryService()
        self.photoLibraryService = photoService

        let dbURL = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appending(path: "gyeol_embeddings.sqlite")

        let store: SQLiteEmbeddingStore
        do {
            store = try SQLiteEmbeddingStore(databaseURL: dbURL)
        } catch {
            fatalError("Failed to initialize embedding store: \(error)")
        }

        self.indexingService = IndexingService(
            photoLibraryService: photoService,
            embeddingService: VisionEmbeddingService(),
            store: store
        )
        self.recommendationViewModel = RecommendationViewModel(
            photoLibraryService: photoService,
            store: store
        )
    }

    func bootstrap(forcePrompt: Bool = false) async {
        let current = photoLibraryService.currentAuthorizationStatus()
        let status: PHAuthorizationStatus

        if forcePrompt || current == .notDetermined {
            status = await photoLibraryService.requestAuthorization()
        } else {
            status = current
        }

        switch status {
        case .authorized, .limited:
            launchState = .ready
            await prepareMainFlowIfNeeded()
        case .denied, .restricted, .notDetermined:
            launchState = .permissionNeeded
        @unknown default:
            launchState = .permissionNeeded
        }
    }

    func prepareMainFlowIfNeeded() async {
        guard !hasPreparedMainFlow else { return }
        hasPreparedMainFlow = true

        await recommendationViewModel.reloadAssets(scope: .recentOneYear())

        await indexingService.index(scope: .recentOneYear())
        await recommendationViewModel.reloadAssets(scope: .recentOneYear())
    }
}
#endif
