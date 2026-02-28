#if os(iOS)
import SwiftUI

@main
struct GyeolApp: App {
    @StateObject private var appViewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appViewModel)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        Group {
            switch appViewModel.launchState {
            case .checkingPermission:
                ProgressView("결 준비 중")
                    .task {
                        await appViewModel.bootstrap()
                    }

            case .permissionNeeded:
                OnboardingView {
                    Task {
                        await appViewModel.bootstrap(forcePrompt: true)
                    }
                }

            case .ready:
                SeedSelectionView(
                    viewModel: appViewModel.recommendationViewModel,
                    indexingService: appViewModel.indexingService
                )
            }
        }
        .background(GyeolTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}
#endif
