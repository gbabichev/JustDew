import Foundation
import WeatherKit

/// Apple's daily condition covers all 24 hours, so one shower after midnight labels the whole day "Rain".
/// Summarize the hours people are usually up instead.
nonisolated struct DaytimeWeatherSummary: Equatable, Sendable {
    /// Local hours that count: 7 AM up to 9 PM.
    static let hours = 7..<21
    /// Ordinary rain or snow has to last this many of those hours to name the day.
    static let minimumWetHours = 3
    /// With fewer hourly samples than this, keep Apple's daily summary.
    static let minimumSampledHours = 10
    /// Rain chances below this are not worth showing next to a day.
    static let minimumShownChance = 0.3

    /// Compares the whole percent the user would read, so 29.6% counts as 30%.
    static func showsChance(_ chance: Double) -> Bool {
        (chance * 100).rounded() >= (minimumShownChance * 100).rounded()
    }

    /// A dry day with a real chance of a shower gets a mixed icon, so a percentage never sits beside a plain sun.
    static func daySymbol(_ symbolName: String, conditionCode: String,
                          precipitationChance: Double, isSnow: Bool) -> String {
        guard showsChance(precipitationChance),
              let code = WeatherCondition(rawValue: conditionCode), !wet.contains(code) else { return symbolName }
        return isSnow ? "cloud.snow" : "cloud.sun.rain"
    }

    let condition: String
    let conditionCode: String
    let symbolName: String
    let precipitationChance: Double

    init?(day: Date, points: [DewPointForecastPoint], calendar: Calendar) {
        let samples: [(code: WeatherCondition, weather: DewPointHourlyWeather)] = points
            .filter { calendar.isDate($0.date, inSameDayAs: day) && Self.hours.contains(calendar.component(.hour, from: $0.date)) }
            .sorted { $0.date < $1.date }
            .compactMap { point in
                guard let weather = point.weather,
                      let code = weather.conditionCode.flatMap(WeatherCondition.init(rawValue:)) else { return nil }
                return (code, weather)
            }
        guard samples.count >= Self.minimumSampledHours else { return nil }

        let wet = samples.filter { Self.wet.contains($0.code) }
        let severe = wet.filter { Self.severe.contains($0.code) }
        // Disruptive weather is worth showing even when it is brief.
        let candidates = !severe.isEmpty ? severe
            : wet.count >= Self.minimumWetHours ? wet
            : samples.filter { !Self.wet.contains($0.code) }
        // A day with almost no dry hours always has enough wet ones, so this cannot be empty.
        let counts = candidates.reduce(into: [WeatherCondition: Int]()) { $0[$1.code, default: 0] += 1 }
        // Ties go to whichever comes first in the day.
        guard let most = counts.values.max(),
              let code = candidates.first(where: { counts[$0.code] == most })?.code else { return nil }
        let matching = candidates.filter { $0.code == code }.map(\.weather)
        guard let representative = matching.first(where: { !$0.symbolName.contains("moon") }) ?? matching.first else {
            return nil
        }

        condition = representative.condition
        conditionCode = code.rawValue
        // A daily row should not show a night icon when the condition only occurs after sunset.
        symbolName = representative.symbolName
            .replacingOccurrences(of: "moon.stars", with: "sun.max")
            .replacingOccurrences(of: "moon", with: "sun")
        precipitationChance = samples.map(\.weather.precipitationChance).max() ?? 0
    }

    private static let severe: Set<WeatherCondition> = [
        .thunderstorms, .strongStorms, .tropicalStorm, .hurricane,
        .freezingRain, .freezingDrizzle, .hail, .blizzard
    ]

    private static let wet: Set<WeatherCondition> = severe.union([
        .drizzle, .rain, .heavyRain, .sunShowers, .isolatedThunderstorms, .scatteredThunderstorms,
        .snow, .heavySnow, .flurries, .sunFlurries, .sleet, .wintryMix
    ])
}
