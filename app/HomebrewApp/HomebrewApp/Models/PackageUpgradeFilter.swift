/// The latest upgrade can be viewed as a whole or narrowed to one outcome.
enum PackageUpgradeFilter: Hashable {
    case allPackages
    case allResults
    case status(PackageUpgradeStatus)

    func includes(_ result: PackageUpgradeResult?) -> Bool {
        switch self {
        case .allPackages: true
        case .allResults: result != nil
        case .status(let status): result?.status == status
        }
    }
}
