import AppIntents
import SwiftUI

/// App Intent invoked when the widget button is tapped.
/// It reads the shared App Group UserDefaults for the server URL and paired token,
/// then POSTs to the backend relay server.
struct VibrateIntent: AppIntent {
    static var title: LocalizedStringResource = "Vibrate Paired Phone"
    static var description = IntentDescription("Sends a haptic buzz to the paired device.")

    // Intents must be instantiable without arguments for widget buttons.
    init() {}

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let defaults = UserDefaults(suiteName: "group.com.yourteam.vibrationwidget")
        let serverURL    = defaults?.string(forKey: "serverURL") ?? ""
        let pairedToken  = defaults?.string(forKey: "pairedDeviceToken") ?? ""

        guard !serverURL.isEmpty, !pairedToken.isEmpty else {
            return .result(dialog: "Setup required — open the app to pair devices.")
        }

        guard let url = URL(string: "\(serverURL)/vibrate") else {
            return .result(dialog: "Invalid server URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: String] = ["targetToken": pairedToken]
        request.httpBody = try JSONEncoder().encode(body)

        let (_, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            return .result(dialog: "Server error \(http.statusCode).")
        }

        return .result(dialog: "Buzz sent!")
    }
}
