import GoogleMobileAds
import SwiftUI

/// Keeps the banner lifecycle and its no-ad states consistent on every Yohaku
/// screen. A screen only declares whether something is covering it.
private struct YohakuBannerModifier: ViewModifier {
    @Environment(SupportPurchaseStore.self) private var purchaseStore
    @Environment(AdConsentManager.self) private var adConsentManager

    let isScreenEligible: Bool
    let isModalPresented: Bool

    @State private var isKeyboardVisible = false
    @State private var bannerLoadFailed = false
    @State private var consecutiveFailures = 0

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if shouldShowBanner {
                    // Yohaku is iPhone-only. Keep the standard 320x50 format so
                    // an ad never grows into a 90-150pt large adaptive banner and
                    // the app content remains the primary surface.
                    BannerAd(
                        unitID: AdConfiguration.bannerUnitID,
                        adSize: AdSizeBanner,
                        onLoaded: {
                            consecutiveFailures = 0
                            adConsentManager.recordBannerLoaded()
                        },
                        onFailed: { error in
                            adConsentManager.recordBannerFailure(error)
                            bannerLoadFailed = true
                            consecutiveFailures += 1
                        }
                    )
                    .frame(width: AdSizeBanner.size.width, height: AdSizeBanner.size.height)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
                    .background(Color(.systemBackground))
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
            // A transient network/no-fill failure must not permanently remove
            // the ad from the tab. The banner stays collapsed for a while, then
            // a fresh one is requested. Tied to the view so that leaving the
            // tab mid-wait restarts the wait instead of losing the retry.
            .task(id: consecutiveFailures) {
                guard bannerLoadFailed else { return }
                try? await Task.sleep(for: AdDisplayPolicy.retryDelay(afterFailures: consecutiveFailures))
                guard !Task.isCancelled else { return }
                bannerLoadFailed = false
            }
    }

    private var shouldShowBanner: Bool {
        AdDisplayPolicy.shouldShowBanner(for: .init(
            entitlementCheckCompleted: purchaseStore.entitlementCheckCompleted,
            hasRemovedAds: purchaseStore.hasRemovedAds,
            consentCheckCompleted: adConsentManager.consentCheckCompleted,
            canRequestAds: adConsentManager.canRequestAds,
            mobileAdsInitialized: adConsentManager.mobileAdsInitialized,
            isScreenEligible: isScreenEligible,
            isKeyboardVisible: isKeyboardVisible,
            isModalPresented: isModalPresented,
            bannerLoadFailed: bannerLoadFailed
        ))
    }
}

extension View {
    func yohakuBanner(
        isScreenEligible: Bool = true,
        isModalPresented: Bool = false
    ) -> some View {
        modifier(
            YohakuBannerModifier(
                isScreenEligible: isScreenEligible,
                isModalPresented: isModalPresented
            )
        )
    }
}

private struct BannerAd: UIViewRepresentable {
    let unitID: String
    let adSize: AdSize
    let onLoaded: () -> Void
    let onFailed: (Error) -> Void

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = unitID
        banner.delegate = context.coordinator
        banner.load(Request())
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onLoaded: onLoaded, onFailed: onFailed)
    }

    @MainActor
    final class Coordinator: NSObject, BannerViewDelegate {
        private let onLoaded: () -> Void
        private let onFailed: (Error) -> Void

        init(onLoaded: @escaping () -> Void, onFailed: @escaping (Error) -> Void) {
            self.onLoaded = onLoaded
            self.onFailed = onFailed
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            onLoaded()
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            onFailed(error)
        }

        func bannerViewDidRecordClick(_ bannerView: BannerView) {
            AdConfiguration.log.notice("Banner clicked.")
        }
    }
}
