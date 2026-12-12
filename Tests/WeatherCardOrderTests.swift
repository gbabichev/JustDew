import Foundation

// Compile with SharedApp/WeatherCardOrder.swift.
@main
struct WeatherCardOrderTests {
    static func main() {
        let defaults: [WeatherCard] = [.dewPointNow, .weatherNow, .dewPointForecast, .weatherForecast]
        precondition(WeatherCardOrder.cards(from: "") == defaults)
        precondition(WeatherCardOrder.cards(from: "weatherNow,bogus,weatherNow")
                     == [.weatherNow, .dewPointNow, .dewPointForecast, .weatherForecast],
                     "Every card appears exactly once, whatever was saved")

        // The reported problem: moving one card must leave the other two alone.
        let swapped = WeatherCardOrder.swapping(.weatherNow, .dewPointForecast, in: defaults)
        precondition(swapped == [.dewPointNow, .dewPointForecast, .weatherNow, .weatherForecast])
        precondition(WeatherCardOrder.cards(from: WeatherCardOrder.stored(swapped)) == swapped)

        precondition(WeatherCardOrder.columns(defaults)
                     == [[.dewPointNow, .dewPointForecast], [.weatherNow, .weatherForecast]])
        precondition(WeatherCardOrder.rowsMatch(defaults))
        precondition(!WeatherCardOrder.rowsMatch(swapped))
        precondition(WeatherCardOrder.stackedRows(defaults)
                     == [[.dewPointNow, .weatherNow], [.dewPointForecast], [.weatherForecast]])
        precondition(WeatherCardOrder.stackedRows(swapped)
                     == [[.dewPointNow], [.dewPointForecast], [.weatherNow], [.weatherForecast]])
        print("WeatherCardOrder tests passed")
    }
}
