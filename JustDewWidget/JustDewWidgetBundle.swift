//
//  JustDewWidgetBundle.swift
//  JustDewWidget
//
//  Created by George Babichev on 5/18/26.
//

import WidgetKit
import SwiftUI

@main
struct JustDewWidgetBundle: WidgetBundle {
    var body: some Widget {
        JustDewWidget()
        SavedLocationWeatherWidget()
        SavedLocationCombinedWeatherWidget()
        #if os(iOS)
        WeatherFirstLockScreenWidget()
        #endif
    }
}
