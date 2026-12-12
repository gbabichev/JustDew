#if os(iOS) || os(macOS)
import SwiftUI

/// The one-time overlay shown after an update. To announce a later release,
/// change `release` and replace the rows in `WhatsNewView`.
enum WhatsNew {
    static let release = "2.2"
    static let seenReleaseKey = "whatsNew.seenRelease"
}

extension EnvironmentValues {
    @Entry var whatsNewPresented: Binding<Bool>? = nil
}

/// Shows the overlay once to people updating. A first install has nothing to compare against,
/// so it is marked as seen without presenting anything.
struct WhatsNewPresentation: ViewModifier {
    /// Saved locations at launch mean the app was already in use.
    let isExistingUser: Bool
    @AppStorage(WhatsNew.seenReleaseKey) private var seenRelease = ""
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .environment(\.whatsNewPresented, $isPresented)
            .onAppear {
                guard seenRelease != WhatsNew.release else { return }
                if isExistingUser {
                    isPresented = true
                } else {
                    seenRelease = WhatsNew.release
                }
            }
            .sheet(isPresented: $isPresented, onDismiss: { seenRelease = WhatsNew.release }) {
                WhatsNewView()
            }
    }
}

#if DEBUG
/// Opens things that otherwise wait on an update or a real event. Debug builds only.
struct WhatsNewDebugButton: View {
    @Environment(\.whatsNewPresented) private var isPresented
    @AppStorage(WeatherAlertSample.key) private var showsSampleAlert = false

    var body: some View {
        Menu {
            Button(String("Show What's New")) { isPresented?.wrappedValue = true }
            Toggle(String("Sample Weather Alert"), isOn: $showsSampleAlert)
        } label: {
            Label(String("Debug"), systemImage: "ladybug")
        }
    }
}
#endif

private struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Text("What's New in JustDew")
                        .font(.title.weight(.bold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    WhatsNewRow(symbol: "arrow.up.arrow.down", title: "Put Weather First") {
                        #if os(macOS)
                        Text("Drag a weather or dew point card onto the other to swap them.")
                        #else
                        Text("Touch and hold a weather or dew point card, then drag it onto the other to swap them.")
                        #endif
                    }
                    WhatsNewRow(symbol: "square.grid.2x2", title: "Widgets Your Way") {
                        #if os(macOS)
                        Text("Turn on Weather First when editing the Dew Point + Weather widget.")
                        #else
                        Text("Turn on Weather First in the Dew Point + Weather widget, or add the new Weather + Dew Point Lock Screen widget.")
                        #endif
                    }
                    WhatsNewRow(symbol: "cloud.sun", title: "Truer Daily Forecasts") {
                        Text("Each day now reflects 7 AM to 9 PM, so an overnight shower no longer marks the whole day as rain.")
                    }
                    WhatsNewRow(symbol: "exclamationmark.triangle", title: "Weather Alerts") {
                        Text("When an official alert is issued for your location, a banner links to the details.")
                    }
                }
                .padding(28)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button {
                dismiss()
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
        }
        #if os(macOS)
        .frame(width: 440, height: 560)
        #endif
    }
}

private struct WhatsNewRow<Detail: View>: View {
    let symbol: String
    let title: LocalizedStringKey
    @ViewBuilder var detail: Detail

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                detail
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}
#endif
