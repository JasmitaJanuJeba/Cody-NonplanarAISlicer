import SwiftUI

/// Settings sheet: configure the backend URL and the paired device's APNs token.
struct PairingView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = DeviceTokenStore.shared

    @State private var serverURLDraft     = ""
    @State private var pairedTokenDraft   = ""
    @State private var showCopied         = false
    @State private var registerStatus: String?
    @State private var isRegistering      = false

    var body: some View {
        NavigationStack {
            Form {
                // My device token
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your APNs Token")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let token = store.deviceToken {
                            Text(token)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .lineLimit(3)
                        } else {
                            Text("Not yet registered — open the app while connected to the internet.")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    Button {
                        UIPasteboard.general.string = store.deviceToken
                        withAnimation { showCopied = true }
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            withAnimation { showCopied = false }
                        }
                    } label: {
                        Label(showCopied ? "Copied!" : "Copy Token", systemImage: showCopied ? "checkmark" : "doc.on.doc")
                    }
                    .disabled(store.deviceToken == nil)
                } header: {
                    Text("My Device")
                } footer: {
                    Text("Share this token with the person you want to pair with.")
                }

                // Backend server URL
                Section {
                    TextField("https://your-server.com", text: $serverURLDraft)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Relay Server URL")
                } footer: {
                    Text("The Node.js backend that forwards vibration requests via APNs.")
                }

                // Paired device token
                Section {
                    TextField("Paste partner's APNs token here", text: $pairedTokenDraft, axis: .vertical)
                        .font(.system(.body, design: .monospaced))
                        .lineLimit(3...6)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Partner's Token")
                } footer: {
                    Text("Ask your partner to copy their token from this same screen and send it to you.")
                }

                // Register & Save
                Section {
                    Button {
                        Task { await saveAndRegister() }
                    } label: {
                        HStack {
                            if isRegistering { ProgressView() }
                            Text(isRegistering ? "Registering…" : "Save & Register")
                        }
                    }
                    .disabled(serverURLDraft.isEmpty || isRegistering)

                    if let status = registerStatus {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(status.hasPrefix("✓") ? .green : .red)
                    }
                }
            }
            .navigationTitle("Pairing Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                serverURLDraft   = store.serverURL
                pairedTokenDraft = store.pairedDeviceToken ?? ""
            }
        }
    }

    // MARK: - Actions

    private func saveAndRegister() async {
        isRegistering = true
        registerStatus = nil

        // Persist locally
        store.serverURL         = serverURLDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        store.pairedDeviceToken = pairedTokenDraft.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty

        // Register our own token with the server
        if let localToken = store.deviceToken {
            do {
                try await VibrateAPIClient.registerDevice(token: localToken, serverURL: store.serverURL)
                registerStatus = "✓ Registered with server."
            } catch {
                registerStatus = "⚠ Registration failed: \(error.localizedDescription)"
            }
        } else {
            registerStatus = "⚠ No local APNs token yet. Try again after enabling notifications."
        }

        isRegistering = false
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

#Preview {
    PairingView()
}
