import Foundation

public struct UIScreenArtifact: Equatable, Sendable {
    public let canvasSize: UIScreenCanvasSize
    public let recognizedTextRegions: [RecognizedTextRegion]
    public let controlRegions: [VisualControlRegion]

    public init(
        canvasSize: UIScreenCanvasSize,
        recognizedTextRegions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion] = []
    ) {
        self.canvasSize = canvasSize
        self.recognizedTextRegions = recognizedTextRegions
        self.controlRegions = controlRegions
    }
}

public struct UIScreenCanvasSize: Equatable, Sendable {
    public let width: Double
    public let height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public struct RecognizedTextRegion: Equatable, Sendable, Identifiable {
    public let id: String
    public let text: String
    public let confidence: Double
    public let frame: NormalizedRect

    public init(
        id: String = UUID().uuidString,
        text: String,
        confidence: Double,
        frame: NormalizedRect
    ) {
        self.id = id
        self.text = text
        self.confidence = confidence
        self.frame = frame
    }
}

public struct NormalizedRect: Equatable, Sendable {
    public let minX: Double
    public let minY: Double
    public let width: Double
    public let height: Double

    public init(minX: Double, minY: Double, width: Double, height: Double) {
        self.minX = minX
        self.minY = minY
        self.width = width
        self.height = height
    }

    public var maxX: Double { minX + width }
    public var maxY: Double { minY + height }
    public var midX: Double { minX + (width / 2) }
    public var midY: Double { minY + (height / 2) }

    public func contains(_ other: NormalizedRect) -> Bool {
        other.minX >= minX &&
        other.maxX <= maxX &&
        other.minY >= minY &&
        other.maxY <= maxY
    }

    public func intersects(_ other: NormalizedRect) -> Bool {
        !(other.maxX < minX || other.minX > maxX || other.maxY < minY || other.minY > maxY)
    }
}

public struct VisualControlRegion: Equatable, Sendable, Identifiable {
    public let id: String
    public let frame: NormalizedRect
    public let confidence: Double
    public let kind: VisualControlKind

    public init(
        id: String = UUID().uuidString,
        frame: NormalizedRect,
        confidence: Double,
        kind: VisualControlKind
    ) {
        self.id = id
        self.frame = frame
        self.confidence = confidence
        self.kind = kind
    }
}

public enum VisualControlKind: String, Equatable, Sendable {
    case buttonCandidate
    case inputCandidate
    case cardCandidate
}

public enum VisualUIUnderstandingEngine {
    public static func analyze(artifact: UIScreenArtifact) -> UIUnderstandingSnapshot {
        let normalizedRegions = artifact.recognizedTextRegions
            .map { region in
                region.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : region
            }
            .compactMap { $0 }
            .sorted { lhs, rhs in
                if lhs.frame.minY == rhs.frame.minY {
                    return lhs.frame.minX < rhs.frame.minX
                }
                return lhs.frame.minY < rhs.frame.minY
            }
        let controlRegions = artifact.controlRegions.sorted { lhs, rhs in
            if lhs.frame.minY == rhs.frame.minY {
                return lhs.frame.minX < rhs.frame.minX
            }
            return lhs.frame.minY < rhs.frame.minY
        }

        let screenKind = inferScreenKind(from: normalizedRegions)
        let primaryAction = inferPrimaryAction(
            from: normalizedRegions,
            controlRegions: controlRegions
        )
        let elements = inferElements(
            from: normalizedRegions,
            controlRegions: controlRegions,
            primaryActionTitle: primaryAction
        )
        let sections = inferSections(
            regions: normalizedRegions,
            controlRegions: controlRegions,
            elements: elements,
            primaryActionTitle: primaryAction
        )
        let readingOrder = inferReadingOrder(from: normalizedRegions, elements: elements)
        let relationships = inferRelationships(
            regions: normalizedRegions,
            controlRegions: controlRegions,
            primaryActionTitle: primaryAction
        )
        let issues = inferIssues(
            from: normalizedRegions,
            controlRegions: controlRegions,
            primaryActionTitle: primaryAction
        )
        let summary = buildSummary(
            screenKind: screenKind,
            primaryActionTitle: primaryAction,
            elements: elements,
            sections: sections,
            readingOrder: readingOrder,
            relationships: relationships,
            issues: issues,
            controlRegionCount: controlRegions.count
        )
        let confidence = estimateConfidence(
            regions: normalizedRegions,
            controlRegions: controlRegions,
            elements: elements
        )

        return UIUnderstandingSnapshot(
            screenKind: screenKind,
            summary: summary,
            primaryActionTitle: primaryAction,
            detectedElements: elements,
            sections: sections,
            readingOrder: readingOrder,
            relationships: relationships,
            inferredIssues: issues,
            confidence: confidence
        )
    }

    private static func inferScreenKind(from regions: [RecognizedTextRegion]) -> UIScreenKind {
        let text = regions.map(\.text).joined(separator: " ").lowercased()
        if text.contains("transfer") || text.contains("account number") || text.contains("recipient") {
            return .transferForm
        }
        if text.contains("review") || text.contains("submit") || text.contains("confirm") {
            return .review
        }
        if text.contains("sign in") || text.contains("login") || text.contains("password") {
            return .login
        }
        if text.contains("amount") || text.contains("field") || text.contains("details") {
            return .genericForm
        }
        return .unknown
    }

    private static func inferPrimaryAction(
        from regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion]
    ) -> String {
        let candidates = regions.filter { region in
            let text = region.text.lowercased()
            return region.frame.minY > 0.55 && (
                text.contains("review") ||
                text.contains("continue") ||
                text.contains("submit") ||
                text.contains("confirm") ||
                text.contains("next")
            ) &&
            controlRegions.contains(where: { $0.kind == .buttonCandidate && $0.frame.intersects(region.frame) })
        }

        if let best = candidates.max(by: { lhs, rhs in
            if lhs.frame.minY == rhs.frame.minY {
                return lhs.confidence < rhs.confidence
            }
            return lhs.frame.minY < rhs.frame.minY
        }) {
            return best.text
        }

        if let unlabeledBottomButton = controlRegions
            .filter({ $0.kind == .buttonCandidate && $0.frame.minY > 0.68 })
            .max(by: { lhs, rhs in lhs.confidence < rhs.confidence }) {
            return unlabeledBottomButton.frame.minY > 0.8
                ? "Bottom action detected visually"
                : "Likely action detected visually"
        }

        return "Primary action not confidently inferred"
    }

    private static func inferElements(
        from regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion],
        primaryActionTitle: String
    ) -> [UIElementDescriptor] {
        var elements: [UIElementDescriptor] = []

        if let heading = regions.first(where: { $0.frame.minY < 0.22 && $0.text.count > 8 }) {
            elements.append(
                UIElementDescriptor(
                    id: "visual-heading",
                    title: heading.text,
                    role: .heading
                )
            )
        }

        for region in regions {
            let lowercased = region.text.lowercased()
            let overlappingControl = controlRegions.first(where: { $0.frame.intersects(region.frame) })

            if lowercased == primaryActionTitle.lowercased() {
                elements.append(
                    UIElementDescriptor(
                        id: "visual-primary-action",
                        title: region.text,
                        role: .button,
                        stateDescription: region.frame.minY > 0.55 ? "bottom action candidate" : "action candidate",
                        isPrimaryCandidate: true
                    )
                )
                continue
            }

            if lowercased.contains("recipient") ||
                lowercased.contains("account") ||
                lowercased.contains("amount") ||
                lowercased.contains("note") {
                elements.append(
                    UIElementDescriptor(
                        id: "visual-input-\(region.id)",
                        title: region.text,
                        role: .input,
                        stateDescription: overlappingControl?.kind == .inputCandidate
                            ? "field label aligned with visual input region"
                            : (region.frame.minY < 0.7 ? "field label candidate" : "lower field label candidate")
                    )
                )
            } else if lowercased.contains("confirm") || lowercased.contains("correct") {
                elements.append(
                    UIElementDescriptor(
                        id: "visual-toggle-\(region.id)",
                        title: region.text,
                        role: .toggle,
                        stateDescription: "consent or confirmation control"
                    )
                )
            } else if lowercased.contains("attention") || lowercased.contains("warning") || lowercased.contains("invalid") {
                elements.append(
                    UIElementDescriptor(
                        id: "visual-warning-\(region.id)",
                        title: region.text,
                        role: .warning
                    )
                )
            }
        }

        let unlabeledControls = controlRegions.filter { control in
            !regions.contains(where: { control.frame.intersects($0.frame) })
        }

        for control in unlabeledControls.prefix(4) {
            let role: UIElementRole
            let title: String
            let stateDescription: String

            switch control.kind {
            case .buttonCandidate:
                role = .button
                title = "Unlabeled action region"
                stateDescription = control.frame.minY > 0.65 ? "bottom button candidate" : "button candidate"
            case .inputCandidate:
                role = .input
                title = "Unlabeled input region"
                stateDescription = "field candidate without reliable text"
            case .cardCandidate:
                role = .status
                title = "Grouped content region"
                stateDescription = "container or card candidate"
            }

            elements.append(
                UIElementDescriptor(
                    id: "visual-control-\(control.id)",
                    title: title,
                    role: role,
                    stateDescription: stateDescription,
                    isPrimaryCandidate: control.kind == .buttonCandidate && control.frame.minY > 0.68
                )
            )
        }

        return deduplicate(elements).prefix(8).map { $0 }
    }

    private static func inferIssues(
        from regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion],
        primaryActionTitle: String
    ) -> [String] {
        var issues: [String] = []

        let hasPrimaryAction = primaryActionTitle != "Primary action not confidently inferred"
        if !hasPrimaryAction {
            issues.append("The visual scan could not confidently isolate a primary action, so users may need extra spoken orientation.")
        }

        let lowerTexts = regions.map { $0.text.lowercased() }
        if lowerTexts.contains(where: { $0.contains("account") }) && !lowerTexts.contains(where: { $0.contains("review") || $0.contains("submit") }) {
            issues.append("The screen appears form-heavy, but the completion action is not strongly visible in the screenshot.")
        }

        let unlabeledControlCount = controlRegions.filter { control in
            !regions.contains(where: { control.frame.intersects($0.frame) })
        }.count
        if unlabeledControlCount >= 2 {
            issues.append("Multiple visual controls were detected without strong text anchors, which suggests some actions may be visually obvious but weakly labeled.")
        }

        let bottomRegionCount = regions.filter { $0.frame.minY > 0.72 }.count
        if bottomRegionCount >= 3 {
            issues.append("There are multiple low-screen text regions competing for attention, which can make the final action harder to find.")
        }

        return Array(issues.prefix(3))
    }

    private static func inferReadingOrder(
        from regions: [RecognizedTextRegion],
        elements: [UIElementDescriptor]
    ) -> [String] {
        let regionTitles = regions.map(\.text)
        let elementTitles = elements.map(\.title)
        var ordered: [String] = []
        var seen = Set<String>()

        for title in regionTitles + elementTitles {
            let normalized = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !normalized.isEmpty, seen.insert(normalized.lowercased()).inserted else {
                continue
            }
            ordered.append(normalized)
        }

        return Array(ordered.prefix(6))
    }

    private static func inferSections(
        regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion],
        elements: [UIElementDescriptor],
        primaryActionTitle: String
    ) -> [UISectionDescriptor] {
        var sections: [UISectionDescriptor] = []

        let headerTitles = regions
            .filter { $0.frame.minY < 0.2 }
            .map(\.text)
        if !headerTitles.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .header,
                    title: "Header",
                    elementTitles: Array(headerTitles.prefix(2))
                )
            )
        }

        let fieldTitles = elements
            .filter { $0.role == .input || $0.role == .toggle }
            .map(\.title)
        if !fieldTitles.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .formFields,
                    title: "Form fields",
                    elementTitles: Array(fieldTitles.prefix(5))
                )
            )
        }

        let warningTitles = elements
            .filter { $0.role == .warning }
            .map(\.title)
        if !warningTitles.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .warnings,
                    title: "Warnings",
                    elementTitles: warningTitles
                )
            )
        }

        let bottomActionTitles = elements
            .filter { ($0.role == .button || $0.role == .status) && ($0.isPrimaryCandidate || $0.title == primaryActionTitle) }
            .map(\.title)
        if !bottomActionTitles.isEmpty {
            sections.append(
                UISectionDescriptor(
                    kind: .bottomActions,
                    title: "Bottom actions",
                    elementTitles: bottomActionTitles
                )
            )
        }

        let groupedContentCount = controlRegions.filter { $0.kind == .cardCandidate }.count
        if groupedContentCount > 0 {
            sections.append(
                UISectionDescriptor(
                    kind: .groupedContent,
                    title: "Grouped content",
                    elementTitles: ["\(groupedContentCount) container regions"]
                )
            )
        }

        return sections
    }

    private static func inferRelationships(
        regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion],
        primaryActionTitle: String
    ) -> [ElementRelationship] {
        var relationships: [ElementRelationship] = []

        let sortedFieldLabels = regions.filter { region in
            let text = region.text.lowercased()
            return text.contains("recipient") ||
                text.contains("account") ||
                text.contains("amount") ||
                text.contains("note")
        }

        for pair in zip(sortedFieldLabels, sortedFieldLabels.dropFirst()) {
            relationships.append(
                ElementRelationship(
                    sourceTitle: pair.1.text,
                    targetTitle: pair.0.text,
                    relation: pair.1.frame.minX > pair.0.frame.maxX ? .rightOf : .below
                )
            )
        }

        if
            let actionRegion = regions.first(where: { $0.text == primaryActionTitle }) ??
                regions.first(where: { $0.text.lowercased().contains("review") || $0.text.lowercased().contains("submit") }) ??
                controlRegions.first(where: { $0.kind == .buttonCandidate && $0.frame.minY > 0.68 }).map({
                    RecognizedTextRegion(
                        text: primaryActionTitle,
                        confidence: $0.confidence,
                        frame: $0.frame
                    )
                }),
            let anchorField = sortedFieldLabels.last ?? regions.first(where: { $0.text.lowercased().contains("amount") })
        {
            relationships.append(
                ElementRelationship(
                    sourceTitle: actionRegion.text,
                    targetTitle: anchorField.text,
                    relation: actionRegion.frame.midY >= anchorField.frame.midY ? .below : .above
                )
            )
        }

        return Array(relationships.prefix(5))
    }

    private static func estimateConfidence(
        regions: [RecognizedTextRegion],
        controlRegions: [VisualControlRegion],
        elements: [UIElementDescriptor]
    ) -> Double {
        guard !regions.isEmpty || !controlRegions.isEmpty else { return 0.2 }

        let averageOCRConfidence = regions.isEmpty ? 0.3 : regions.map(\.confidence).reduce(0, +) / Double(regions.count)
        let averageControlConfidence = controlRegions.isEmpty ? 0.3 : controlRegions.map(\.confidence).reduce(0, +) / Double(controlRegions.count)
        var score = min(max((averageOCRConfidence * 0.7) + (averageControlConfidence * 0.3), 0.25), 0.8)
        if elements.count >= 4 { score += 0.12 }
        if elements.contains(where: \.isPrimaryCandidate) { score += 0.1 }
        return min(score, 0.95)
    }

    private static func buildSummary(
        screenKind: UIScreenKind,
        primaryActionTitle: String,
        elements: [UIElementDescriptor],
        sections: [UISectionDescriptor],
        readingOrder: [String],
        relationships: [ElementRelationship],
        issues: [String],
        controlRegionCount: Int
    ) -> String {
        var parts: [String] = [
            "Visual analysis infers a \(screenKind.spokenLabel) from screenshot text and layout cues.",
            "It found \(elements.count) likely interface elements and \(controlRegionCount) visual control regions."
        ]

        if primaryActionTitle != "Primary action not confidently inferred" {
            parts.append("The most likely primary action is \(primaryActionTitle).")
        }

        if !sections.isEmpty {
            parts.append("Screen zones include \(sections.map(\.title).joined(separator: ", ")).")
        }

        if !readingOrder.isEmpty {
            parts.append("Likely reading order begins with \(readingOrder.prefix(4).joined(separator: ", ")).")
        }

        if let firstRelationship = relationships.first {
            parts.append(firstRelationship.spokenDescription)
        }

        if !issues.isEmpty {
            parts.append("Potential friction includes \(issues.joined(separator: " ")).")
        }

        return parts.joined(separator: " ")
    }

    private static func deduplicate(_ elements: [UIElementDescriptor]) -> [UIElementDescriptor] {
        var seen = Set<String>()
        return elements.filter { element in
            let key = "\(element.role.rawValue)|\(element.title.lowercased())"
            return seen.insert(key).inserted
        }
    }
}
