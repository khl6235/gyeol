#if os(iOS)
import SwiftUI
import GyeolCore

struct SeedSelectionView: View {
    @ObservedObject var viewModel: RecommendationViewModel
    @ObservedObject var indexingService: IndexingService

    @State private var showRecommendations = false

    private let columns = [
        GridItem(.flexible(minimum: 90), spacing: 8),
        GridItem(.flexible(minimum: 90), spacing: 8),
        GridItem(.flexible(minimum: 90), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                indexingBanner

                if viewModel.assets.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(viewModel.assets, id: \.id) { asset in
                                Button {
                                    Task {
                                        await viewModel.selectSeed(asset)
                                        showRecommendations = true
                                    }
                                } label: {
                                    LibraryThumbnailView(viewModel: viewModel, asset: asset)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                    }
                    .refreshable {
                        await reloadLibrary()
                    }
                }
            }
            .navigationTitle("기준 사진 선택")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $showRecommendations) {
                RecommendationView(viewModel: viewModel)
            }
            .task {
                if viewModel.assets.isEmpty {
                    await viewModel.reloadAssets(scope: .recentOneYear())
                }
            }
            .background(GyeolTheme.background)
        }
    }

    @ViewBuilder
    private var indexingBanner: some View {
        switch indexingService.state {
        case .idle:
            EmptyView()

        case .running(let progress, let processed, let total):
            VStack(alignment: .leading, spacing: 6) {
                Text("사진 분석 중")
                    .font(.subheadline.bold())
                    .foregroundStyle(GyeolTheme.textPrimary)
                ProgressView(value: progress)
                    .tint(GyeolTheme.accent)
                Text("\(processed)/\(total)")
                    .font(.caption)
                    .foregroundStyle(GyeolTheme.textSecondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GyeolTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 16)

        case .completed(let indexed, let skipped):
            Text("인덱싱 완료: \(indexed)장 저장, \(skipped)장 건너뜀")
                .font(.caption)
                .foregroundStyle(GyeolTheme.textSecondary)
                .padding(.horizontal, 16)

        case .failed(let message):
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
                .padding(.horizontal, 16)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Spacer()
            Text("표시할 사진이 없어요")
                .font(.headline)
                .foregroundStyle(GyeolTheme.textPrimary)
            Text("사진 앱에서 이미지를 추가한 뒤\n아래 버튼으로 다시 불러와 주세요.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(GyeolTheme.textSecondary)
            Button {
                Task {
                    await reloadLibrary()
                }
            } label: {
                Text("사진 다시 불러오기")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(GyeolTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .tint(GyeolTheme.textPrimary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
    }

    private func reloadLibrary() async {
        await indexingService.index(scope: .recentOneYear())
        await viewModel.reloadAssets(scope: .recentOneYear())
    }
}

struct LibraryThumbnailView: View {
    @ObservedObject var viewModel: RecommendationViewModel
    let asset: PhotoAsset

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(GyeolTheme.surface)
                .aspectRatio(1, contentMode: .fit)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                ProgressView()
                    .tint(GyeolTheme.accent)
            }
        }
        .task(id: asset.id) {
            do {
                image = try await viewModel.thumbnail(for: asset)
            } catch {
                image = nil
            }
        }
    }
}
#endif
