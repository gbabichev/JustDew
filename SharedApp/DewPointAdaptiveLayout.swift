#if os(iOS) || os(macOS)
import SwiftUI

/// Choose from the window's available space, including split-screen and Duo poses.
struct DewPointAdaptiveAppView: View {
    @ObservedObject var viewModel: DewPointViewModel
    #if os(iOS)
    // Keep the user's choice when rotation replaces the compact/split subtree.
    @State private var columnVisibility: NavigationSplitViewVisibility = .detailOnly
    @State private var isPartiallyFolded = false
    #endif

    var body: some View {
        GeometryReader { geometry in
            #if os(iOS)
            let navigation = WeatherLayoutPolicy.navigationMode(for: geometry.size.width,
                                                               isPartiallyFolded: isPartiallyFolded)
            #else
            let navigation = WeatherLayoutPolicy.navigationMode(for: geometry.size.width)
            #endif
            if navigation != .compact {
                #if os(iOS)
                DewPointSplitView(viewModel: viewModel, columnVisibility: $columnVisibility)
                #else
                DewPointSplitView(viewModel: viewModel, showsSidebar: navigation == .splitExpanded)
                #endif
            } else {
                #if os(macOS)
                MacDewPointAppView(viewModel: viewModel)
                #else
                DewPointIOSPagesView(viewModel: viewModel)
                #endif
            }
        }
        #if os(iOS)
        .modifier(DewPointHingeNavigationObserver(isPartiallyFolded: $isPartiallyFolded))
        #endif
        .task { viewModel.refreshSavedLocationsIfNeeded() }
    }
}

#if os(iOS)
private struct DewPointHingeNavigationObserver: ViewModifier {
    @Binding var isPartiallyFolded: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, context in
                isPartiallyFolded = context.hinge?.status == .partiallyOpen
            }
        } else {
            content
        }
    }
}
#endif

private struct DewPointSplitView: View {
    @ObservedObject var viewModel: DewPointViewModel
    #if os(iOS)
    @Binding var columnVisibility: NavigationSplitViewVisibility
    #else
    let showsSidebar: Bool
    @State private var columnVisibility: NavigationSplitViewVisibility
    @State private var hasSearchQuery = false

    init(viewModel: DewPointViewModel, showsSidebar: Bool) {
        self.viewModel = viewModel
        self.showsSidebar = showsSidebar
        _columnVisibility = State(initialValue: showsSidebar ? .all : .detailOnly)
    }
    #endif

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            DewPointLocationsList(viewModel: viewModel, isSidebar: true, onSearchQueryChange: { query in
                #if os(macOS)
                hasSearchQuery = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                if hasSearchQuery { columnVisibility = .all }
                #endif
            })
                .navigationTitle("Locations")
                .navigationSplitViewColumnWidth(min: WeatherLayoutPolicy.sidebarWidth.lowerBound,
                                                ideal: WeatherLayoutPolicy.idealSidebarWidth,
                                                max: WeatherLayoutPolicy.sidebarWidth.upperBound)
        } detail: {
            #if os(iOS)
            DewPointIOSPagesView(viewModel: viewModel, usesSidebar: true)
            #else
            NavigationStack {
                Group {
                    if let location = viewModel.configuredLocation {
                        DewPointLocationPage(viewModel: viewModel, location: location)
                    } else {
                        ContentUnavailableView("Choose a Location", systemImage: "mappin.and.ellipse",
                                               description: Text("Search for a city or choose a saved location in the sidebar."))
                    }
                }
                .navigationTitle(viewModel.configuredLocation?.compactDisplayName ?? "JustDew")
                .navigationSubtitle(viewModel.configuredLocation?.mode == .current ? Text("Current Location") : Text(""))
                .toolbar {
                    #if DEBUG
                    ToolbarItem(placement: .primaryAction) { WhatsNewDebugButton() }
                    #endif
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            viewModel.toggleCurrentLocationPin()
                        } label: {
                            Label(viewModel.isCurrentLocationPinned ? "Unpin Location" : "Pin Location",
                                  systemImage: viewModel.isCurrentLocationPinned ? "pin.fill" : "pin")
                        }
                        .disabled(viewModel.configuredLocation?.mode != .current)
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            viewModel.refresh()
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                        .disabled(viewModel.isLoading || viewModel.configuredLocation == nil)
                        .keyboardShortcut("r", modifiers: .command)
                    }
                }
            }
            .environment(\.weatherLocationPickerRequested, Binding(
                get: { columnVisibility != .detailOnly },
                set: { requested in
                    if requested { columnVisibility = .all }
                }
            ))
            #endif
        }
        #if os(iOS)
        .navigationSplitViewStyle(.prominentDetail)
        #else
        .navigationSplitViewStyle(.balanced)
        #endif
        #if os(macOS)
        .onChange(of: showsSidebar) { _, showsSidebar in
            columnVisibility = showsSidebar || hasSearchQuery ? .all : .detailOnly
        }
        #endif
    }
}

struct DewPointLocationsListStyle: ViewModifier {
    let isSidebar: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isSidebar {
            #if os(iOS)
            content
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
                .background(.regularMaterial, ignoresSafeAreaEdges: .all)
                .toolbarBackground(.hidden, for: .navigationBar)
                .scrollEdgeEffectStyle(.soft, for: .vertical)
            #else
            content.listStyle(.sidebar)
            #endif
        } else {
            #if os(macOS)
            content.listStyle(.inset)
            #else
            content.listStyle(.insetGrouped)
            #endif
        }
    }
}
#endif
