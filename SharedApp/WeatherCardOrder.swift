#if os(iOS) || os(macOS)
import SwiftUI
import UniformTypeIdentifiers

enum WeatherForecastMetric: String, Hashable, Codable {
    case temperature, dewPoint
}

/// One choice drives every dashboard layout: which metric leads.
enum WeatherCardOrder {
    static let weatherFirstKey = "dewPoint.weatherFirst"

    static func metrics(weatherFirst: Bool) -> [WeatherForecastMetric] {
        weatherFirst ? [.temperature, .dewPoint] : [.dewPoint, .temperature]
    }
}

private struct DraggedWeatherCard: Codable, Transferable {
    let metric: WeatherForecastMetric

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
            .visibility(.ownProcess)
    }
}

/// Press and hold (or drag on Mac) a card onto the other metric's card to swap them.
private struct ReorderableWeatherCard: ViewModifier {
    let metric: WeatherForecastMetric
    @AppStorage(WeatherCardOrder.weatherFirstKey) private var weatherFirst = false
    @State private var isTargeted = false

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 18, style: .continuous) }

    func body(content: Content) -> some View {
        content
            #if os(iOS)
            .contentShape(.dragPreview, shape)
            #endif
            .draggable(DraggedWeatherCard(metric: metric))
            .dropDestination(for: DraggedWeatherCard.self) { cards, _ in
                guard let card = cards.first, card.metric != metric else { return false }
                swap()
                return true
            } isTargeted: {
                isTargeted = $0
            }
            .overlay {
                if isTargeted {
                    shape.strokeBorder(.tint, lineWidth: 2).allowsHitTesting(false)
                }
            }
            .accessibilityAction(named: weatherFirst ? Text("Show Dew Point First") : Text("Show Weather First")) {
                swap()
            }
    }

    private func swap() {
        withAnimation(.snappy) { weatherFirst.toggle() }
    }
}

extension View {
    func reorderableWeatherCard(_ metric: WeatherForecastMetric) -> some View {
        modifier(ReorderableWeatherCard(metric: metric))
    }
}
#endif
