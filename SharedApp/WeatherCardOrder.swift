#if os(iOS) || os(macOS)
import SwiftUI
import UniformTypeIdentifiers

enum WeatherForecastMetric: String, Hashable, Codable {
    case temperature, dewPoint
}

/// The four dashboard cards. Each one can be moved on its own.
enum WeatherCard: String, CaseIterable, Codable {
    case dewPointNow, weatherNow, dewPointForecast, weatherForecast

    var metric: WeatherForecastMetric {
        self == .weatherNow || self == .weatherForecast ? .temperature : .dewPoint
    }

    var isForecast: Bool { self == .dewPointForecast || self == .weatherForecast }

    static func now(_ metric: WeatherForecastMetric) -> Self {
        metric == .temperature ? .weatherNow : .dewPointNow
    }

    static func forecast(_ metric: WeatherForecastMetric) -> Self {
        metric == .temperature ? .weatherForecast : .dewPointForecast
    }
}

/// One saved order drives every dashboard layout. A single column shows it top to bottom;
/// two columns (or two folded panes) deal it out left, right, left, right.
enum WeatherCardOrder {
    static let storageKey = "dashboard.cardOrder"

    /// Always returns each card exactly once, whatever was saved.
    static func cards(from stored: String) -> [WeatherCard] {
        var cards: [WeatherCard] = []
        let saved = stored.split(separator: ",").compactMap { WeatherCard(rawValue: String($0)) }
        for card in saved + WeatherCard.allCases where !cards.contains(card) {
            cards.append(card)
        }
        return cards
    }

    static func stored(_ cards: [WeatherCard]) -> String {
        cards.map(\.rawValue).joined(separator: ",")
    }

    /// Only the two cards involved change places.
    static func swapping(_ first: WeatherCard, _ second: WeatherCard, in cards: [WeatherCard]) -> [WeatherCard] {
        cards.map { $0 == first ? second : ($0 == second ? first : $0) }
    }

    static func columns(_ cards: [WeatherCard]) -> [[WeatherCard]] {
        (0..<2).map { column in
            cards.indices.filter { $0 % 2 == column }.map { cards[$0] }
        }
    }

    /// Side-by-side cards of the same kind can share rows; a mix needs independent columns to avoid gaps.
    static func rowsMatch(_ cards: [WeatherCard]) -> Bool {
        stride(from: 0, to: cards.count - 1, by: 2).allSatisfy { cards[$0].isForecast == cards[$0 + 1].isForecast }
    }

    /// For full-width forecasts: neighboring "now" cards pair up and every other card stands alone.
    static func stackedRows(_ cards: [WeatherCard]) -> [[WeatherCard]] {
        cards.reduce(into: []) { rows, card in
            if !card.isForecast, let row = rows.last, row.count == 1, !row[0].isForecast {
                rows[rows.count - 1].append(card)
            } else {
                rows.append([card])
            }
        }
    }
}

private struct DraggedWeatherCard: Codable, Transferable {
    let card: WeatherCard

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
            .visibility(.ownProcess)
    }
}

/// Press and hold (or drag on Mac) a card onto any other card to swap the two.
private struct ReorderableWeatherCard: ViewModifier {
    let card: WeatherCard
    @AppStorage(WeatherCardOrder.storageKey) private var storedOrder = ""
    @State private var isTargeted = false

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 18, style: .continuous) }

    func body(content: Content) -> some View {
        content
            #if os(iOS)
            .contentShape(.dragPreview, shape)
            #endif
            .draggable(DraggedWeatherCard(card: card))
            .dropDestination(for: DraggedWeatherCard.self) { dropped, _ in
                guard let other = dropped.first?.card, other != card else { return false }
                swap(with: other)
                return true
            } isTargeted: {
                isTargeted = $0
            }
            .overlay {
                if isTargeted {
                    shape.strokeBorder(.tint, lineWidth: 2).allowsHitTesting(false)
                }
            }
            .accessibilityAction(named: Text("Move Card Earlier")) { move(by: -1) }
            .accessibilityAction(named: Text("Move Card Later")) { move(by: 1) }
    }

    private func move(by offset: Int) {
        let cards = WeatherCardOrder.cards(from: storedOrder)
        guard let index = cards.firstIndex(of: card), cards.indices.contains(index + offset) else { return }
        swap(with: cards[index + offset])
    }

    private func swap(with other: WeatherCard) {
        let cards = WeatherCardOrder.cards(from: storedOrder)
        withAnimation(.snappy) {
            storedOrder = WeatherCardOrder.stored(WeatherCardOrder.swapping(card, other, in: cards))
        }
    }
}

extension View {
    func reorderableWeatherCard(_ card: WeatherCard) -> some View {
        modifier(ReorderableWeatherCard(card: card))
    }
}
#endif
