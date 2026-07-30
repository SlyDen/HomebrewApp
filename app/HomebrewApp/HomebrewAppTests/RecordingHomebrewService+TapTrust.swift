import Foundation
@testable import HomebrewApp

extension RecordingHomebrewService {
    func trustTap(name: String, disablesTapTrustChecks: Bool) async throws {
        recordedOperations.append(.trustTap(name))
        recordedTrustCheckSettings.append(disablesTapTrustChecks)
        updateTap(named: name, isTrusted: true)
    }

    func untrustTap(name: String, disablesTapTrustChecks: Bool) async throws {
        recordedOperations.append(.untrustTap(name))
        recordedTrustCheckSettings.append(disablesTapTrustChecks)
        updateTap(named: name, isTrusted: false)
    }

    private func updateTap(named name: String, isTrusted: Bool) {
        guard let index = installedTapsResult.firstIndex(where: { $0.name == name }) else { return }
        let tap = installedTapsResult[index]
        installedTapsResult[index] = HomebrewTap(
            name: tap.name,
            isInstalled: tap.isInstalled,
            isOfficial: tap.isOfficial,
            isTrusted: isTrusted,
            formulaNames: tap.formulaNames,
            caskTokens: tap.caskTokens,
            remote: tap.remote
        )
    }
}
