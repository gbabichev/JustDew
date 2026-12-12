import Foundation

// Compile with DewPointModels and HourlyWeatherForecast.
@main
struct WeatherAlertTests {
    static func main() throws {
        let now = Date()
        let url = URL(string: "https://example.com")!
        func alert(_ severity: String) -> DewPointWeatherAlert {
            DewPointWeatherAlert(summary: severity, source: "Agency", severity: severity, detailsURL: url)
        }
        let location = DewPointLocation(mode: .manual, name: "Boston", latitude: 42, longitude: -71, savedAt: now)
        var reading = DewPointReading(location: location, dewPointCelsius: 1, temperatureCelsius: 2,
            humidity: 0.5, condition: "Clear", symbolName: "sun.max", observedAt: now, fetchedAt: now)
        precondition(reading.activeAlerts(at: now).isEmpty, "Older caches have no alerts")

        reading.alerts = [alert("minor"), alert("extreme"), alert("moderate")]
        precondition(reading.activeAlerts(at: now).map(\.severity) == ["extreme", "moderate", "minor"])
        precondition(reading.activeAlerts(at: now.addingTimeInterval(4 * 3_600)).isEmpty,
                     "A stale reading must not keep warning")

        let decoded = try JSONDecoder().decode(DewPointReading.self, from: JSONEncoder().encode(reading))
        precondition(decoded == reading)
        print("WeatherAlert tests passed")
    }
}
