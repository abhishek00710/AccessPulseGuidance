import Foundation

public struct ScreenContext: Equatable, Sendable {
    public let title: String
    public let purpose: String
    public let completedFields: Int
    public let totalFields: Int
    public let nextField: FormField?
    public let primaryActionTitle: String
    public let warnings: [String]

    public init(
        title: String,
        purpose: String,
        completedFields: Int,
        totalFields: Int,
        nextField: FormField?,
        primaryActionTitle: String,
        warnings: [String]
    ) {
        self.title = title
        self.purpose = purpose
        self.completedFields = completedFields
        self.totalFields = totalFields
        self.nextField = nextField
        self.primaryActionTitle = primaryActionTitle
        self.warnings = warnings
    }

    public var spokenSummary: String {
        ScreenSummaryFormatter.makeSummary(
            title: title,
            purpose: purpose,
            completedFields: completedFields,
            totalFields: totalFields,
            nextField: nextField,
            primaryActionTitle: primaryActionTitle,
            warnings: warnings
        )
    }
}

public struct SurroundingsSnapshot: Equatable, Sendable {
    public let recognizedText: [String]
    public let detectedObjects: [DetectedObject]
    public let detectedPeopleCount: Int
    public let safetyNotes: [String]
    public let captureMode: SurroundingsCaptureMode

    public init(
        recognizedText: [String],
        detectedObjects: [DetectedObject],
        detectedPeopleCount: Int,
        safetyNotes: [String],
        captureMode: SurroundingsCaptureMode
    ) {
        self.recognizedText = recognizedText
        self.detectedObjects = detectedObjects
        self.detectedPeopleCount = detectedPeopleCount
        self.safetyNotes = safetyNotes
        self.captureMode = captureMode
    }

    public static let empty = SurroundingsSnapshot(
        recognizedText: [],
        detectedObjects: [],
        detectedPeopleCount: 0,
        safetyNotes: [],
        captureMode: .unavailable
    )

    public var hasContent: Bool {
        !recognizedText.isEmpty || !detectedObjects.isEmpty || detectedPeopleCount > 0 || !safetyNotes.isEmpty
    }

    public var spokenSummary: String {
        SurroundingsSummaryFormatter.makeSummary(snapshot: self)
    }
}

public struct DetectedObject: Equatable, Sendable {
    public let label: String
    public let confidence: Double
    public let source: DetectionSource

    public init(label: String, confidence: Double, source: DetectionSource) {
        self.label = label
        self.confidence = confidence
        self.source = source
    }
}

public enum DetectionSource: String, Equatable, Sendable {
    case visionImageClassifier
    case heuristic
}

public enum SurroundingsCaptureMode: String, Equatable, Sendable {
    case liveCamera
    case demoPreview
    case unavailable
}

public enum FormField: String, CaseIterable, Identifiable, Sendable {
    case recipient
    case accountNumber
    case amount
    case note
    case acknowledgment

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .recipient:
            return "Recipient"
        case .accountNumber:
            return "Account Number"
        case .amount:
            return "Amount"
        case .note:
            return "Transfer Note"
        case .acknowledgment:
            return "Terms Acknowledgment"
        }
    }

    public var guidanceLabel: String {
        switch self {
        case .recipient:
            return "the recipient picker"
        case .accountNumber:
            return "the account number field"
        case .amount:
            return "the amount field"
        case .note:
            return "the transfer note field"
        case .acknowledgment:
            return "the acknowledgment toggle"
        }
    }

    public var requirementHint: String {
        switch self {
        case .recipient:
            return "Choose who will receive the transfer."
        case .accountNumber:
            return "Enter the destination account number."
        case .amount:
            return "Enter the amount to send."
        case .note:
            return "Add context for the transfer."
        case .acknowledgment:
            return "Confirm that the payment details are correct."
        }
    }
}

public struct TransferFormState: Equatable, Sendable {
    public var recipient: String
    public var accountNumber: String
    public var amount: String
    public var note: String
    public var isAcknowledged: Bool

    public init(
        recipient: String = "",
        accountNumber: String = "",
        amount: String = "",
        note: String = "",
        isAcknowledged: Bool = false
    ) {
        self.recipient = recipient
        self.accountNumber = accountNumber
        self.amount = amount
        self.note = note
        self.isAcknowledged = isAcknowledged
    }

    public var nextIncompleteField: FormField? {
        if recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .recipient }
        if accountNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .accountNumber }
        if amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .amount }
        if note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .note }
        if !isAcknowledged { return .acknowledgment }
        return nil
    }

    public var completedFields: Int {
        var total = 0
        if !recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { total += 1 }
        if !accountNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { total += 1 }
        if !amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { total += 1 }
        if !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { total += 1 }
        if isAcknowledged { total += 1 }
        return total
    }

    public var warnings: [String] {
        var warnings: [String] = []
        if !accountNumber.isEmpty && accountNumber.count < 8 {
            warnings.append("account number looks too short")
        }

        if let value = Decimal(string: amount), value > 5000 {
            warnings.append("high value transfer")
        } else if !amount.isEmpty && Decimal(string: amount) == nil {
            warnings.append("amount is not valid")
        }

        return warnings
    }

    public var context: ScreenContext {
        ScreenContext(
            title: "Transfer assistant",
            purpose: "This screen helps you complete a secure money transfer with spoken guidance.",
            completedFields: completedFields,
            totalFields: FormField.allCases.count,
            nextField: nextIncompleteField,
            primaryActionTitle: canSubmit ? "Review transfer" : "Continue filling the form",
            warnings: warnings
        )
    }

    public var canSubmit: Bool {
        nextIncompleteField == nil && warnings.isEmpty
    }
}

public enum SurroundingsAnalyzer {
    public static func makeSnapshot(
        recognizedText: [String],
        detectedObjects: [DetectedObject],
        peopleCount: Int,
        captureMode: SurroundingsCaptureMode
    ) -> SurroundingsSnapshot {
        let cleanedText = recognizedText
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let joinedText = cleanedText.joined(separator: " ").lowercased()
        var resolvedObjects = detectedObjects
        var safetyNotes: [String] = []

        if !cleanedText.isEmpty && !resolvedObjects.contains(where: { $0.label == "document" }) {
            resolvedObjects.append(DetectedObject(label: "document", confidence: 0.55, source: .heuristic))
        }

        if joinedText.contains("account") || joinedText.contains("routing") || joinedText.contains("transfer") {
            resolvedObjects.append(DetectedObject(label: "financial form", confidence: 0.62, source: .heuristic))
        }

        if joinedText.contains("tap") || joinedText.contains("insert") || joinedText.contains("card") {
            resolvedObjects.append(DetectedObject(label: "payment terminal", confidence: 0.61, source: .heuristic))
        }

        if joinedText.contains("exit") || joinedText.contains("gate") || joinedText.contains("elevator") {
            resolvedObjects.append(DetectedObject(label: "wayfinding sign", confidence: 0.66, source: .heuristic))
            safetyNotes.append("Nearby signage may help with orientation.")
        }

        if joinedText.contains("$") || joinedText.contains("total") || joinedText.contains("balance") {
            resolvedObjects.append(DetectedObject(label: "pricing or balance details", confidence: 0.58, source: .heuristic))
        }

        if peopleCount > 0 {
            safetyNotes.append(
                peopleCount == 1
                    ? "One person is nearby, so keep awareness of movement around you."
                    : "\(peopleCount) people are nearby, so keep awareness of movement around you."
            )
        }

        if cleanedText.isEmpty && peopleCount == 0 && captureMode == .unavailable {
            safetyNotes.append("Camera access is unavailable, so only on-screen guidance is active.")
        }

        return SurroundingsSnapshot(
            recognizedText: Array(cleanedText.prefix(3)),
            detectedObjects: uniquedObjects(Array(resolvedObjects.prefix(6))),
            detectedPeopleCount: peopleCount,
            safetyNotes: uniqued(Array(safetyNotes.prefix(3))),
            captureMode: captureMode
        )
    }

    private static func uniqued(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }

    private static func uniquedObjects(_ values: [DetectedObject]) -> [DetectedObject] {
        var bestByLabel: [String: DetectedObject] = [:]
        for value in values {
            if let current = bestByLabel[value.label], current.confidence >= value.confidence {
                continue
            }
            bestByLabel[value.label] = value
        }

        return bestByLabel.values
            .sorted { lhs, rhs in
                if lhs.confidence == rhs.confidence {
                    return lhs.label < rhs.label
                }
                return lhs.confidence > rhs.confidence
            }
    }
}
