import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class SupportPurchaseStore {
    static let productID = "io.tmkch.yohaku.removeads"

    private(set) var product: Product?
    private(set) var hasRemovedAds = false
    private(set) var entitlementCheckCompleted = false
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    var displayPrice: String? {
        if let displayPrice = product?.displayPrice {
            return displayPrice
        }
        // UI tests launch outside the app scheme's StoreKit session. Mirror
        // the local Yohaku.storekit price only for generated review images.
        return LaunchOptions.isScreenshotMode ? "¥400" : nil
    }

    @ObservationIgnored
    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = observeTransactions()
        Task {
            await refreshEntitlements()
            // Nobody asked to buy anything yet. Being offline at launch only
            // means no price is shown; `purchase()` asks again and reports.
            try? await loadProduct()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func purchase() async {
        await perform {
            if product == nil {
                try await loadProduct()
            }
            guard let product else { throw Product.PurchaseError.productUnavailable }

            switch try await product.purchase() {
            case .success(let verification):
                let transaction = try verification.payloadValue
                await transaction.finish()
                await refreshEntitlements()
            case .pending, .userCancelled:
                break
            @unknown default:
                break
            }
        }
    }

    func restore() async {
        await perform {
            try await AppStore.sync()
            await refreshEntitlements()
        }
    }

    func clearError() {
        errorMessage = nil
    }

    /// Runs something the person asked for: shows progress, and reports any
    /// failure except their own decision to back out.
    private func perform(_ operation: () async throws -> Void) async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await operation()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadProduct() async throws {
        product = try await Product.products(for: [Self.productID]).first
    }

    private func refreshEntitlements() async {
        var isEntitled = false
        for await entitlement in Transaction.currentEntitlements {
            guard let transaction = try? entitlement.payloadValue else { continue }
            if transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                isEntitled = true
            }
        }
        hasRemovedAds = isEntitled
        entitlementCheckCompleted = true
    }

    private func observeTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await update in Transaction.updates {
                guard let self,
                      let transaction = try? update.payloadValue else { continue }
                await transaction.finish()
                await self.refreshEntitlements()
            }
        }
    }
}
