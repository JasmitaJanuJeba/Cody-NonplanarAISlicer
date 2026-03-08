import Foundation
import Combine

/// Singleton that persists the local APNs token and the paired device's token.
/// Values are stored in both standard UserDefaults AND the shared App Group
/// so the widget extension can read them without launching the main app.
final class DeviceTokenStore: ObservableObject {
    static let shared = DeviceTokenStore()

    // MARK: - Keys

    private let localTokenKey   = "localDeviceToken"
    private let pairedTokenKey  = "pairedDeviceToken"
    private let serverURLKey    = "serverURL"
    private let partnerNameKey  = "partnerName"

    /// App Group identifier — must match the entitlement in both targets.
    private let appGroupID = "group.com.yourteam.vibrationwidget"

    // MARK: - Published Properties

    @Published var deviceToken: String? {
        didSet {
            write(deviceToken, forKey: localTokenKey)
        }
    }

    @Published var pairedDeviceToken: String? {
        didSet {
            write(pairedDeviceToken, forKey: pairedTokenKey)
        }
    }

    /// Base URL of the relay backend, e.g. "https://your-server.com"
    @Published var serverURL: String {
        didSet {
            write(serverURL, forKey: serverURLKey)
        }
    }

    /// Display name for the partner shown in the widget.
    @Published var partnerName: String {
        didSet {
            write(partnerName, forKey: partnerNameKey)
        }
    }

    // MARK: - Init

    private init() {
        // Prefer App Group defaults; fall back to standard defaults for migration.
        let defaults = UserDefaults(suiteName: "group.com.yourteam.vibrationwidget")
            ?? UserDefaults.standard

        deviceToken       = defaults.string(forKey: localTokenKey)
        pairedDeviceToken = defaults.string(forKey: pairedTokenKey)
        serverURL         = defaults.string(forKey: serverURLKey) ?? ""
        partnerName       = defaults.string(forKey: partnerNameKey) ?? "Partner"
    }

    // MARK: - Helpers

    private func write(_ value: String?, forKey key: String) {
        let defaults = UserDefaults(suiteName: appGroupID) ?? UserDefaults.standard
        defaults.set(value, forKey: key)
    }

    private func write(_ value: String, forKey key: String) {
        let defaults = UserDefaults(suiteName: appGroupID) ?? UserDefaults.standard
        defaults.set(value, forKey: key)
    }
}
