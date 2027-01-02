import Foundation
import StoreKit

enum AppInfo {
    private static var configuredSiteURL: URL {
        let configuredValue = Bundle.main.object(forInfoDictionaryKey: "YohakuSiteBaseURL") as? String
        return URL(string: configuredValue ?? "") ??
            URL(string: "https://yohaku.tmkch.io/")!
    }

    static let officialSiteURL = configuredSiteURL
    static let privacyPolicyURL = configuredSiteURL.appending(path: "privacy", directoryHint: .notDirectory)
    static let termsURL = configuredSiteURL.appending(path: "terms", directoryHint: .notDirectory)
    static let commercialTransactionsURL = configuredSiteURL.appending(
        path: "commercial-transactions",
        directoryHint: .notDirectory
    )
    static let supportEmail = "support@tmkch.io"
    static let supportEmailURL = URL(string: "mailto:support@tmkch.io?subject=Yohaku")!
    static let developerAppsURL = URL(string: "https://tmkch.io/apps")!
    static let developerName = "Tomokichi Studio"

    static let legalEnactedDate = DateComponents(
        calendar: .init(identifier: .gregorian),
        year: 2026,
        month: 7,
        day: 29
    ).date!
    static let legalLastUpdatedDate = DateComponents(
        calendar: .init(identifier: .gregorian),
        year: 2026,
        month: 8,
        day: 4
    ).date!

    static var appStoreID: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "YohakuAppStoreID") as? String,
              !value.isEmpty,
              value != "0000000000" else {
            return nil
        }
        return value
    }
    static var appStoreProductURL: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)") }
    }
    static var appStoreReviewURL: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)?action=write-review") }
    }

    /// TestFlight installs are signed for the sandbox. Diagnostics gated on this
    /// never reach an App Store customer.
    static func isTestFlightBuild() async -> Bool {
        #if DEBUG
        return true
        #else
        guard case .verified(let transaction) = try? await AppTransaction.shared else { return false }
        return transaction.environment == .sandbox
        #endif
    }

    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }
}
