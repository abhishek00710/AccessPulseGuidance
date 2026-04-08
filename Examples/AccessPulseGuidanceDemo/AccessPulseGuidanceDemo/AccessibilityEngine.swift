import AVFoundation
import AccessPulseAccessibilityKit
import Combine
import SwiftUI
import UIKit

@MainActor
final class AccessibilityEngine: ObservableObject {
    private let synthesizer = AVSpeechSynthesizer()
    private let haptics = UINotificationFeedbackGenerator()

    @Published var lastAnnouncement = ""
    @Published var lastSummary = ""
    @Published var lastSurroundingsSummary = ""
    @Published var lastUIUnderstandingSummary = ""
    @Published var lastActionPlanSummary = ""
    @Published var lastGuidanceMode = GuidanceMode.confidence
    @Published var lastTrustSummary = ""
    @Published var voiceGuidanceEnabled = true
    @Published var hapticsEnabled = true

    func summarize(_ context: ScreenContext) -> String {
        let summary = context.spokenSummary
        lastSummary = summary
        return summary
    }

    func announceSummary(for context: ScreenContext) {
        let summary = summarize(context)
        announce(summary, kind: .summary)
    }

    func summarize(_ surroundings: SurroundingsSnapshot) -> String {
        let summary = surroundings.spokenSummary
        lastSurroundingsSummary = summary
        return summary
    }

    func summarize(_ uiUnderstanding: UIUnderstandingSnapshot) -> String {
        let summary = uiUnderstanding.spokenSummary
        lastUIUnderstandingSummary = summary
        return summary
    }

    func announceActionPlan(_ plan: GuidanceActionPlan) {
        lastGuidanceMode = plan.mode
        lastActionPlanSummary = plan.spokenSummary
        announce(plan.spokenSummary, kind: .guidance)
    }

    func announceTrust(_ trust: GuidanceTrustSnapshot) {
        lastTrustSummary = trust.summary
        announce(trust.summary, kind: .guidance)
    }

    func announceCombinedSummary(
        for context: ScreenContext,
        surroundings: SurroundingsSnapshot?,
        uiUnderstanding: UIUnderstandingSnapshot? = nil
    ) {
        let summary = AccessibilityNarrativeComposer.combinedSummary(
            screen: context,
            surroundings: surroundings,
            uiUnderstanding: uiUnderstanding
        )
        lastSummary = summary
        if let surroundings {
            lastSurroundingsSummary = surroundings.spokenSummary
        }
        if let uiUnderstanding {
            lastUIUnderstandingSummary = uiUnderstanding.spokenSummary
        }
        announce(summary, kind: .summary)
    }

    func guide(to field: FormField, reason: String? = nil, surroundings: SurroundingsSnapshot? = nil) {
        var message = "Next step: \(field.guidanceLabel)."
        if let surroundings, let note = surroundings.safetyNotes.first {
            message += " \(note)"
        }
        if let reason {
            message += " \(reason)"
        }
        announce(message, kind: .guidance)
    }

    func confirm(_ message: String) {
        announce(message, kind: .confirmation)
    }

    private func announce(_ message: String, kind: AnnouncementKind) {
        lastAnnouncement = message

        if voiceGuidanceEnabled {
            let utterance = AVSpeechUtterance(string: message)
            utterance.rate = 0.5
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")

            if synthesizer.isSpeaking {
                synthesizer.stopSpeaking(at: .immediate)
            }

            synthesizer.speak(utterance)
        } else {
            UIAccessibility.post(notification: .announcement, argument: message)
        }

        if hapticsEnabled {
            haptics.notificationOccurred(kind.feedbackType)
        }
    }
}

private enum AnnouncementKind {
    case summary
    case guidance
    case confirmation

    var feedbackType: UINotificationFeedbackGenerator.FeedbackType {
        switch self {
        case .summary:
            return .success
        case .guidance:
            return .warning
        case .confirmation:
            return .success
        }
    }
}
