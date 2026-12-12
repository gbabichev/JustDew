#if os(iOS) || os(macOS)
import SwiftUI

/// One compact row per active alert, linking to the issuer's details. Nothing on ordinary days.
struct WeatherAlertBanner: View {
    let reading: DewPointReading
    #if DEBUG
    @AppStorage(WeatherAlertSample.key) private var showsSample = false
    #endif

    private var alerts: [DewPointWeatherAlert] {
        #if DEBUG
        if showsSample { return [WeatherAlertSample.alert] }
        #endif
        return reading.activeAlerts()
    }

    var body: some View {
        if !alerts.isEmpty {
            VStack(spacing: 8) {
                ForEach(Array(alerts.enumerated()), id: \.offset) { _, alert in
                    WeatherAlertRow(alert: alert)
                }
            }
        }
    }
}

private struct WeatherAlertRow: View {
    let alert: DewPointWeatherAlert

    private var color: Color {
        switch alert.severityRank {
        case 3...: .red
        case 2: .orange
        default: .yellow
        }
    }

    var body: some View {
        Link(destination: alert.detailsURL) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(alert.summary)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(alert.source)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(12)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens alert details")
    }
}

#if DEBUG
/// Stands in for a real alert, which only exists while an agency has one issued.
enum WeatherAlertSample {
    static let key = "debug.showsSampleAlert"
    static let alert = DewPointWeatherAlert(
        summary: "Flood Warning (Sample)", source: "National Weather Service", severity: "severe",
        detailsURL: URL(string: "https://www.weather.gov/alerts")!)
}
#endif
#endif
