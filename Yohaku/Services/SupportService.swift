import Foundation
import Observation
import UIKit

enum SupportAPIConfiguration {
    /// The versioned path, the one the other apps use. `/api/support` stays
    /// served for builds already in people's hands.
    static let endpoint = URL(string: "https://api.tmkch.io/api/v1/support")!
    /// What the shared support API reads `clientKey` from.
    static let clientHeader = "X-Support-Client"

    /// The key the shared support API checks once `SUPPORT_CLIENT_KEY` is set
    /// there, the same one every app posting to it carries. Not a credential:
    /// it ships in the binary. It keeps anything merely claiming
    /// `source: "yohaku-ios"` off the route. Injected from the build setting
    /// `YOHAKU_SUPPORT_CLIENT_KEY`; nil when a build has none, and then no
    /// header is sent at all.
    static var clientKey: String? {
        let value = (Bundle.main.object(forInfoDictionaryKey: "YohakuSupportClientKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value, !value.isEmpty, !value.hasPrefix("$(") else { return nil }
        return value
    }
}

enum SupportCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case question
    case bug
    case feature
    case other

    var id: String { rawValue }

    var localizationKey: String {
        switch self {
        case .question: "support.category.question"
        case .bug: "support.category.bug"
        case .feature: "support.category.feature"
        case .other: "support.category.other"
        }
    }

    /// Whether picking this category is itself a request for an answer. Those
    /// ask for an address up front; the rest never ask unless the person says
    /// they want a reply.
    var impliesReply: Bool {
        switch self {
        case .question: true
        case .bug, .feature, .other: false
        }
    }
}

struct SupportRequest: Codable, Sendable {
    let requestId: UUID
    let clientId: UUID
    let source: String
    let app: String
    let category: SupportCategory
    let name: String
    let email: String
    let message: String
    let appVersion: String
    let buildNumber: String
    let osVersion: String
    let locale: String
    let submittedAt: Date
    let website: String
}

struct SupportResponse: Codable, Equatable, Sendable {
    let requestId: UUID

    private enum CodingKeys: String, CodingKey {
        case requestId
        case receiptId
        case id
        case data
    }

    private struct NestedResponse: Decodable {
        let requestId: UUID?
        let receiptId: UUID?
        let id: UUID?
    }

    init(requestId: UUID) {
        self.requestId = requestId
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let requestId = try container.decodeIfPresent(UUID.self, forKey: .requestId) {
            self.requestId = requestId
        } else if let receiptId = try container.decodeIfPresent(UUID.self, forKey: .receiptId) {
            self.requestId = receiptId
        } else if let id = try container.decodeIfPresent(UUID.self, forKey: .id) {
            self.requestId = id
        } else if let data = try container.decodeIfPresent(NestedResponse.self, forKey: .data),
                  let nestedID = data.requestId ?? data.receiptId ?? data.id {
            self.requestId = nestedID
        } else {
            throw DecodingError.keyNotFound(
                CodingKeys.requestId,
                .init(codingPath: decoder.codingPath, debugDescription: "A request or receipt ID is required.")
            )
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(requestId, forKey: .requestId)
    }
}

enum SupportAPIError: LocalizedError, Equatable, Sendable {
    case invalidRequest
    case rateLimited
    case deliveryFailed
    case serverError
    case networkUnavailable
    case timedOut
    case invalidResponse

    var errorDescription: String? {
        let key: String
        switch self {
        case .invalidRequest: key = "support.error.invalid_request"
        case .rateLimited: key = "support.error.rate_limited"
        case .deliveryFailed: key = "support.error.delivery_failed"
        case .serverError: key = "support.error.server"
        case .networkUnavailable: key = "support.error.network"
        case .timedOut: key = "support.error.timed_out"
        case .invalidResponse: key = "support.error.invalid_response"
        }
        return NSLocalizedString(key, comment: "")
    }
}

protocol SupportAPIClientProtocol: Sendable {
    func submit(_ request: SupportRequest) async throws -> SupportResponse
}

struct SupportAPIClient: SupportAPIClientProtocol {
    private let session: URLSession
    private let clientKey: String?

    init(session: URLSession = .shared, clientKey: String? = SupportAPIConfiguration.clientKey) {
        self.session = session
        self.clientKey = clientKey
    }

    /// The request as it leaves the device. Separate from `submit` so what is
    /// sent — path, headers, body — can be checked without a network.
    func urlRequest(for request: SupportRequest) throws -> URLRequest {
        var urlRequest = URLRequest(url: SupportAPIConfiguration.endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 20
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        if let clientKey {
            urlRequest.setValue(clientKey, forHTTPHeaderField: SupportAPIConfiguration.clientHeader)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let body = try? encoder.encode(request) else {
            throw SupportAPIError.invalidRequest
        }
        urlRequest.httpBody = body
        return urlRequest
    }

    func submit(_ request: SupportRequest) async throws -> SupportResponse {
        let urlRequest = try urlRequest(for: request)

        do {
            let (data, response) = try await session.data(for: urlRequest)
            guard let response = response as? HTTPURLResponse else {
                throw SupportAPIError.invalidResponse
            }
            guard (200..<300).contains(response.statusCode) else {
                throw Self.apiError(statusCode: response.statusCode, data: data)
            }

            if let response = try? JSONDecoder().decode(SupportResponse.self, from: data) {
                return response
            }
            if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               object["ok"] as? Bool == true || object["success"] as? Bool == true {
                return SupportResponse(requestId: request.requestId)
            }
            throw SupportAPIError.invalidResponse
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as SupportAPIError {
            throw error
        } catch let error as URLError {
            throw error.code == .timedOut ? SupportAPIError.timedOut : .networkUnavailable
        } catch {
            throw SupportAPIError.networkUnavailable
        }
    }

    private struct ErrorEnvelope: Decodable {
        let code: String?
    }

    private static func apiError(statusCode: Int, data: Data) -> SupportAPIError {
        let code = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).code)?
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")

        switch code {
        case "invalid_request", "validation_error": return .invalidRequest
        case "rate_limited", "too_many_requests": return .rateLimited
        case "delivery_failed", "email_delivery_failed": return .deliveryFailed
        default:
            switch statusCode {
            case 400, 422: return .invalidRequest
            case 429: return .rateLimited
            case 502: return .deliveryFailed
            case 500...599: return .serverError
            default: return .invalidResponse
            }
        }
    }
}

private struct SupportClientIDStore {
    static let key = "supportClientId"

    func clientID() -> UUID {
        if let value = UserDefaults.standard.string(forKey: Self.key),
           let id = UUID(uuidString: value) {
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: Self.key)
        return id
    }
}

@MainActor
@Observable
final class SupportViewModel {
    enum SubmissionState: Equatable {
        case idle
        case submitting
        case success(SupportResponse)
        case failure(SupportAPIError)
    }

    var category: SupportCategory = .question
    var name = ""
    var subject = ""
    var email = ""
    var message = ""

    /// Off by default: an address is not collected from someone who never asked
    /// to hear back.
    var wantsReply = false

    private(set) var state: SubmissionState = .idle

    private let apiClient: any SupportAPIClientProtocol
    private let clientIDStore = SupportClientIDStore()
    private var requestId = UUID()

    init(apiClient: any SupportAPIClientProtocol = SupportAPIClient()) {
        self.apiClient = apiClient
    }

    var isSubmitting: Bool { state == .submitting }

    var isEmailValid: Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let emailParts = trimmedEmail.split(separator: "@", omittingEmptySubsequences: false)
        return emailParts.count == 2 &&
            !emailParts[0].isEmpty &&
            emailParts[1].contains(".") &&
            !trimmedEmail.contains(where: \.isWhitespace)
    }

    /// Whether an address has to be filled in before sending. There is no third
    /// "optional address" state: it is either required or not asked for.
    var requiresEmail: Bool { category.impliesReply || wantsReply }

    /// The toggle is pointless where the category already implies a reply.
    var showsReplyToggle: Bool { !category.impliesReply }

    /// What actually leaves the device. Anything typed before the toggle went
    /// back off stays in the form but is not sent.
    var outgoingEmail: String {
        guard requiresEmail else { return "" }
        return email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The API has no subject field, so the subject travels at the top of the
    /// message and counts toward the message's limit.
    var outgoingMessage: String {
        let prefix = NSLocalizedString("support.subject_prefix", comment: "")
        let trimmedSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(prefix): \(trimmedSubject)\n\n\(trimmedMessage)"
    }

    /// Lengths are measured in UTF-16 units because that is how the API counts
    /// them; an emoji is one `Character` here and two or more units there.
    var canSubmit: Bool {
        let trimmedSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return (!requiresEmail || isEmailValid) &&
            name.utf16.count <= 100 &&
            !trimmedSubject.isEmpty &&
            trimmedSubject.count <= 200 &&
            trimmedMessage.count >= 10 &&
            outgoingMessage.utf16.count <= 5000 &&
            !isSubmitting
    }

    func submit() async {
        guard canSubmit else { return }
        state = .submitting

        let request = SupportRequest(
            requestId: requestId,
            clientId: clientIDStore.clientID(),
            source: "yohaku-ios",
            app: "yohaku",
            category: category,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: outgoingEmail,
            message: outgoingMessage,
            appVersion: AppInfo.version,
            buildNumber: AppInfo.build,
            osVersion: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)",
            locale: Self.apiLocale(.current),
            submittedAt: Date(),
            website: ""
        )

        do {
            state = .success(try await apiClient.submit(request))
        } catch is CancellationError {
            state = .idle
        } catch let error as SupportAPIError {
            state = .failure(error)
        } catch {
            state = .failure(.networkUnavailable)
        }
    }

    /// Language and region only. A non-default calendar or region is appended to
    /// the identifier as `@calendar=…;rg=…`, which overruns the 30 characters
    /// the API accepts and would have the whole inquiry rejected.
    static func apiLocale(_ locale: Locale) -> String {
        String(locale.identifier.prefix { $0 != "@" })
    }

    func startNewInquiry() {
        category = .question
        name = ""
        subject = ""
        email = ""
        message = ""
        wantsReply = false
        requestId = UUID()
        state = .idle
    }
}
