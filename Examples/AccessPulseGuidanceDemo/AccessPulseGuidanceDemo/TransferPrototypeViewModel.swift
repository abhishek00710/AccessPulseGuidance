import Combine
import AccessPulseAccessibilityKit
import Foundation

@MainActor
final class TransferPrototypeViewModel: ObservableObject {
    @Published var form: TransferFormState
    @Published var selectedRecipient: String
    @Published private(set) var uiSnapshot: UIUnderstandingSnapshot
    @Published private(set) var continuitySnapshot: GuidanceContinuitySnapshot
    @Published private(set) var hasEnteredReview = false
    @Published private(set) var hasSubmittedTransfer = false

    let recipients: [String]

    init(configuration: DemoLaunchConfiguration? = nil, recipients: [String] = ["Ava Patel", "Jordan Lee", "Mina Chen"]) {
        let configuration = configuration ?? .current()
        let initialForm = TransferFormState(
            recipient: configuration.recipient,
            accountNumber: configuration.accountNumber,
            amount: configuration.amount,
            note: configuration.note,
            isAcknowledged: configuration.isAcknowledged
        )
        let initialUISnapshot = UIUnderstandingEngine.analyze(
            context: initialForm.context,
            form: initialForm
        )
        self.recipients = recipients
        self.selectedRecipient = configuration.recipient
        self.form = initialForm
        self.uiSnapshot = initialUISnapshot
        self.continuitySnapshot = GuidanceContinuityEngine.update(
            previous: nil,
            context: initialForm.context,
            uiUnderstanding: initialUISnapshot,
            lastFocusedField: initialForm.nextIncompleteField
        )
    }

    var progressValue: Double {
        guard !FormField.allCases.isEmpty else { return 0 }
        return Double(form.completedFields) / Double(FormField.allCases.count)
    }

    var progressLabel: String {
        "\(form.completedFields) of \(FormField.allCases.count) steps complete"
    }

    var nextStep: GuidanceStep {
        GuidancePlanner.nextStep(for: form)
    }

    var context: ScreenContext {
        form.context
    }

    var uiUnderstanding: UIUnderstandingSnapshot {
        uiSnapshot
    }

    var missionPlan: GuidanceMissionPlan {
        GuidanceMissionPlanner.missionPlan(
            context: context,
            continuity: continuitySnapshot,
            hasReviewed: hasEnteredReview,
            hasSubmitted: hasSubmittedTransfer
        )
    }

    func trustSnapshot(
        hasVisualVerification: Bool,
        surroundings: SurroundingsSnapshot?
    ) -> GuidanceTrustSnapshot {
        GuidanceTrustEngine.evaluate(
            uiUnderstanding: uiUnderstanding,
            continuity: continuitySnapshot,
            mission: missionPlan,
            hasVisualVerification: hasVisualVerification,
            surroundings: surroundings
        )
    }

    func syncRecipient() {
        form.recipient = selectedRecipient
        refreshAnalysis(lastFocusedField: .recipient)
    }

    func refreshAnalysis(lastFocusedField: FormField?) {
        let updatedSnapshot = UIUnderstandingEngine.analyze(context: context, form: form)
        let updatedContinuity = GuidanceContinuityEngine.update(
            previous: continuitySnapshot,
            context: context,
            uiUnderstanding: updatedSnapshot,
            lastFocusedField: lastFocusedField
        )

        uiSnapshot = updatedSnapshot
        continuitySnapshot = updatedContinuity
    }

    func markEnteredReview() {
        hasEnteredReview = true
        refreshAnalysis(lastFocusedField: nil)
    }

    func markSubmitted() {
        hasSubmittedTransfer = true
        refreshAnalysis(lastFocusedField: nil)
    }

    func apply(configuration: DemoLaunchConfiguration, to engine: AccessibilityEngine) {
        selectedRecipient = configuration.recipient
        form = TransferFormState(
            recipient: configuration.recipient,
            accountNumber: configuration.accountNumber,
            amount: configuration.amount,
            note: configuration.note,
            isAcknowledged: configuration.isAcknowledged
        )
        uiSnapshot = UIUnderstandingEngine.analyze(context: context, form: form)
        continuitySnapshot = GuidanceContinuityEngine.update(
            previous: nil,
            context: context,
            uiUnderstanding: uiSnapshot,
            lastFocusedField: form.nextIncompleteField
        )
        hasEnteredReview = false
        hasSubmittedTransfer = false
        engine.voiceGuidanceEnabled = configuration.voiceGuidanceEnabled
        engine.hapticsEnabled = configuration.hapticsEnabled
    }
}
