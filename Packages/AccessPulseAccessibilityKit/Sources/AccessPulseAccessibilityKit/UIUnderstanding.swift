import Foundation

public struct UIUnderstandingSnapshot: Equatable, Sendable {
    public let screenKind: UIScreenKind
    public let summary: String
    public let primaryActionTitle: String
    public let detectedElements: [UIElementDescriptor]
    public let sections: [UISectionDescriptor]
    public let readingOrder: [String]
    public let relationships: [ElementRelationship]
    public let inferredIssues: [String]
    public let confidence: Double

    public init(
        screenKind: UIScreenKind,
        summary: String,
        primaryActionTitle: String,
        detectedElements: [UIElementDescriptor],
        sections: [UISectionDescriptor] = [],
        readingOrder: [String] = [],
        relationships: [ElementRelationship] = [],
        inferredIssues: [String],
        confidence: Double
    ) {
        self.screenKind = screenKind
        self.summary = summary
        self.primaryActionTitle = primaryActionTitle
        self.detectedElements = detectedElements
        self.sections = sections
        self.readingOrder = readingOrder
        self.relationships = relationships
        self.inferredIssues = inferredIssues
        self.confidence = confidence
    }

    public var spokenSummary: String {
        UIUnderstandingSummaryFormatter.makeSummary(snapshot: self)
    }
}

public enum UIScreenKind: String, Equatable, Sendable {
    case transferForm
    case review
    case login
    case genericForm
    case unknown

    public var spokenLabel: String {
        switch self {
        case .transferForm:
            return "transfer form"
        case .review:
            return "review screen"
        case .login:
            return "login screen"
        case .genericForm:
            return "form screen"
        case .unknown:
            return "screen"
        }
    }
}

public struct UIElementDescriptor: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let role: UIElementRole
    public let stateDescription: String?
    public let isPrimaryCandidate: Bool

    public init(
        id: String,
        title: String,
        role: UIElementRole,
        stateDescription: String? = nil,
        isPrimaryCandidate: Bool = false
    ) {
        self.id = id
        self.title = title
        self.role = role
        self.stateDescription = stateDescription
        self.isPrimaryCandidate = isPrimaryCandidate
    }
}

public struct ElementRelationship: Equatable, Sendable, Identifiable {
    public let id: String
    public let sourceTitle: String
    public let targetTitle: String
    public let relation: SpatialRelation

    public init(
        id: String = UUID().uuidString,
        sourceTitle: String,
        targetTitle: String,
        relation: SpatialRelation
    ) {
        self.id = id
        self.sourceTitle = sourceTitle
        self.targetTitle = targetTitle
        self.relation = relation
    }

    public var spokenDescription: String {
        "\(sourceTitle) is \(relation.spokenLabel) \(targetTitle)."
    }
}

public struct UISectionDescriptor: Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: UISectionKind
    public let title: String
    public let elementTitles: [String]

    public init(
        id: String = UUID().uuidString,
        kind: UISectionKind,
        title: String,
        elementTitles: [String]
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.elementTitles = elementTitles
    }

    public var spokenDescription: String {
        if elementTitles.isEmpty {
            return "\(title) section detected."
        }
        return "\(title) section includes \(elementTitles.joined(separator: ", "))."
    }
}

public enum UISectionKind: String, Equatable, Sendable {
    case header
    case formFields
    case warnings
    case bottomActions
    case groupedContent

    public var spokenLabel: String {
        switch self {
        case .header:
            return "header"
        case .formFields:
            return "form fields"
        case .warnings:
            return "warnings"
        case .bottomActions:
            return "bottom actions"
        case .groupedContent:
            return "grouped content"
        }
    }
}

public enum SpatialRelation: String, Equatable, Sendable {
    case below
    case above
    case leftOf
    case rightOf
    case follows

    public var spokenLabel: String {
        switch self {
        case .below:
            return "below"
        case .above:
            return "above"
        case .leftOf:
            return "to the left of"
        case .rightOf:
            return "to the right of"
        case .follows:
            return "after"
        }
    }
}

public enum UIElementRole: String, Equatable, Sendable {
    case heading
    case input
    case toggle
    case button
    case warning
    case status

    public var spokenLabel: String {
        switch self {
        case .heading:
            return "heading"
        case .input:
            return "input"
        case .toggle:
            return "toggle"
        case .button:
            return "button"
        case .warning:
            return "warning"
        case .status:
            return "status"
        }
    }
}

public enum UIUnderstandingEngine {
    public static func analyze(
        context: ScreenContext,
        form: TransferFormState
    ) -> UIUnderstandingSnapshot {
        let screenKind = inferScreenKind(context: context)
        let elements = detectElements(context: context, form: form)
        let sections = inferSections(from: elements)
        let readingOrder = elements.map(\.title)
        let relationships = inferRelationships(from: elements)
        let issues = inferIssues(context: context, form: form)
        let confidence = estimateConfidence(context: context, elements: elements, issues: issues)
        let summary = buildSummary(
            screenKind: screenKind,
            context: context,
            form: form,
            elements: elements,
            sections: sections,
            readingOrder: readingOrder,
            relationships: relationships,
            issues: issues
        )

        return UIUnderstandingSnapshot(
            screenKind: screenKind,
            summary: summary,
            primaryActionTitle: context.primaryActionTitle,
            detectedElements: elements,
            sections: sections,
            readingOrder: readingOrder,
            relationships: relationships,
            inferredIssues: issues,
            confidence: confidence
        )
    }

    private static func inferScreenKind(context: ScreenContext) -> UIScreenKind {
        let combined = "\(context.title) \(context.purpose)".lowercased()
        if combined.contains("transfer") {
            return .transferForm
        }
        if combined.contains("review") || combined.contains("confirm") {
            return .review
        }
        if combined.contains("login") || combined.contains("sign in") {
            return .login
        }
        if combined.contains("form") {
            return .genericForm
        }
        return .unknown
    }

    private static func detectElements(
        context: ScreenContext,
        form: TransferFormState
    ) -> [UIElementDescriptor] {
        var elements: [UIElementDescriptor] = [
            UIElementDescriptor(
                id: "screen-title",
                title: context.title,
                role: .heading
            ),
            UIElementDescriptor(
                id: FormField.recipient.id,
                title: FormField.recipient.title,
                role: .input,
                stateDescription: form.recipient.isEmpty ? "empty" : "selected \(form.recipient)"
            ),
            UIElementDescriptor(
                id: FormField.accountNumber.id,
                title: FormField.accountNumber.title,
                role: .input,
                stateDescription: form.accountNumber.isEmpty ? "empty" : "entered"
            ),
            UIElementDescriptor(
                id: FormField.amount.id,
                title: FormField.amount.title,
                role: .input,
                stateDescription: form.amount.isEmpty ? "empty" : "entered"
            ),
            UIElementDescriptor(
                id: FormField.note.id,
                title: FormField.note.title,
                role: .input,
                stateDescription: form.note.isEmpty ? "empty" : "entered"
            ),
            UIElementDescriptor(
                id: FormField.acknowledgment.id,
                title: FormField.acknowledgment.title,
                role: .toggle,
                stateDescription: form.isAcknowledged ? "on" : "off"
            ),
            UIElementDescriptor(
                id: "primary-action",
                title: context.primaryActionTitle,
                role: .button,
                stateDescription: form.canSubmit ? "available" : "waiting for required steps",
                isPrimaryCandidate: true
            )
        ]

        if let nextField = context.nextField {
            elements.append(
                UIElementDescriptor(
                    id: "next-step",
                    title: nextField.title,
                    role: .status,
                    stateDescription: "next required step"
                )
            )
        }

        for warning in context.warnings {
            elements.append(
                UIElementDescriptor(
                    id: "warning-\(warning)",
                    title: warning.capitalized,
                    role: .warning
                )
            )
        }

        return elements
    }

    private static func inferIssues(
        context: ScreenContext,
        form: TransferFormState
    ) -> [String] {
        var issues: [String] = []

        if context.nextField != nil {
            issues.append("The primary action is present before all required inputs are complete, so guidance should keep users anchored on the next field.")
        }

        if !form.warnings.isEmpty {
            issues.append("Validation warnings are active, which means the interface needs extra confirmation cues before submission.")
        }

        if form.note.isEmpty {
            issues.append("The screen includes a multiline note field that may be visually clear but can still require extra spoken orientation.")
        }

        return Array(issues.prefix(3))
    }

    private static func estimateConfidence(
        context: ScreenContext,
        elements: [UIElementDescriptor],
        issues: [String]
    ) -> Double {
        var score = 0.45
        if !context.title.isEmpty { score += 0.15 }
        if context.totalFields > 0 { score += 0.15 }
        if elements.count >= 5 { score += 0.15 }
        if !issues.isEmpty { score += 0.05 }
        if context.nextField != nil { score += 0.05 }
        return min(score, 0.95)
    }

    private static func inferRelationships(from elements: [UIElementDescriptor]) -> [ElementRelationship] {
        var relationships: [ElementRelationship] = []

        let orderedInputs = elements.filter { $0.role == .input }
        for pair in zip(orderedInputs, orderedInputs.dropFirst()) {
            relationships.append(
                ElementRelationship(
                    sourceTitle: pair.1.title,
                    targetTitle: pair.0.title,
                    relation: .below
                )
            )
        }

        if
            let primaryAction = elements.first(where: \.isPrimaryCandidate),
            let lastInput = orderedInputs.last
        {
            relationships.append(
                ElementRelationship(
                    sourceTitle: primaryAction.title,
                    targetTitle: lastInput.title,
                    relation: .below
                )
            )
        }

        return Array(relationships.prefix(4))
    }

    private static func inferSections(from elements: [UIElementDescriptor]) -> [UISectionDescriptor] {
        var sections: [UISectionDescriptor] = []

        let headerElements = elements.filter { $0.role == .heading }.map(\.title)
        if !headerElements.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .header,
                    title: "Header",
                    elementTitles: headerElements
                )
            )
        }

        let fieldElements = elements.filter { $0.role == .input || $0.role == .toggle }.map(\.title)
        if !fieldElements.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .formFields,
                    title: "Form fields",
                    elementTitles: fieldElements
                )
            )
        }

        let warningElements = elements.filter { $0.role == .warning }.map(\.title)
        if !warningElements.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .warnings,
                    title: "Warnings",
                    elementTitles: warningElements
                )
            )
        }

        let actionElements = elements.filter { $0.role == .button || $0.role == .status }.map(\.title)
        if !actionElements.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .bottomActions,
                    title: "Bottom actions",
                    elementTitles: actionElements
                )
            )
        }

        return sections
    }

    private static func buildSummary(
        screenKind: UIScreenKind,
        context: ScreenContext,
        form: TransferFormState,
        elements: [UIElementDescriptor],
        sections: [UISectionDescriptor],
        readingOrder: [String],
        relationships: [ElementRelationship],
        issues: [String]
    ) -> String {
        let primaryActionState = form.canSubmit ? "available now" : "not ready yet"
        var parts: [String] = [
            "UI understanding infers a \(screenKind.spokenLabel) with \(elements.count) meaningful elements.",
            "Primary action appears to be \(context.primaryActionTitle), and it is \(primaryActionState)."
        ]

        if let nextField = context.nextField {
            parts.append("The next likely required control is \(nextField.title).")
        }

        if !sections.isEmpty {
            parts.append("Screen zones include \(sections.map(\.title).joined(separator: ", ")).")
        }

        if !readingOrder.isEmpty {
            parts.append("Reading order begins with \(readingOrder.prefix(4).joined(separator: ", ")).")
        }

        if let firstRelationship = relationships.first {
            parts.append(firstRelationship.spokenDescription)
        }

        if !issues.isEmpty {
            parts.append("Attention areas include \(issues.joined(separator: " ")).")
        }

        return parts.joined(separator: " ")
    }
}

public enum UIUnderstandingSummaryFormatter {
    public static func makeSummary(snapshot: UIUnderstandingSnapshot) -> String {
        var parts = [snapshot.summary]
        if !snapshot.sections.isEmpty {
            parts.append("Section overview: \(snapshot.sections.map(\.spokenDescription).joined(separator: " "))")
        }
        if !snapshot.relationships.isEmpty {
            parts.append("Spatial guidance: \(snapshot.relationships.map(\.spokenDescription).joined(separator: " "))")
        }
        if !snapshot.inferredIssues.isEmpty {
            parts.append("Potential accessibility friction: \(snapshot.inferredIssues.joined(separator: " ")).")
        }
        parts.append("Confidence \(Int((snapshot.confidence * 100).rounded())) percent.")
        return parts.joined(separator: " ")
    }
}
