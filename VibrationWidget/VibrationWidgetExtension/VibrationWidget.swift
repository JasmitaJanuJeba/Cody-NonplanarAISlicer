import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline Entry

struct VibrateEntry: TimelineEntry {
    let date: Date
    let isPaired: Bool
    let partnerName: String
}

// MARK: - Provider

struct VibrateProvider: TimelineProvider {
    typealias Entry = VibrateEntry

    func placeholder(in context: Context) -> VibrateEntry {
        VibrateEntry(date: .now, isPaired: true, partnerName: "Partner")
    }

    func getSnapshot(in context: Context, completion: @escaping (VibrateEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VibrateEntry>) -> Void) {
        // Refresh every 30 minutes (token/pairing rarely changes)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now)!
        let timeline = Timeline(entries: [currentEntry()], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func currentEntry() -> VibrateEntry {
        let defaults     = UserDefaults(suiteName: "group.com.yourteam.vibrationwidget")
        let serverURL    = defaults?.string(forKey: "serverURL") ?? ""
        let pairedToken  = defaults?.string(forKey: "pairedDeviceToken") ?? ""
        let partnerName  = defaults?.string(forKey: "partnerName") ?? "Partner"
        return VibrateEntry(
            date: .now,
            isPaired: !serverURL.isEmpty && !pairedToken.isEmpty,
            partnerName: partnerName
        )
    }
}

// MARK: - Widget Views

struct VibrationWidgetEntryView: View {
    var entry: VibrateEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:  smallView
        case .systemMedium: mediumView
        default:            smallView
        }
    }

    // MARK: Small (2×2)

    private var smallView: some View {
        VStack(spacing: 10) {
            Image(systemName: "waveform.path")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(entry.isPaired ? .indigo : .secondary)

            if entry.isPaired {
                Button(intent: VibrateIntent()) {
                    Text("Buzz")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.indigo)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Text(entry.partnerName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("Open app\nto pair")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(12)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    // MARK: Medium (4×2)

    private var mediumView: some View {
        HStack(spacing: 20) {
            // Left: icon + partner name
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "iphone.radiowaves.left.and.right")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(entry.isPaired ? .indigo : .secondary)

                Text(entry.isPaired ? entry.partnerName : "Not paired")
                    .font(.headline)
                Text(entry.isPaired ? "Ready to buzz" : "Open app to configure")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right: button
            if entry.isPaired {
                Button(intent: VibrateIntent()) {
                    VStack(spacing: 6) {
                        Image(systemName: "waveform.path")
                            .font(.title2)
                        Text("Vibrate")
                            .fontWeight(.semibold)
                    }
                    .frame(width: 90, height: 70)
                    .background(Color.indigo)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Widget Definition

struct VibrationWidgetWidget: Widget {
    let kind: String = "VibrationWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VibrateProvider()) { entry in
            VibrationWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("VibrationWidget")
        .description("Tap the button to buzz your paired device.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    VibrationWidgetWidget()
} timeline: {
    VibrateEntry(date: .now, isPaired: true,  partnerName: "Alex")
    VibrateEntry(date: .now, isPaired: false, partnerName: "")
}
