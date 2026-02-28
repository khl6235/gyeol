import Foundation

public enum IndexingScope: Sendable {
    case recentOneYear(includeUndated: Bool = true)
    case allPhotos(includeUndated: Bool = true)

    public func filter(_ assets: [PhotoAsset], referenceDate: Date = Date()) -> [PhotoAsset] {
        switch self {
        case .allPhotos(let includeUndated):
            if includeUndated {
                return assets
            }
            return assets.filter { $0.creationDate != nil }

        case .recentOneYear(let includeUndated):
            let calendar = Calendar.current
            guard let threshold = calendar.date(byAdding: .year, value: -1, to: referenceDate) else {
                return assets
            }

            return assets.filter { asset in
                guard let createdAt = asset.creationDate else {
                    return includeUndated
                }
                return createdAt >= threshold
            }
        }
    }
}
