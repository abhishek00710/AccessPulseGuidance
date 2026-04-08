import SwiftUI

@main
struct AccessPulseGuidanceDemoApp: App {
    @StateObject private var engine = AccessibilityEngine()
    @StateObject private var viewModel = TransferPrototypeViewModel()
    @StateObject private var scanner = LiveAccessibilityScanner()
    @StateObject private var visualAnalyzer = VisualScreenAnalyzer()

    var body: some Scene {
        WindowGroup {
            PrototypeRootView(
                engine: engine,
                viewModel: viewModel,
                scanner: scanner,
                visualAnalyzer: visualAnalyzer
            )
        }
    }
}
