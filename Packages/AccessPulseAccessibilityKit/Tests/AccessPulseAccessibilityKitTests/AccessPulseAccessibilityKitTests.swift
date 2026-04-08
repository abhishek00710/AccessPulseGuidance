import Testing
@testable import AccessPulseAccessibilityKit

@Test
func contextSummaryIncludesNextFieldAndAction() {
    let form = TransferFormState(
        recipient: "Ava Patel",
        accountNumber: "",
        amount: "",
        note: "",
        isAcknowledged: false
    )

    let summary = form.context.spokenSummary

    #expect(summary.contains("completed 1 of 5"))
    #expect(summary.contains("account number field"))
    #expect(summary.contains("Continue filling the form"))
}

@Test
func warningsAppearForShortAccountAndInvalidAmount() {
    let form = TransferFormState(
        recipient: "Jordan Lee",
        accountNumber: "1234",
        amount: "abc",
        note: "Utilities",
        isAcknowledged: false
    )

    #expect(form.warnings.count == 2)
}

@Test
func guidancePlannerReturnsReadyStepForCompleteForm() {
    let form = TransferFormState(
        recipient: "Mina Chen",
        accountNumber: "12345678",
        amount: "250.00",
        note: "Consulting invoice",
        isAcknowledged: true
    )

    let step = GuidancePlanner.nextStep(for: form)

    #expect(step.urgency == .ready)
    #expect(step.instruction.contains("review"))
}

@Test
func launchConfigurationReadsEnvironmentOverrides() {
    let configuration = DemoLaunchConfiguration.current(
        processInfo: ProcessInfoStub(environment: [
            "ACCESSPULSE_RECIPIENT": "Jordan Lee",
            "ACCESSPULSE_ACCOUNT": "99887766",
            "ACCESSPULSE_AMOUNT": "500.25",
            "ACCESSPULSE_NOTE": "Rent",
            "ACCESSPULSE_ACKNOWLEDGED": "1",
            "ACCESSPULSE_VOICE": "0",
            "ACCESSPULSE_HAPTICS": "0",
            "ACCESSPULSE_SCENE_TEXT": "EXIT|Account Services",
            "ACCESSPULSE_PEOPLE": "2"
        ])
    )

    #expect(configuration.recipient == "Jordan Lee")
    #expect(configuration.accountNumber == "99887766")
    #expect(configuration.amount == "500.25")
    #expect(configuration.note == "Rent")
    #expect(configuration.isAcknowledged)
    #expect(!configuration.voiceGuidanceEnabled)
    #expect(!configuration.hapticsEnabled)
    #expect(configuration.demoSceneText == ["EXIT", "Account Services"])
    #expect(configuration.demoPeopleCount == 2)
}

@Test
func surroundingsAnalyzerBuildsSceneSummary() {
    let snapshot = SurroundingsAnalyzer.makeSnapshot(
        recognizedText: ["EXIT", "Tap card", "Account transfer"],
        detectedObjects: [DetectedObject(label: "credit card reader", confidence: 0.87, source: .visionImageClassifier)],
        peopleCount: 1,
        captureMode: .demoPreview
    )

    #expect(snapshot.detectedPeopleCount == 1)
    #expect(snapshot.detectedObjects.map(\.label).contains("wayfinding sign"))
    #expect(snapshot.detectedObjects.map(\.label).contains("payment terminal"))
    #expect(snapshot.detectedObjects.map(\.label).contains("financial form"))
    #expect(snapshot.detectedObjects.map(\.label).contains("credit card reader"))
    #expect(snapshot.spokenSummary.contains("One person detected nearby"))
}

@Test
func combinedNarrativeIncludesSurroundingsWhenPresent() {
    let form = TransferFormState(recipient: "Ava Patel")
    let snapshot = SurroundingsAnalyzer.makeSnapshot(
        recognizedText: ["EXIT"],
        detectedObjects: [],
        peopleCount: 0,
        captureMode: .demoPreview
    )

    let combined = AccessibilityNarrativeComposer.combinedSummary(
        screen: form.context,
        surroundings: snapshot
    )

    #expect(combined.contains("completed 1 of 5"))
    #expect(combined.contains("Demo surroundings preview active"))
}

@Test
func uiUnderstandingDetectsFormStructureAndPrimaryAction() {
    let form = TransferFormState(
        recipient: "Ava Patel",
        accountNumber: "12345678",
        amount: "",
        note: "",
        isAcknowledged: false
    )

    let snapshot = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )

    #expect(snapshot.screenKind == .transferForm)
    #expect(snapshot.primaryActionTitle == "Continue filling the form")
    #expect(snapshot.detectedElements.contains(where: { $0.role == .button && $0.isPrimaryCandidate }))
    #expect(snapshot.summary.contains("transfer form"))
    #expect(!snapshot.readingOrder.isEmpty)
    #expect(snapshot.relationships.contains(where: { $0.relation == .below }))
    #expect(snapshot.sections.contains(where: { $0.kind == .formFields }))
    #expect(snapshot.sections.contains(where: { $0.kind == .bottomActions }))
}

@Test
func combinedNarrativeIncludesUIUnderstandingWhenPresent() {
    let form = TransferFormState(recipient: "Ava Patel")
    let uiUnderstanding = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )

    let combined = AccessibilityNarrativeComposer.combinedSummary(
        screen: form.context,
        surroundings: nil,
        uiUnderstanding: uiUnderstanding
    )

    #expect(combined.contains("UI understanding infers"))
    #expect(combined.contains("Confidence"))
}

@Test
func actionPlanUsesSectionsAndRelationships() {
    let form = TransferFormState(recipient: "Ava Patel")
    let snapshot = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )

    let plan = GuidancePlanner.actionPlan(for: snapshot, mode: .confidence)

    #expect(plan.title == "Guided action plan")
    #expect(plan.mode == .confidence)
    #expect(plan.steps.count >= 3)
    #expect(!plan.recoverySteps.isEmpty)
    #expect(plan.spokenSummary.contains("Start in the header section"))
    #expect(plan.spokenSummary.contains("Continue to the bottom actions section"))
    #expect(plan.checkpointSummary.contains("Estimated understanding confidence"))
}

@Test
func fastTrackPlanPrioritizesDirectRoute() {
    let form = TransferFormState(recipient: "Ava Patel")
    let snapshot = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )

    let plan = GuidancePlanner.actionPlan(for: snapshot, mode: .fastTrack)

    #expect(plan.mode == .fastTrack)
    #expect(plan.checkpointSummary.contains("Fast route active"))
    #expect(plan.steps.contains(where: { $0.instruction.contains("Jump straight") }))
    #expect(plan.steps.allSatisfy { !$0.instruction.contains("Use a spatial cue") })
}

@Test
func continuityEngineCarriesResumeFieldAcrossProgress() {
    let initialForm = TransferFormState(recipient: "Ava Patel")
    let initialSnapshot = UIUnderstandingEngine.analyze(
        context: initialForm.context,
        form: initialForm
    )
    let initialContinuity = GuidanceContinuityEngine.update(
        previous: nil,
        context: initialForm.context,
        uiUnderstanding: initialSnapshot,
        lastFocusedField: .accountNumber
    )

    let progressedForm = TransferFormState(
        recipient: "Ava Patel",
        accountNumber: "12345678",
        amount: "",
        note: "",
        isAcknowledged: false
    )
    let progressedSnapshot = UIUnderstandingEngine.analyze(
        context: progressedForm.context,
        form: progressedForm
    )
    let progressedContinuity = GuidanceContinuityEngine.update(
        previous: initialContinuity,
        context: progressedForm.context,
        uiUnderstanding: progressedSnapshot,
        lastFocusedField: .amount
    )

    #expect(progressedContinuity.transition == .progressing || progressedContinuity.transition == .resumed)
    #expect(progressedContinuity.resumeField == .amount)
    #expect(progressedContinuity.continuitySummary.contains("Resume"))
}

@Test
func continuityAwarePlanIncludesResumeStep() {
    let form = TransferFormState(recipient: "Ava Patel")
    let snapshot = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )
    let continuity = GuidanceContinuityEngine.update(
        previous: nil,
        context: form.context,
        uiUnderstanding: snapshot,
        lastFocusedField: .accountNumber
    )

    let plan = GuidancePlanner.actionPlan(
        for: snapshot,
        mode: .confidence,
        continuity: continuity
    )

    #expect(plan.steps.first?.title == "Resume context")
    #expect(plan.steps.first?.instruction.contains("Begin with") == true || plan.steps.first?.instruction.contains("Resume") == true)
}

@Test
func missionPlanTracksReviewMilestone() {
    let form = TransferFormState(
        recipient: "Ava Patel",
        accountNumber: "12345678",
        amount: "200.00",
        note: "Utilities",
        isAcknowledged: true
    )
    let snapshot = UIUnderstandingEngine.analyze(
        context: form.context,
        form: form
    )
    let continuity = GuidanceContinuityEngine.update(
        previous: nil,
        context: form.context,
        uiUnderstanding: snapshot,
        lastFocusedField: nil
    )

    let mission = GuidanceMissionPlanner.missionPlan(
        context: form.context,
        continuity: continuity,
        hasReviewed: true,
        hasSubmitted: false
    )

    #expect(mission.currentMilestone == .reviewTransfer)
    #expect(mission.steps.contains(where: { $0.id == .completeForm && $0.isCompleted }))
    #expect(mission.summary.contains("Mission: Complete transfer"))
}

@Test
func trustEngineRecommendsScreenshotFallbackWhenConfidenceIsLow() {
    let snapshot = UIUnderstandingSnapshot(
        screenKind: .unknown,
        summary: "Low confidence screen understanding.",
        primaryActionTitle: "Continue",
        detectedElements: [],
        inferredIssues: ["Primary action is ambiguous"],
        confidence: 0.42
    )
    let continuity = GuidanceContinuitySnapshot(
        currentScreenTitle: "Unknown screen",
        currentScreenKind: .unknown,
        lastFocusedField: .amount,
        resumeField: .amount,
        transition: .redirected,
        completedFields: 2,
        continuitySummary: "You were working on the amount field.",
        interruptionRecovery: "Return to the amount field and verify the last value."
    )
    let mission = GuidanceMissionPlan(
        mission: .completeTransfer,
        currentMilestone: .completeForm,
        steps: [],
        summary: "Mission summary"
    )

    let trust = GuidanceTrustEngine.evaluate(
        uiUnderstanding: snapshot,
        continuity: continuity,
        mission: mission,
        hasVisualVerification: false,
        surroundings: .empty
    )

    #expect(trust.level == .low)
    #expect(trust.recommendedFallback == .switchToScreenshotAnalysis)
    #expect(trust.summary.contains("Recommended fallback"))
}

@Test
func visualUIUnderstandingInfersTransferScreenFromOCRRegions() {
    let artifact = UIScreenArtifact(
        canvasSize: UIScreenCanvasSize(width: 1179, height: 2556),
        recognizedTextRegions: [
            RecognizedTextRegion(
                text: "Transfer assistant",
                confidence: 0.98,
                frame: NormalizedRect(minX: 0.12, minY: 0.08, width: 0.42, height: 0.04)
            ),
            RecognizedTextRegion(
                text: "Recipient",
                confidence: 0.97,
                frame: NormalizedRect(minX: 0.08, minY: 0.40, width: 0.24, height: 0.03)
            ),
            RecognizedTextRegion(
                text: "Account Number",
                confidence: 0.97,
                frame: NormalizedRect(minX: 0.08, minY: 0.50, width: 0.30, height: 0.03)
            ),
            RecognizedTextRegion(
                text: "Amount",
                confidence: 0.96,
                frame: NormalizedRect(minX: 0.08, minY: 0.58, width: 0.20, height: 0.03)
            ),
            RecognizedTextRegion(
                text: "Review transfer",
                confidence: 0.99,
                frame: NormalizedRect(minX: 0.18, minY: 0.82, width: 0.42, height: 0.04)
            )
        ],
        controlRegions: [
            VisualControlRegion(
                frame: NormalizedRect(minX: 0.16, minY: 0.80, width: 0.50, height: 0.08),
                confidence: 0.91,
                kind: .buttonCandidate
            ),
            VisualControlRegion(
                frame: NormalizedRect(minX: 0.07, minY: 0.47, width: 0.80, height: 0.08),
                confidence: 0.84,
                kind: .inputCandidate
            )
        ]
    )

    let snapshot = VisualUIUnderstandingEngine.analyze(artifact: artifact)

    #expect(snapshot.screenKind == .transferForm)
    #expect(snapshot.primaryActionTitle == "Review transfer")
    #expect(snapshot.detectedElements.contains(where: { $0.isPrimaryCandidate }))
    #expect(snapshot.summary.contains("Visual analysis infers"))
    #expect(snapshot.summary.contains("Likely reading order"))
    #expect(snapshot.relationships.contains(where: { $0.sourceTitle == "Review transfer" && $0.targetTitle == "Amount" && $0.relation == .below }))
    #expect(snapshot.sections.contains(where: { $0.kind == .header }))
    #expect(snapshot.sections.contains(where: { $0.kind == .formFields }))
    #expect(snapshot.sections.contains(where: { $0.kind == .bottomActions }))
}

@Test
func visualUIUnderstandingUsesUnlabeledControlRegionsWhenTextIsWeak() {
    let artifact = UIScreenArtifact(
        canvasSize: UIScreenCanvasSize(width: 1179, height: 2556),
        recognizedTextRegions: [
            RecognizedTextRegion(
                text: "Transfer assistant",
                confidence: 0.94,
                frame: NormalizedRect(minX: 0.12, minY: 0.08, width: 0.42, height: 0.04)
            )
        ],
        controlRegions: [
            VisualControlRegion(
                frame: NormalizedRect(minX: 0.10, minY: 0.44, width: 0.78, height: 0.08),
                confidence: 0.82,
                kind: .inputCandidate
            ),
            VisualControlRegion(
                frame: NormalizedRect(minX: 0.18, minY: 0.82, width: 0.54, height: 0.09),
                confidence: 0.89,
                kind: .buttonCandidate
            )
        ]
    )

    let snapshot = VisualUIUnderstandingEngine.analyze(artifact: artifact)

    #expect(snapshot.primaryActionTitle == "Bottom action detected visually")
    #expect(snapshot.detectedElements.contains(where: { $0.title == "Unlabeled action region" }))
    #expect(snapshot.detectedElements.contains(where: { $0.title == "Unlabeled input region" }))
}

private struct ProcessInfoStub: EnvironmentReading {
    let environment: [String: String]
}
