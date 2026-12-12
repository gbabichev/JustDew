import Foundation

// Compile with DaytimeWeatherSummary, DewPointModels, and HourlyWeatherForecast.
@main
struct DaytimeWeatherSummaryTests {
    static func main() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let day = calendar.date(from: DateComponents(year: 2026, month: 7, day: 10))!

        func summary(_ overrides: [Int: (String, String, Double)], hours: Range<Int> = 0..<24) -> DaytimeWeatherSummary? {
            let points = hours.map { hour in
                let (code, symbol, chance) = overrides[hour] ?? ("clear", "sun.max", 0)
                return DewPointForecastPoint(date: day.addingTimeInterval(Double(hour) * 3_600),
                    dewPointCelsius: 12, temperatureCelsius: 20, humidity: 0.5,
                    weather: DewPointHourlyWeather(precipitationChance: chance, windSpeedMetersPerSecond: 1,
                        windDirection: "north", uvIndex: 0, uvCategory: "low", condition: code,
                        symbolName: symbol, conditionCode: code))
            }
            return DaytimeWeatherSummary(day: day, points: points, calendar: calendar)
        }
        let rain = ("rain", "cloud.rain", 0.9)

        // The reported problem: rain after midnight must not label the day.
        let overnight = summary([0: rain, 1: rain, 2: rain, 3: rain, 22: rain])!
        precondition(overnight.conditionCode == "clear" && overnight.precipitationChance == 0)

        let shower = summary([14: rain, 15: rain])!
        precondition(shower.conditionCode == "clear" && shower.precipitationChance == 0.9,
                     "A brief shower keeps a dry icon but still reports its chance")

        let rainy = summary([9: rain, 14: rain, 15: rain])!
        precondition(rainy.conditionCode == "rain" && rainy.symbolName == "cloud.rain")

        let storm = summary([16: ("thunderstorms", "cloud.bolt.rain", 0.7)])!
        precondition(storm.conditionCode == "thunderstorms")

        let evening = summary([18: ("rain", "cloud.moon.rain", 0.5), 19: ("rain", "cloud.moon.rain", 0.5),
                               20: ("rain", "cloud.moon.rain", 0.5)])!
        precondition(evening.symbolName == "cloud.sun.rain")

        precondition(summary([:], hours: 0..<12) == nil, "Too little data keeps Apple's summary")
        func symbol(_ code: String, _ chance: Double, snow: Bool = false) -> String {
            DaytimeWeatherSummary.daySymbol("sun.max", conditionCode: code, precipitationChance: chance, isSnow: snow)
        }
        precondition(symbol("clear", 0.07) == "sun.max", "A slight chance stays a plain sun")
        precondition(symbol("clear", 0.4) == "cloud.sun.rain")
        precondition(symbol("clear", 0.296) == "cloud.sun.rain", "Matches the 30% the user would read")
        precondition(symbol("clear", 0.4, snow: true) == "cloud.snow")
        precondition(symbol("rain", 0.9) == "sun.max", "Wet days keep their own icon")
        print("DaytimeWeatherSummary tests passed")
    }
}
