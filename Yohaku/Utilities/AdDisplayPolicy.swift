import Foundation

/// The deliberately strict conditions under which Yohaku may reserve space for
/// an ad. Keeping this separate makes the no-ad states easy to test.
struct AdDisplayState {
    let entitlementCheckCompleted: Bool
    let hasRemovedAds: Bool
    let consentCheckCompleted: Bool
    let canRequestAds: Bool
    let mobileAdsInitialized: Bool
    let isScreenEligible: Bool
    let isKeyboardVisible: Bool
    let isModalPresented: Bool
    let bannerLoadFailed: Bool
}

enum AdDisplayPolicy {
    static func shouldShowBanner(for state: AdDisplayState) -> Bool {
        state.entitlementCheckCompleted &&
            !state.hasRemovedAds &&
            state.consentCheckCompleted &&
            state.canRequestAds &&
            state.mobileAdsInitialized &&
            state.isScreenEligible &&
            !state.isKeyboardVisible &&
            !state.isModalPresented &&
            !state.bannerLoadFailed
    }

    /// 30 seconds, doubling up to five minutes. Asking again every few seconds
    /// while offline or unfilled drains the battery and reads as invalid traffic.
    static func retryDelay(afterFailures failures: Int) -> Duration {
        let doublings = min(max(failures - 1, 0), 4)
        return .seconds(min(30 << doublings, 300))
    }
}
