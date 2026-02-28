#if os(iOS)
import Foundation
import Photos
import UIKit
import GyeolCore

enum PhotoLibraryError: LocalizedError {
    case missingAsset
    case failedToLoadImage

    var errorDescription: String? {
        switch self {
        case .missingAsset:
            return "선택한 사진을 찾을 수 없어요."
        case .failedToLoadImage:
            return "이미지를 불러오지 못했어요."
        }
    }
}

@MainActor
final class PhotoLibraryService {
    func currentAuthorizationStatus() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestAuthorization() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                continuation.resume(returning: status)
            }
        }
    }

    func fetchAssets(scope: IndexingScope, referenceDate: Date = Date()) -> [PhotoAsset] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.includeHiddenAssets = false

        let result = PHAsset.fetchAssets(with: .image, options: options)

        var assets: [PhotoAsset] = []
        assets.reserveCapacity(result.count)

        result.enumerateObjects { asset, _, _ in
            let id = asset.localIdentifier
            assets.append(
                PhotoAsset(
                    id: id,
                    localIdentifier: id,
                    creationDate: asset.creationDate
                )
            )
        }

        return scope.filter(assets, referenceDate: referenceDate)
    }

    func thumbnail(for localIdentifier: String, targetSize: CGSize = CGSize(width: 360, height: 360)) async throws -> UIImage {
        let asset = try loadAsset(localIdentifier: localIdentifier)
        return try await requestImage(for: asset, targetSize: targetSize, mode: .aspectFill)
    }

    func fullImage(for localIdentifier: String) async throws -> UIImage {
        let asset = try loadAsset(localIdentifier: localIdentifier)
        return try await requestImage(
            for: asset,
            targetSize: PHImageManagerMaximumSize,
            mode: .default
        )
    }

    private func loadAsset(localIdentifier: String) throws -> PHAsset {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = result.firstObject else {
            throw PhotoLibraryError.missingAsset
        }
        return asset
    }

    private func requestImage(
        for asset: PHAsset,
        targetSize: CGSize,
        mode: PHImageContentMode
    ) async throws -> UIImage {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false

        return try await withCheckedThrowingContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: mode,
                options: options
            ) { image, info in
                if let cancelled = info?[PHImageCancelledKey] as? Bool, cancelled {
                    continuation.resume(throwing: PhotoLibraryError.failedToLoadImage)
                    return
                }

                if let _ = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: PhotoLibraryError.failedToLoadImage)
                    return
                }

                guard let image else {
                    continuation.resume(throwing: PhotoLibraryError.failedToLoadImage)
                    return
                }

                continuation.resume(returning: image)
            }
        }
    }
}
#endif
