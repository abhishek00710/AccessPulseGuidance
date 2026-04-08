import SwiftUI

struct PrototypeRootView: View {
    @ObservedObject var engine: AccessibilityEngine
    @ObservedObject var viewModel: TransferPrototypeViewModel
    @ObservedObject var scanner: LiveAccessibilityScanner
    @ObservedObject var visualAnalyzer: VisualScreenAnalyzer

    var body: some View {
        NavigationStack {
            GuidedTransferView(
                engine: engine,
                viewModel: viewModel,
                scanner: scanner,
                visualAnalyzer: visualAnalyzer
            )
        }
    }
}
