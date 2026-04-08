import Foundation

public struct GuidanceStep: Equatable, Sendable {
    public let field: FormField
    public let title: String
    public let instruction: String
    public let urgency: GuidanceUrgency

    public init(field: FormField, title: String, instruction: String, urgency: GuidanceUrgency) {
        self.field = field
        self.title = title
        self.instruction = instruction
        self.urgency = urgency
    }
}

public struct GuidanceActionPlan: Equatable, Sendable {
    public let title: String
    public let mode: GuidanceMode
    public let steps: [GuidanceActionPlanStep]
    public let recoverySteps: [GuidanceActionPlanStep]
    public let checkpointSummary: String

    public init(
        title: String,
        mode: GuidanceMode,
        steps: [GuidanceActionPlanStep],
        recoverySteps: [GuidanceActionPlanStep] = [],
        checkpointSummary: String
    ) {
        self.title = title
        self.mode = mode
        self.steps = steps
        self.recoverySteps = recoverySteps
        self.checkpointSummary = checkpointSummary
    }

    public var spokenSummary: String {
        let joinedSteps = steps.map(\.instruction).joined(separator: " ")
        if recoverySteps.isEmpty {
            return "\(title). \(checkpointSummary) \(joinedSteps)"
        }

        let recoverySummary = recoverySteps.map(\.instruction).joined(separator: " ")
        return "\(title). \(checkpointSummary) \(joinedSteps) Recovery guidance: \(recoverySummary)"
    }
}

public struct GuidanceActionPlanStep: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let instruction: String

    public init(id: String = UUID().uuidString, title: String, instruction: String) {
        self.id = id
        self.title = title
        self.instruction = instruction
    }
}

public enum GuidanceUrgency: String, Equatable, Sendable {
    case normal
    case caution
    case ready
}

public enum GuidanceMode: String, Equatable, Sendable, CaseIterable {
    case concise
    case confidence
    case fastTrack

    public var title: String {
        switch self {
        case .concise:
            return "Concise"
        case .confidence:
            return "Confidence"
        case .fastTrack:
            return "Fast track"
        }
    }

    public var spokenLabel: String {
        switch self {
        case .concise:
            return "concise guidance"
        case .confidence:
            return "confidence mode"
        case .fastTrack:
            return "fast track mode"
        }
    }
}

public struct GuidanceContinuitySnapshot: Equatable, Sendable {
    public let currentScreenTitle: String
    public let currentScreenKind: UIScreenKind
    public let lastFocusedField: FormField?
    public let resumeField: FormField?
    public let transition: GuidanceTransition
    public let completedFields: Int
    public let continuitySummary: String
    public let interruptionRecovery: String?

    public init(
        currentScreenTitle: String,
        currentScreenKind: UIScreenKind,
        lastFocusedField: FormField?,
        resumeField: FormField?,
        transition: GuidanceTransition,
        completedFields: Int,
        continuitySummary: String,
        interruptionRecovery: String?
    ) {
        self.currentScreenTitle = currentScreenTitle
        self.currentScreenKind = currentScreenKind
        self.lastFocusedField = lastFocusedField
        self.resumeField = resumeField
        self.transition = transition
        self.completedFields = completedFields
        self.continuitySummary = continuitySummary
        self.interruptionRecovery = interruptionRecovery
    }

    public var shouldOfferResume: Bool {
        transition != .initial || resumeField != nil || interruptionRecovery != nil
    }
}

public enum GuidanceTransition: String, Equatable, Sendable {
    case initial
    case progressing
    case resumed
    case redirected
    case readyForReview

    public var spokenLabel: String {
        switch self {
        case .initial:
            return "initial guidance"
        case .progressing:
            return "progress update"
        case .resumed:
            return "resume point"
        case .redirected:
            return "redirected flow"
        case .readyForReview:
            return "review ready"
        }
    }
}

public enum GuidanceMission: String, Equatable, Sendable {
    case completeTransfer

    public var title: String {
        switch self {
        case .completeTransfer:
            return "Complete transfer"
        }
    }
}

public enum MissionMilestone: String, Equatable, Sendable, CaseIterable, Identifiable {
    case enterFlow
    case completeForm
    case reviewTransfer
    case confirmSubmission

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .enterFlow:
            return "Enter flow"
        case .completeForm:
            return "Complete form"
        case .reviewTransfer:
            return "Review transfer"
        case .confirmSubmission:
            return "Confirm submission"
        }
    }

    public var spokenLabel: String {
        switch self {
        case .enterFlow:
            return "enter the transfer flow"
        case .completeForm:
            return "complete the transfer form"
        case .reviewTransfer:
            return "review the transfer"
        case .confirmSubmission:
            return "confirm submission"
        }
    }
}

public struct MissionStepStatus: Equatable, Sendable, Identifiable {
    public let id: MissionMilestone
    public let isCompleted: Bool
    public let isCurrent: Bool
    public let instruction: String

    public init(id: MissionMilestone, isCompleted: Bool, isCurrent: Bool, instruction: String) {
        self.id = id
        self.isCompleted = isCompleted
        self.isCurrent = isCurrent
        self.instruction = instruction
    }
}

public struct GuidanceMissionPlan: Equatable, Sendable {
    public let mission: GuidanceMission
    public let currentMilestone: MissionMilestone
    public let steps: [MissionStepStatus]
    public let summary: String

    public init(
        mission: GuidanceMission,
        currentMilestone: MissionMilestone,
        steps: [MissionStepStatus],
        summary: String
    ) {
        self.mission = mission
        self.currentMilestone = currentMilestone
        self.steps = steps
        self.summary = summary
    }
}

public enum GuidanceTrustLevel: String, Equatable, Sendable {
    case high
    case medium
    case low

    public var title: String {
        switch self {
        case .high:
            return "High trust"
        case .medium:
            return "Medium trust"
        case .low:
            return "Low trust"
        }
    }
}

public enum GuidanceFallbackAction: String, Equatable, Sendable, CaseIterable {
    case continueCurrentGuidance
    case switchToScreenshotAnalysis
    case returnToLastConfirmedMilestone
    case verifyWithSurroundingsScan

    public var shortLabel: String {
        switch self {
        case .continueCurrentGuidance:
            return "Continue"
        case .switchToScreenshotAnalysis:
            return "Screenshot"
        case .returnToLastConfirmedMilestone:
            return "Last milestone"
        case .verifyWithSurroundingsScan:
            return "Scan"
        }
    }

    public var instruction: String {
        switch self {
        case .continueCurrentGuidance:
            return "Continue with the current route."
        case .switchToScreenshotAnalysis:
            return "Run screenshot analysis to verify screen structure."
        case .returnToLastConfirmedMilestone:
            return "Return to the last confirmed milestone before proceeding."
        case .verifyWithSurroundingsScan:
            return "Use surroundings scan to confirm orientation cues."
        }
    }
}

public struct GuidanceTrustSnapshot: Equatable, Sendable {
    public let level: GuidanceTrustLevel
    public let confidencePercent: Int
    public let summary: String
    public let reasons: [String]
    public let recommendedFallback: GuidanceFallbackAction

    public init(
        level: GuidanceTrustLevel,
        confidencePercent: Int,
        summary: String,
        reasons: [String],
        recommendedFallback: GuidanceFallbackAction
    ) {
        self.level = level
        self.confidencePercent = confidencePercent
        self.summary = summary
        self.reasons = reasons
        self.recommendedFallback = recommendedFallback
    }
}

public enum ScreenSummaryFormatter {
    public static func makeSummary(
        title: String,
        purpose: String,
        completedFields: Int,
        totalFields: Int,
        nextField: FormField?,
        primaryActionTitle: String,
        warnings: [String]
    ) -> String {
        var parts: [String] = [
            "\(title). \(purpose)",
            "You have completed \(completedFields) of \(totalFields) fields."
        ]

        if let nextField {
            parts.append("Focus next on \(nextField.guidanceLabel).")
        }

        if !warnings.isEmpty {
            parts.append("Attention needed: \(warnings.joined(separator: ", ")).")
        }

        parts.append("Primary action is \(primaryActionTitle).")
        return parts.joined(separator: " ")
    }
}

public enum SurroundingsSummaryFormatter {
    public static func makeSummary(snapshot: SurroundingsSnapshot) -> String {
        guard snapshot.hasContent else {
            return "No surroundings information is available yet."
        }

        var parts: [String] = []

        switch snapshot.captureMode {
        case .liveCamera:
            parts.append("Live camera scan active.")
        case .demoPreview:
            parts.append("Demo surroundings preview active.")
        case .unavailable:
            parts.append("Camera scan unavailable.")
        }

        if snapshot.detectedPeopleCount > 0 {
            parts.append(
                snapshot.detectedPeopleCount == 1
                    ? "One person detected nearby."
                    : "\(snapshot.detectedPeopleCount) people detected nearby."
            )
        }

        if !snapshot.detectedObjects.isEmpty {
            parts.append("Image classification and scene cues include \(snapshot.detectedObjects.map(\.label).joined(separator: ", ")).")
        }

        if !snapshot.recognizedText.isEmpty {
            parts.append("Visible text includes \(snapshot.recognizedText.joined(separator: ", ")).")
        }

        if !snapshot.safetyNotes.isEmpty {
            parts.append(snapshot.safetyNotes.joined(separator: " "))
        }

        return parts.joined(separator: " ")
    }
}

public enum AccessibilityNarrativeComposer {
    public static func combinedSummary(
        screen: ScreenContext,
        surroundings: SurroundingsSnapshot?
    ) -> String {
        combinedSummary(
            screen: screen,
            surroundings: surroundings,
            uiUnderstanding: nil
        )
    }

    public static func combinedSummary(
        screen: ScreenContext,
        surroundings: SurroundingsSnapshot?,
        uiUnderstanding: UIUnderstandingSnapshot?
    ) -> String {
        var parts = [screen.spokenSummary]

        if let uiUnderstanding {
            parts.append(uiUnderstanding.spokenSummary)
        }

        guard let surroundings, surroundings.hasContent else {
            return parts.joined(separator: " ")
        }

        parts.append(surroundings.spokenSummary)
        return parts.joined(separator: " ")
    }
}

public enum GuidancePlanner {
    public static func nextStep(for form: TransferFormState) -> GuidanceStep {
        if form.canSubmit {
            return GuidanceStep(
                field: .acknowledgment,
                title: "Ready for review",
                instruction: "All required fields are complete. You can open the review screen now.",
                urgency: .ready
            )
        }

        let nextField = form.nextIncompleteField ?? .acknowledgment
        let urgency: GuidanceUrgency = form.warnings.isEmpty ? .normal : .caution

        return GuidanceStep(
            field: nextField,
            title: nextField.title,
            instruction: nextField.requirementHint,
            urgency: urgency
        )
    }

    public static func actionPlan(
        for snapshot: UIUnderstandingSnapshot,
        mode: GuidanceMode = .confidence,
        continuity: GuidanceContinuitySnapshot? = nil
    ) -> GuidanceActionPlan {
        var steps: [GuidanceActionPlanStep] = []
        var recoverySteps: [GuidanceActionPlanStep] = []

        let header = snapshot.sections.first(where: { $0.kind == .header })
        let formFields = snapshot.sections.first(where: { $0.kind == .formFields })
        let warningSection = snapshot.sections.first(where: { $0.kind == .warnings })
        let bottomActions = snapshot.sections.first(where: { $0.kind == .bottomActions })
        let keyRelationship = snapshot.relationships.first

        if let continuity, continuity.shouldOfferResume {
            steps.append(
                GuidanceActionPlanStep(
                    title: "Resume context",
                    instruction: continuity.continuitySummary
                )
            )
        }

        if let header {
            steps.append(
                GuidanceActionPlanStep(
                    title: "Start at header",
                    instruction: mode == .fastTrack
                        ? "Use the \(header.title.lowercased()) section only as a quick orientation check."
                        : "Start in the \(header.title.lowercased()) section to confirm you are on the expected screen."
                )
            )
        }

        if let formFields {
            let focusField = formFields.elementTitles.first ?? "the first field"
            steps.append(
                GuidanceActionPlanStep(
                    title: "Move through fields",
                    instruction: instructionForFormSection(
                        formFields,
                        focusField: focusField,
                        mode: mode
                    )
                )
            )
        }

        if let keyRelationship, mode != .fastTrack {
            steps.append(
                GuidanceActionPlanStep(
                    title: "Use spatial cue",
                    instruction: "Use a spatial cue: \(keyRelationship.spokenDescription)"
                )
            )
        }

        if let warningSection, mode == .confidence || !snapshot.inferredIssues.isEmpty {
            let warningTarget = warningSection.elementTitles.first ?? "the warning details"
            recoverySteps.append(
                GuidanceActionPlanStep(
                    title: "Resolve warning",
                    instruction: "Pause at the \(warningSection.title.lowercased()) section and verify \(warningTarget) before continuing."
                )
            )
        }

        if !snapshot.inferredIssues.isEmpty {
            recoverySteps.append(
                GuidanceActionPlanStep(
                    title: "Recovery check",
                    instruction: "If you lose context, return to the header, then resume from the first incomplete field before using the primary action."
                )
            )
        }

        if let bottomActions {
            let actionTitle = bottomActions.elementTitles.first ?? snapshot.primaryActionTitle
            steps.append(
                GuidanceActionPlanStep(
                    title: "Finish at action area",
                    instruction: instructionForBottomAction(
                        bottomActions,
                        actionTitle: actionTitle,
                        mode: mode
                    )
                )
            )
        }

        if steps.isEmpty {
            steps.append(
                GuidanceActionPlanStep(
                    title: "Explore screen",
                    instruction: "Explore the visible screen from top to bottom and listen for the next available action."
                )
            )
        }

        return GuidanceActionPlan(
            title: "Guided action plan",
            mode: mode,
            steps: prioritizedSteps(steps, mode: mode),
            recoverySteps: mergedRecoverySteps(
                recoverySteps,
                continuity: continuity,
                mode: mode
            ),
            checkpointSummary: checkpointSummary(
                header: header,
                formFields: formFields,
                bottomActions: bottomActions,
                mode: mode,
                confidence: snapshot.confidence
            )
        )
    }

    private static func prioritizedSteps(
        _ steps: [GuidanceActionPlanStep],
        mode: GuidanceMode
    ) -> [GuidanceActionPlanStep] {
        switch mode {
        case .concise:
            return Array(steps.prefix(3))
        case .confidence:
            return steps
        case .fastTrack:
            return steps.filter { step in
                step.title != "Use spatial cue"
            }
        }
    }

    private static func mergedRecoverySteps(
        _ steps: [GuidanceActionPlanStep],
        continuity: GuidanceContinuitySnapshot?,
        mode: GuidanceMode
    ) -> [GuidanceActionPlanStep] {
        var merged = steps

        if let interruptionRecovery = continuity?.interruptionRecovery {
            merged.insert(
                GuidanceActionPlanStep(
                    title: "Resume after interruption",
                    instruction: interruptionRecovery
                ),
                at: 0
            )
        }

        if mode == .fastTrack {
            return Array(merged.prefix(1))
        }

        return merged
    }

    private static func instructionForFormSection(
        _ section: UISectionDescriptor,
        focusField: String,
        mode: GuidanceMode
    ) -> String {
        switch mode {
        case .concise:
            return "Move into the \(section.title.lowercased()) section and begin with \(focusField)."
        case .confidence:
            return "Move into the \(section.title.lowercased()) section, begin with \(focusField), and confirm each field before advancing."
        case .fastTrack:
            return "Jump straight to \(focusField) in the \(section.title.lowercased()) section."
        }
    }

    private static func instructionForBottomAction(
        _ section: UISectionDescriptor,
        actionTitle: String,
        mode: GuidanceMode
    ) -> String {
        switch mode {
        case .concise:
            return "Continue to the \(section.title.lowercased()) section and look for \(actionTitle)."
        case .confidence:
            return "Continue to the \(section.title.lowercased()) section, confirm the form feels complete, then activate \(actionTitle)."
        case .fastTrack:
            return "When the required field is complete, move directly to \(actionTitle) in the \(section.title.lowercased()) section."
        }
    }

    private static func checkpointSummary(
        header: UISectionDescriptor?,
        formFields: UISectionDescriptor?,
        bottomActions: UISectionDescriptor?,
        mode: GuidanceMode,
        confidence: Double
    ) -> String {
        let confidencePercent = Int((confidence * 100).rounded())
        let headerTitle = header?.title.lowercased() ?? "screen header"
        let formTitle = formFields?.title.lowercased() ?? "main form"
        let actionTitle = bottomActions?.title.lowercased() ?? "action area"

        switch mode {
        case .concise:
            return "Use \(headerTitle), then \(formTitle), then \(actionTitle). Confidence is \(confidencePercent) percent."
        case .confidence:
            return "Follow a three-stage route through \(headerTitle), \(formTitle), and \(actionTitle). Estimated understanding confidence is \(confidencePercent) percent."
        case .fastTrack:
            return "Fast route active. Skip to \(formTitle) and finish in \(actionTitle) after a quick check of \(headerTitle)."
        }
    }
}

public enum GuidanceContinuityEngine {
    public static func update(
        previous: GuidanceContinuitySnapshot?,
        context: ScreenContext,
        uiUnderstanding: UIUnderstandingSnapshot,
        lastFocusedField: FormField?
    ) -> GuidanceContinuitySnapshot {
        let resumeField = context.nextField ?? lastFocusedField
        let transition = inferTransition(
            previous: previous,
            context: context,
            uiUnderstanding: uiUnderstanding,
            resumeField: resumeField
        )

        let continuitySummary = makeContinuitySummary(
            previous: previous,
            context: context,
            uiUnderstanding: uiUnderstanding,
            resumeField: resumeField,
            transition: transition
        )

        let interruptionRecovery = makeInterruptionRecovery(
            previous: previous,
            context: context,
            resumeField: resumeField
        )

        return GuidanceContinuitySnapshot(
            currentScreenTitle: context.title,
            currentScreenKind: uiUnderstanding.screenKind,
            lastFocusedField: lastFocusedField,
            resumeField: resumeField,
            transition: transition,
            completedFields: context.completedFields,
            continuitySummary: continuitySummary,
            interruptionRecovery: interruptionRecovery
        )
    }

    private static func inferTransition(
        previous: GuidanceContinuitySnapshot?,
        context: ScreenContext,
        uiUnderstanding: UIUnderstandingSnapshot,
        resumeField: FormField?
    ) -> GuidanceTransition {
        guard let previous else {
            return .initial
        }

        if context.completedFields > previous.completedFields && context.nextField == nil {
            return .readyForReview
        }

        if previous.currentScreenKind != uiUnderstanding.screenKind {
            return .redirected
        }

        if previous.lastFocusedField != resumeField {
            return .resumed
        }

        if context.completedFields > previous.completedFields {
            return .progressing
        }

        return .resumed
    }

    private static func makeContinuitySummary(
        previous: GuidanceContinuitySnapshot?,
        context: ScreenContext,
        uiUnderstanding: UIUnderstandingSnapshot,
        resumeField: FormField?,
        transition: GuidanceTransition
    ) -> String {
        let fieldSummary = resumeField?.guidanceLabel ?? "the primary action"

        switch transition {
        case .initial:
            return "Starting fresh on this \(uiUnderstanding.screenKind.spokenLabel). Begin with \(fieldSummary)."
        case .progressing:
            return "Progress saved. Resume on \(fieldSummary) after completing \(context.completedFields) of \(context.totalFields) steps."
        case .resumed:
            return "You were previously working on \(fieldSummary). Resume there instead of starting from the top."
        case .redirected:
            let previousLabel = previous?.currentScreenKind.spokenLabel ?? "previous screen"
            return "Context changed from \(previousLabel) to \(uiUnderstanding.screenKind.spokenLabel). Reorient, then continue at \(fieldSummary)."
        case .readyForReview:
            return "Your prior progress is intact and all required steps look complete. You can move to the review action."
        }
    }

    private static func makeInterruptionRecovery(
        previous: GuidanceContinuitySnapshot?,
        context: ScreenContext,
        resumeField: FormField?
    ) -> String? {
        guard let previous else {
            return nil
        }

        if previous.completedFields == context.completedFields,
           let resumeField {
            return "If you were interrupted, return to \(resumeField.guidanceLabel) and confirm the last entered value before continuing."
        }

        return nil
    }
}

public enum GuidanceMissionPlanner {
    public static func missionPlan(
        mission: GuidanceMission = .completeTransfer,
        context: ScreenContext,
        continuity: GuidanceContinuitySnapshot,
        hasReviewed: Bool,
        hasSubmitted: Bool
    ) -> GuidanceMissionPlan {
        let currentMilestone = currentMilestone(
            context: context,
            hasReviewed: hasReviewed,
            hasSubmitted: hasSubmitted
        )

        let steps = MissionMilestone.allCases.map { milestone in
            MissionStepStatus(
                id: milestone,
                isCompleted: isCompleted(
                    milestone: milestone,
                    currentMilestone: currentMilestone,
                    hasSubmitted: hasSubmitted
                ),
                isCurrent: milestone == currentMilestone,
                instruction: instruction(
                    for: milestone,
                    context: context,
                    continuity: continuity
                )
            )
        }

        let summary = "Mission: \(mission.title). Current milestone is \(currentMilestone.title.lowercased()). \(continuity.continuitySummary)"

        return GuidanceMissionPlan(
            mission: mission,
            currentMilestone: currentMilestone,
            steps: steps,
            summary: summary
        )
    }

    private static func currentMilestone(
        context: ScreenContext,
        hasReviewed: Bool,
        hasSubmitted: Bool
    ) -> MissionMilestone {
        if hasSubmitted {
            return .confirmSubmission
        }
        if hasReviewed || context.primaryActionTitle.lowercased().contains("review") {
            return .reviewTransfer
        }
        if context.completedFields > 0 {
            return .completeForm
        }
        return .enterFlow
    }

    private static func isCompleted(
        milestone: MissionMilestone,
        currentMilestone: MissionMilestone,
        hasSubmitted: Bool
    ) -> Bool {
        if hasSubmitted {
            return true
        }

        let order = MissionMilestone.allCases
        guard
            let milestoneIndex = order.firstIndex(of: milestone),
            let currentIndex = order.firstIndex(of: currentMilestone)
        else {
            return false
        }

        return milestoneIndex < currentIndex
    }

    private static func instruction(
        for milestone: MissionMilestone,
        context: ScreenContext,
        continuity: GuidanceContinuitySnapshot
    ) -> String {
        switch milestone {
        case .enterFlow:
            return "Confirm you are on the expected transfer screen and orient with the header."
        case .completeForm:
            let target = continuity.resumeField?.guidanceLabel ?? context.nextField?.guidanceLabel ?? "the next required field"
            return "Work through the form and resume at \(target)."
        case .reviewTransfer:
            return "Open the review step and verify recipient, account, amount, and note."
        case .confirmSubmission:
            return "Activate submit only after the review details sound correct."
        }
    }
}

public enum GuidanceTrustEngine {
    public static func evaluate(
        uiUnderstanding: UIUnderstandingSnapshot,
        continuity: GuidanceContinuitySnapshot,
        mission: GuidanceMissionPlan,
        hasVisualVerification: Bool,
        surroundings: SurroundingsSnapshot?
    ) -> GuidanceTrustSnapshot {
        let confidencePercent = Int((uiUnderstanding.confidence * 100).rounded())
        var reasons: [String] = []

        if uiUnderstanding.confidence < 0.7 {
            reasons.append("UI inference confidence is below the preferred threshold.")
        }

        if !uiUnderstanding.inferredIssues.isEmpty {
            reasons.append("The screen still has inferred friction points.")
        }

        if continuity.transition == .redirected {
            reasons.append("The flow changed screens recently, so orientation may need re-checking.")
        }

        if !hasVisualVerification {
            reasons.append("No screenshot verification has been run for this state yet.")
        }

        if let surroundings, !surroundings.hasContent {
            reasons.append("No surrounding cues are currently available.")
        }

        let level: GuidanceTrustLevel
        if confidencePercent >= 85 && reasons.count <= 1 {
            level = .high
        } else if confidencePercent >= 65 && reasons.count <= 3 {
            level = .medium
        } else {
            level = .low
        }

        let fallback: GuidanceFallbackAction
        switch level {
        case .high:
            fallback = .continueCurrentGuidance
        case .medium:
            fallback = hasVisualVerification ? .returnToLastConfirmedMilestone : .switchToScreenshotAnalysis
        case .low:
            if !hasVisualVerification {
                fallback = .switchToScreenshotAnalysis
            } else if surroundings?.hasContent == true {
                fallback = .verifyWithSurroundingsScan
            } else {
                fallback = .returnToLastConfirmedMilestone
            }
        }

        let summary = "Trust is \(level.title.lowercased()) at \(confidencePercent) percent during \(mission.currentMilestone.title.lowercased()). Recommended fallback: \(fallback.instruction)"

        return GuidanceTrustSnapshot(
            level: level,
            confidencePercent: confidencePercent,
            summary: summary,
            reasons: reasons,
            recommendedFallback: fallback
        )
    }
}
