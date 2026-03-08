import SwiftUI

struct ContentView: View {
    @StateObject private var store = DeviceTokenStore.shared
    @State private var showPairing = false
    @State private var isSending   = false
    @State private var feedbackMsg: String?
    @State private var feedbackIsError = false

    var isPaired: Bool { store.pairedDeviceToken != nil && !store.serverURL.isEmpty }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 64))
                        .foregroundStyle(.indigo)
                    Text("VibrationWidget")
                        .font(.largeTitle.bold())
                    Text("Send a haptic buzz to a paired phone.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Status card
                statusCard

                // Send button
                Button {
                    Task { await sendVibration() }
                } label: {
                    HStack(spacing: 10) {
                        if isSending {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "waveform.path")
                        }
                        Text(isSending ? "Sending…" : "Vibrate Their Phone")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isPaired ? Color.indigo : Color.gray.opacity(0.4))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(!isPaired || isSending)

                // Feedback
                if let msg = feedbackMsg {
                    HStack(spacing: 6) {
                        Image(systemName: feedbackIsError ? "xmark.circle.fill" : "checkmark.circle.fill")
                        Text(msg)
                            .font(.subheadline)
                    }
                    .foregroundStyle(feedbackIsError ? .red : .green)
                    .transition(.opacity.combined(with: .scale))
                }

                Spacer()

                // Widget hint
                Text("Add the VibrationWidget to your Home Screen to send buzzes without opening the app.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.horizontal, 24)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showPairing = true
                    } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showPairing) {
                PairingView()
            }
            .animation(.easeInOut, value: feedbackMsg)
        }
    }

    // MARK: - Status Card

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Connection Status", systemImage: "antenna.radiowaves.left.and.right")
                .font(.headline)

            Divider()

            statusRow(label: "My Token", value: store.deviceToken.map { shortToken($0) } ?? "Not registered")
            statusRow(label: "Server",   value: store.serverURL.isEmpty ? "Not set" : store.serverURL)
            statusRow(label: "Paired",   value: store.pairedDeviceToken.map { shortToken($0) } ?? "No paired device",
                      isGood: store.pairedDeviceToken != nil)
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func statusRow(label: String, value: String, isGood: Bool? = nil) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 90, alignment: .leading)
            Text(value)
                .font(.system(.body, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
            if let good = isGood {
                Spacer()
                Image(systemName: good ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundStyle(good ? .green : .red)
            }
        }
        .font(.subheadline)
    }

    // MARK: - Actions

    private func sendVibration() async {
        isSending = true
        feedbackMsg = nil
        do {
            try await VibrateAPIClient.sendVibrate()
            feedbackMsg = "Buzz sent!"
            feedbackIsError = false
        } catch {
            feedbackMsg = error.localizedDescription
            feedbackIsError = true
        }
        isSending = false

        // Auto-dismiss feedback after 3 s
        try? await Task.sleep(for: .seconds(3))
        feedbackMsg = nil
    }

    private func shortToken(_ token: String) -> String {
        guard token.count > 12 else { return token }
        return "\(token.prefix(6))…\(token.suffix(6))"
    }
}

#Preview {
    ContentView()
}
