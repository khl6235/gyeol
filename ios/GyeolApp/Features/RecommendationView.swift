#if os(iOS)
import SwiftUI
import GyeolCore

struct RecommendationView: View {
    @ObservedObject var viewModel: RecommendationViewModel

    @State private var selectedAssetIds: Set<String> = []
    @State private var shareItems: [Any] = []
    @State private var showShareSheet = false
    @State private var isPreparingShare = false

    private let columns = [
        GridItem(.flexible(minimum: 90), spacing: 8),
        GridItem(.flexible(minimum: 90), spacing: 8),
        GridItem(.flexible(minimum: 90), spacing: 8)
    ]

    var body: some View {
        VStack(spacing: 12) {
            seedHeader

            Button {
                Task {
                    await viewModel.refreshRecommendations()
                    selectedAssetIds = []
                }
            } label: {
                Text("Refresh")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(GyeolTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .tint(GyeolTheme.textPrimary)
            .padding(.horizontal, 16)

            HStack {
                Text("추천 \(viewModel.recommendations.count)장")
                    .font(.subheadline.bold())
                    .foregroundStyle(GyeolTheme.textPrimary)
                Spacer()
                Text("선택 \(selectedAssetIds.count)/10")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GyeolTheme.textSecondary)
            }
            .padding(.horizontal, 16)

            if viewModel.isLoadingRecommendations {
                ProgressView("비슷한 무드 찾는 중")
                    .tint(GyeolTheme.accent)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(viewModel.recommendations, id: \.id) { asset in
                        Button {
                            toggleSelection(for: asset.id)
                        } label: {
                            LibraryThumbnailView(viewModel: viewModel, asset: asset)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(
                                            selectedAssetIds.contains(asset.id) ? GyeolTheme.textPrimary : Color.clear,
                                            lineWidth: 2
                                        )
                                }
                                .overlay(alignment: .topTrailing) {
                                    Image(systemName: selectedAssetIds.contains(asset.id) ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 20))
                                        .foregroundStyle(selectedAssetIds.contains(asset.id) ? GyeolTheme.textPrimary : GyeolTheme.textSecondary)
                                        .padding(8)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("무드 추천")
        .navigationBarTitleDisplayMode(.inline)
        .background(GyeolTheme.background)
        .safeAreaInset(edge: .bottom) {
            shareBar
        }
        .onChange(of: viewModel.recommendations.map(\.id)) { ids in
            selectedAssetIds = selectedAssetIds.intersection(Set(ids))
        }
        .sheet(isPresented: $showShareSheet, onDismiss: {
            shareItems = []
        }) {
            if !shareItems.isEmpty {
                ShareSheet(items: shareItems)
            }
        }
    }

    @ViewBuilder
    private var seedHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let seed = viewModel.seedAsset {
                LibraryThumbnailView(viewModel: viewModel, asset: seed)
                    .frame(height: 170)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(GyeolTheme.surface)
                    .frame(height: 170)
                    .overlay {
                        Text("기준 사진 없음")
                            .font(.caption)
                            .foregroundStyle(GyeolTheme.textSecondary)
                    }
            }
        }
        .padding(.horizontal, 16)
    }

    private var shareBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("선택한 사진 공유")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(GyeolTheme.textPrimary)
                Text("최대 10장까지 한 번에 공유할 수 있어요")
                    .font(.caption2)
                    .foregroundStyle(GyeolTheme.textSecondary)
            }
            Spacer()
            Button {
                Task {
                    await shareSelectedImages()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(selectedAssetIds.isEmpty ? GyeolTheme.accent.opacity(0.35) : GyeolTheme.textPrimary)
                        .frame(width: 44, height: 44)
                    if isPreparingShare {
                        ProgressView()
                            .tint(GyeolTheme.background)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(GyeolTheme.background)
                    }
                }
            }
            .disabled(selectedAssetIds.isEmpty || isPreparingShare)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(GyeolTheme.surface)
    }

    private func toggleSelection(for assetId: String) {
        if selectedAssetIds.contains(assetId) {
            selectedAssetIds.remove(assetId)
            return
        }

        guard selectedAssetIds.count < 10 else {
            viewModel.errorMessage = "최대 10장까지 선택할 수 있어요."
            return
        }

        selectedAssetIds.insert(assetId)
    }

    private func shareSelectedImages() async {
        guard !selectedAssetIds.isEmpty else { return }

        isPreparingShare = true
        defer { isPreparingShare = false }

        do {
            let selectedInOrder = viewModel.recommendations.filter { selectedAssetIds.contains($0.id) }
            var images: [UIImage] = []
            images.reserveCapacity(selectedInOrder.count)

            for asset in selectedInOrder {
                let image = try await viewModel.fullImage(for: asset)
                images.append(image)
            }

            guard !images.isEmpty else { return }
            shareItems = images
            showShareSheet = true
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }
}
#endif
