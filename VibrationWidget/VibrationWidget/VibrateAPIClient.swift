import Foundation

/// Sends a vibration trigger to the backend, which relays it to the paired device via APNs.
enum VibrateAPIClient {

    enum APIError: LocalizedError {
        case invalidURL
        case missingConfiguration
        case serverError(Int)
        case networkError(Error)

        var errorDescription: String? {
            switch self {
            case .invalidURL:           return "Invalid server URL."
            case .missingConfiguration: return "Server URL or paired device token not configured."
            case .serverError(let c):   return "Server returned HTTP \(c)."
            case .networkError(let e):  return e.localizedDescription
            }
        }
    }

    // MARK: - Send vibrate

    /// POST /vibrate with JSON body { "targetToken": "<APNs token>" }
    @discardableResult
    static func sendVibrate() async throws -> Bool {
        let store = DeviceTokenStore.shared
        guard !store.serverURL.isEmpty, let paired = store.pairedDeviceToken, !paired.isEmpty else {
            throw APIError.missingConfiguration
        }

        guard let url = URL(string: "\(store.serverURL)/vibrate") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = ["targetToken": paired]
        request.httpBody = try JSONEncoder().encode(body)

        let (_, response): (Data, URLResponse)
        do {
            (_, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.serverError(http.statusCode)
        }

        return true
    }

    // MARK: - Register device

    /// POST /register with JSON body { "token": "<local APNs token>" }
    static func registerDevice(token: String, serverURL: String) async throws {
        guard let url = URL(string: "\(serverURL)/register") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = ["token": token]
        request.httpBody = try JSONEncoder().encode(body)

        let (_, response): (Data, URLResponse)
        do {
            (_, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.serverError(http.statusCode)
        }
    }
}
