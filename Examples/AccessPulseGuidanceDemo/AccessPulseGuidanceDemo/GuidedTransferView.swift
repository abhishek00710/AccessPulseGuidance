import AccessPulseAccessibilityKit
import SwiftUI

struct GuidedTransferView: View {
    @ObservedObject var engine: AccessibilityEngine
    @ObservedObject var viewModel: TransferPrototypeViewModel
    @ObservedObject var scanner: LiveAccessibilityScanner
    @ObservedObject var visualAnalyzer: VisualScreenAnalyzer
    @State private var showReview = false
    @State private var guidanceMode: GuidanceMode = .confidence
    @State private var selectedSection: GuidanceSection = .mission
    @AccessibilityFocusState private var focusedField: FormField?

    private let sectionColumns = [
        GridItem(.adaptive(minimum: 160), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroCard
                capabilityOverview
                selectedSectionDetail
                workflowSection
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 20)
        }
        .navigationTitle("AccessPulse Guidance")
        .navigationBarTitleDisplayMode(.inline)
        .background(backgroundGradient)
        .sheet(isPresented: $showReview) {
            ReviewTransferView(
                form: viewModel.form,
                engine: engine,
                onAppearReview: {
                    viewModel.markEnteredReview()
                },
                onSubmit: {
                    viewModel.markSubmitted()
                }
            )
        }
        .onAppear {
            let configuration = DemoLaunchConfiguration.current()
            viewModel.apply(configuration: configuration, to: engine)
            scanner.start(configuration: configuration)
            engine.announceCombinedSummary(
                for: viewModel.context,
                surroundings: scanner.snapshot,
                uiUnderstanding: viewModel.uiUnderstanding
            )
            focusNextIncompleteField(reason: "This is the first required step.")
        }
        .onDisappear {
            scanner.stop()
        }
        .onChange(of: viewModel.selectedRecipient) { _, _ in
            viewModel.syncRecipient()
            announceProgressIfNeeded()
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Universal accessibility intelligence")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(.white)

            Text("A calmer prototype experience for exploring how perception, UI understanding, continuity, and trust-aware guidance can work together in one assistive layer.")
                .font(.body)
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: 620, alignment: .leading)

            HStack(spacing: 10) {
                MetricBadge(title: "Mission", value: viewModel.missionPlan.currentMilestone.title, tone: .light)
                MetricBadge(
                    title: "Trust",
                    value: viewModel.trustSnapshot(
                        hasVisualVerification: visualAnalyzer.latestSnapshot != nil,
                        surroundings: scanner.snapshot
                    ).level.title,
                    tone: .light
                )
                MetricBadge(title: "Progress", value: viewModel.progressLabel, tone: .light)
            }

            VStack(alignment: .leading, spacing: 12) {
                Toggle("Voice guidance", isOn: $engine.voiceGuidanceEnabled)
                    .tint(.white)
                Toggle("Haptic confirmations", isOn: $engine.hapticsEnabled)
                    .tint(.white)
                Picker("Guidance style", selection: $guidanceMode) {
                    ForEach(GuidanceMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [
                    Color.black.opacity(0.38),
                    Color(red: 0.03, green: 0.24, blue: 0.28).opacity(0.34)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 32, style: .continuous)
        )
    }

    private var capabilityOverview: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                eyebrow: "Capability map",
                title: "Choose a system to inspect",
                body: "Each capability now opens into its own detail-style panel, so the screen stays readable while still showing the full reasoning stack."
            )

            LazyVGrid(columns: sectionColumns, spacing: 14) {
                ForEach(GuidanceSection.allCases) { section in
                    let summary = section.summary(
                        viewModel: viewModel,
                        scanner: scanner,
                        visualAnalyzer: visualAnalyzer
                    )

                    Button {
                        selectedSection = section
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: section.iconName)
                                    .font(.title3)
                                Spacer()
                                if selectedSection == section {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.title3)
                                }
                            }
                            .foregroundStyle(selectedSection == section ? .white : Color(red: 0.08, green: 0.25, blue: 0.33))

                            Text(section.title)
                                .font(.headline)
                                .multilineTextAlignment(.leading)
                                .foregroundStyle(selectedSection == section ? .white : .primary)

                            Text(summary)
                                .font(.footnote)
                                .multilineTextAlignment(.leading)
                                .foregroundStyle(selectedSection == section ? .white.opacity(0.86) : .secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
                        .padding(16)
                        .background(sectionCardBackground(for: section))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var selectedSectionDetail: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                eyebrow: "Capability detail",
                title: selectedSection.title,
                body: selectedSection.detailIntro
            )

            switch selectedSection {
            case .mission:
                missionDetailCard
            case .trust:
                trustDetailCard
            case .surroundings:
                surroundingsDetailCard
            case .continuity:
                continuityDetailCard
            case .uiUnderstanding:
                uiUnderstandingDetailCard
            case .visualAnalysis:
                visualAnalysisDetailCard
            case .summary:
                summaryDetailCard
            }
        }
    }

    private var workflowSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                eyebrow: "Workflow",
                title: "Guided transfer flow",
                body: "The live banking-style flow stays separate from the reasoning panels so data entry feels calmer and easier to follow."
            )

            progressCard
            transferForm
            actionStrip
        }
    }

    private var missionDetailCard: some View {
        let mission = viewModel.missionPlan

        return DetailPanel(
            title: "Mission plan",
            subtitle: mission.summary,
            accent: Color(red: 0.08, green: 0.42, blue: 0.48)
        ) {
            HStack(spacing: 10) {
                MetricBadge(title: "Current milestone", value: mission.currentMilestone.title, tone: .dark)
                MetricBadge(title: "Completed", value: "\(mission.steps.filter(\.isCompleted).count)/\(mission.steps.count)", tone: .dark)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Journey map")
                    .font(.subheadline.bold())
                ForEach(mission.steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: step.isCompleted ? "checkmark.circle.fill" : (step.isCurrent ? "location.circle.fill" : "circle"))
                            .foregroundStyle(step.isCompleted ? .green : (step.isCurrent ? .teal : .secondary))
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.id.title)
                                .font(.subheadline.weight(.semibold))
                            Text(step.instruction)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private var trustDetailCard: some View {
        let trust = viewModel.trustSnapshot(
            hasVisualVerification: visualAnalyzer.latestSnapshot != nil,
            surroundings: scanner.snapshot
        )

        return DetailPanel(
            title: "Trust and fallback",
            subtitle: trust.summary,
            accent: trustBadgeColor(for: trust.level)
        ) {
            HStack(spacing: 10) {
                MetricBadge(title: "Trust level", value: trust.level.title, tone: .dark)
                MetricBadge(title: "Fallback", value: trust.recommendedFallback.shortLabel, tone: .dark)
            }

            if !trust.reasons.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Why the system feels this way")
                        .font(.subheadline.bold())
                    ForEach(trust.reasons, id: \.self) { reason in
                        DetailBullet(text: reason)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Recommended fallback")
                    .font(.subheadline.bold())
                Text(trust.recommendedFallback.instruction)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Button("Read trust guidance") {
                engine.announceTrust(trust)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var surroundingsDetailCard: some View {
        DetailPanel(
            title: "Live surroundings scan",
            subtitle: scanner.statusLabel,
            accent: Color(red: 0.13, green: 0.40, blue: 0.63)
        ) {
            CameraPreviewView(session: scanner.session)
                .frame(height: 220)
                .overlay(alignment: .bottomLeading) {
                    Text(scanner.snapshot.captureMode == .liveCamera ? "Live camera" : "Demo feed")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.68), in: Capsule())
                        .foregroundStyle(.white)
                        .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            HStack(spacing: 10) {
                MetricBadge(title: "Text", value: "\(scanner.snapshot.recognizedText.count)", tone: .dark)
                MetricBadge(title: "People", value: "\(scanner.snapshot.detectedPeopleCount)", tone: .dark)
                MetricBadge(title: "Scene cues", value: "\(scanner.snapshot.detectedObjects.count)", tone: .dark)
            }

            if !scanner.snapshot.detectedObjects.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Scene cues and image classification")
                        .font(.subheadline.bold())
                    ForEach(scanner.snapshot.detectedObjects, id: \.label) { object in
                        HStack {
                            Text(object.label)
                            Spacer()
                            Text(object.source == .visionImageClassifier ? "Vision" : "Derived")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(Int((object.confidence * 100).rounded()))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if !scanner.snapshot.recognizedText.isEmpty {
                tagRow(title: "Visible text", values: scanner.snapshot.recognizedText)
            }

            if !scanner.snapshot.safetyNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Safety notes")
                        .font(.subheadline.bold())
                    ForEach(scanner.snapshot.safetyNotes, id: \.self) { note in
                        DetailBullet(text: note)
                    }
                }
            }

            Button(scanner.isRunning ? "Scanning" : "Start scan") {
                scanner.start(configuration: .current())
            }
            .buttonStyle(.borderedProminent)
            .disabled(scanner.isRunning && !scanner.isUsingDemoFeed)
        }
    }

    private var continuityDetailCard: some View {
        let continuity = viewModel.continuitySnapshot

        return DetailPanel(
            title: "Continuity memory",
            subtitle: continuity.continuitySummary,
            accent: Color(red: 0.35, green: 0.29, blue: 0.62)
        ) {
            HStack(spacing: 10) {
                MetricBadge(title: "Transition", value: continuity.transition.spokenLabel.capitalized, tone: .dark)
                MetricBadge(title: "Resume", value: continuity.resumeField?.title ?? "None", tone: .dark)
            }

            if let interruptionRecovery = continuity.interruptionRecovery {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recovery note")
                        .font(.subheadline.bold())
                    Text(interruptionRecovery)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            if let resumeField = continuity.resumeField {
                Button("Resume at \(resumeField.title)") {
                    focusedField = resumeField
                    engine.guide(
                        to: resumeField,
                        reason: continuity.continuitySummary,
                        surroundings: scanner.snapshot
                    )
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var uiUnderstandingDetailCard: some View {
        let uiUnderstanding = viewModel.uiUnderstanding
        let actionPlan = GuidancePlanner.actionPlan(
            for: uiUnderstanding,
            mode: guidanceMode,
            continuity: viewModel.continuitySnapshot
        )

        return DetailPanel(
            title: "UI understanding engine",
            subtitle: uiUnderstanding.summary,
            accent: Color(red: 0.10, green: 0.36, blue: 0.33)
        ) {
            HStack(spacing: 10) {
                MetricBadge(title: "Confidence", value: "\(Int((uiUnderstanding.confidence * 100).rounded()))%", tone: .dark)
                MetricBadge(title: "Elements", value: "\(uiUnderstanding.detectedElements.count)", tone: .dark)
                MetricBadge(title: "Zones", value: "\(uiUnderstanding.sections.count)", tone: .dark)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Detected structure")
                    .font(.subheadline.bold())
                ForEach(uiUnderstanding.detectedElements) { element in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top) {
                            Text(element.title)
                                .font(.callout.weight(.semibold))
                            Spacer()
                            Text(element.role.spokenLabel.capitalized)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if element.isPrimaryCandidate {
                                Text("Primary")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.teal)
                            }
                        }
                        if let stateDescription = element.stateDescription {
                            Text(stateDescription.capitalized)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            if !uiUnderstanding.inferredIssues.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Inferred friction points")
                        .font(.subheadline.bold())
                    ForEach(uiUnderstanding.inferredIssues, id: \.self) { issue in
                        DetailBullet(text: issue)
                    }
                }
            }

            if !uiUnderstanding.sections.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Semantic zones")
                        .font(.subheadline.bold())
                    ForEach(uiUnderstanding.sections) { section in
                        Text(section.spokenDescription)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            actionPlanView(actionPlan, buttonLabel: "Read action plan")
        }
    }

    private var visualAnalysisDetailCard: some View {
        let actionPlan = visualAnalyzer.latestSnapshot.map { snapshot in
            GuidancePlanner.actionPlan(
                for: snapshot,
                mode: guidanceMode,
                continuity: viewModel.continuitySnapshot
            )
        }

        return DetailPanel(
            title: "Screenshot analysis",
            subtitle: visualAnalyzer.statusLabel,
            accent: Color(red: 0.44, green: 0.28, blue: 0.19)
        ) {
            if let image = visualAnalyzer.latestImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            if let snapshot = visualAnalyzer.latestSnapshot {
                HStack(spacing: 10) {
                    MetricBadge(title: "Screen", value: snapshot.screenKind.spokenLabel.capitalized, tone: .dark)
                    MetricBadge(title: "Elements", value: "\(snapshot.detectedElements.count)", tone: .dark)
                    MetricBadge(title: "Controls", value: "\(visualAnalyzer.latestControlRegions.count)", tone: .dark)
                }

                Text(snapshot.summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)

                if !snapshot.relationships.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Spatial guidance")
                            .font(.subheadline.bold())
                        ForEach(snapshot.relationships) { relationship in
                            Text(relationship.spokenDescription)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !snapshot.sections.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Screen zones")
                            .font(.subheadline.bold())
                        ForEach(snapshot.sections) { section in
                            Text(section.spokenDescription)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if let actionPlan {
                    actionPlanView(actionPlan, buttonLabel: "Read visual route")
                }
            } else {
                Text("Run a screenshot analysis to see OCR-derived structure, control candidates, and layout-based guidance.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if !visualAnalyzer.latestRecognizedText.isEmpty {
                tagRow(
                    title: "OCR regions",
                    values: visualAnalyzer.latestRecognizedText.prefix(6).map(\.text)
                )
            }

            if !visualAnalyzer.latestControlRegions.isEmpty {
                tagRow(
                    title: "Detected controls",
                    values: visualAnalyzer.latestControlRegions.prefix(6).map { region in
                        switch region.kind {
                        case .buttonCandidate:
                            return "Button candidate"
                        case .inputCandidate:
                            return "Input candidate"
                        case .cardCandidate:
                            return "Card candidate"
                        }
                    }
                )
            }

            Button(visualAnalyzer.isAnalyzing ? "Analyzing" : "Analyze screen") {
                Task {
                    await visualAnalyzer.analyzeCurrentWindow()
                    if let snapshot = visualAnalyzer.latestSnapshot {
                        engine.confirm(snapshot.spokenSummary)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(visualAnalyzer.isAnalyzing)
        }
    }

    private var summaryDetailCard: some View {
        let context = viewModel.context
        let uiUnderstanding = viewModel.uiUnderstanding
        let effectiveVisualSnapshot = visualAnalyzer.latestSnapshot
        let actionPlan = GuidancePlanner.actionPlan(
            for: effectiveVisualSnapshot ?? uiUnderstanding,
            mode: guidanceMode,
            continuity: viewModel.continuitySnapshot
        )

        return DetailPanel(
            title: "Combined live summary",
            subtitle: AccessibilityNarrativeComposer.combinedSummary(
                screen: effectiveVisualSnapshot.map {
                    ScreenContext(
                        title: context.title,
                        purpose: $0.summary,
                        completedFields: context.completedFields,
                        totalFields: context.totalFields,
                        nextField: context.nextField,
                        primaryActionTitle: $0.primaryActionTitle,
                        warnings: context.warnings
                    )
                } ?? context,
                surroundings: scanner.snapshot,
                uiUnderstanding: uiUnderstanding
            ),
            accent: Color(red: 0.07, green: 0.28, blue: 0.48)
        ) {
            HStack(spacing: 10) {
                MetricBadge(title: "Next field", value: context.nextField?.title ?? "Ready", tone: .dark)
                MetricBadge(title: "Warnings", value: "\(context.warnings.count)", tone: .dark)
                MetricBadge(title: "Mode", value: guidanceMode.title, tone: .dark)
            }

            actionPlanView(actionPlan, buttonLabel: "Read action plan")

            HStack(spacing: 12) {
                Button("Read full context") {
                    engine.announceCombinedSummary(
                        for: context,
                        surroundings: scanner.snapshot,
                        uiUnderstanding: uiUnderstanding
                    )
                }
                .buttonStyle(.borderedProminent)

                Button("Guide me") {
                    focusNextIncompleteField(reason: context.nextField?.requirementHint)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Guidance progress", systemImage: "waveform.path.ecg")
                    .font(.headline)
                Spacer()
                Text(viewModel.progressLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: viewModel.progressValue)
                .progressViewStyle(.linear)
                .tint(stepAccentColor)

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: stepIconName)
                    .font(.title3)
                    .foregroundStyle(stepAccentColor)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.nextStep.title)
                        .font(.headline)
                    Text(viewModel.nextStep.instruction)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 24, y: 12)
    }

    private var transferForm: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Transfer details")
                .font(.title2.bold())

            VStack(alignment: .leading, spacing: 14) {
                labeledInput(title: "Recipient") {
                    Picker("Recipient", selection: $viewModel.selectedRecipient) {
                        ForEach(viewModel.recipients, id: \.self) { recipient in
                            Text(recipient).tag(recipient)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityFocused($focusedField, equals: .recipient)
                    .accessibilityHint(FormField.recipient.requirementHint)
                }

                labeledInput(title: "Account Number") {
                    TextField("Account Number", text: $viewModel.form.accountNumber)
                        .textContentType(.creditCardNumber)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityFocused($focusedField, equals: .accountNumber)
                        .accessibilityHint(FormField.accountNumber.requirementHint)
                }

                labeledInput(title: "Amount") {
                    TextField("Amount", text: $viewModel.form.amount)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityFocused($focusedField, equals: .amount)
                        .accessibilityHint(FormField.amount.requirementHint)
                }

                labeledInput(title: "Transfer note") {
                    TextField("Transfer Note", text: $viewModel.form.note, axis: .vertical)
                        .lineLimit(3...5)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityFocused($focusedField, equals: .note)
                        .accessibilityHint(FormField.note.requirementHint)
                }
            }

            Toggle("I confirmed the transfer details are correct", isOn: $viewModel.form.isAcknowledged)
                .padding(.top, 4)
                .accessibilityFocused($focusedField, equals: .acknowledgment)
                .accessibilityHint(FormField.acknowledgment.requirementHint)

            if !viewModel.form.warnings.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Attention needed", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    ForEach(viewModel.form.warnings, id: \.self) { warning in
                        Text(warning.capitalized)
                            .font(.callout)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(22)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 24, y: 12)
        .onChange(of: viewModel.form.accountNumber) { _, _ in announceProgressIfNeeded() }
        .onChange(of: viewModel.form.amount) { _, _ in announceProgressIfNeeded() }
        .onChange(of: viewModel.form.note) { _, _ in announceProgressIfNeeded() }
        .onChange(of: viewModel.form.isAcknowledged) { _, _ in announceProgressIfNeeded() }
    }

    private var actionStrip: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                focusNextIncompleteField(reason: viewModel.form.nextIncompleteField?.requirementHint)
            } label: {
                Label("Navigate to next step", systemImage: "figure.wave")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                if viewModel.form.canSubmit {
                    viewModel.markEnteredReview()
                    engine.confirm("Transfer ready for review. Opening confirmation sheet.")
                    showReview = true
                } else {
                    focusNextIncompleteField(reason: "The form still has required steps.")
                }
            } label: {
                Text(viewModel.form.canSubmit ? "Review transfer" : "Complete required fields")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.11, blue: 0.22),
                Color(red: 0.08, green: 0.36, blue: 0.40),
                Color(red: 0.93, green: 0.96, blue: 0.94)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    private func focusNextIncompleteField(reason: String?) {
        let nextField = viewModel.form.nextIncompleteField ?? .acknowledgment
        focusedField = nextField
        viewModel.refreshAnalysis(lastFocusedField: nextField)
        engine.guide(to: nextField, reason: reason, surroundings: scanner.snapshot)
    }

    private func announceProgressIfNeeded() {
        viewModel.refreshAnalysis(lastFocusedField: focusedField ?? viewModel.form.nextIncompleteField)
        let context = viewModel.context

        if viewModel.form.canSubmit {
            engine.confirm("All required fields are complete. Review transfer is now available.")
        } else if let nextField = context.nextField {
            engine.guide(
                to: nextField,
                reason: "\(viewModel.continuitySnapshot.continuitySummary) \(nextField.requirementHint)",
                surroundings: scanner.snapshot
            )
        }
    }

    private func sectionHeader(eyebrow: String, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.72))
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text(body)
                .font(.callout)
                .foregroundStyle(.white.opacity(0.82))
                .frame(maxWidth: 680, alignment: .leading)
        }
    }

    private func actionPlanView(_ actionPlan: GuidanceActionPlan, buttonLabel: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Guided route")
                .font(.subheadline.bold())
            Text(actionPlan.checkpointSummary)
                .font(.callout)
                .foregroundStyle(.secondary)
            ForEach(actionPlan.steps) { step in
                DetailBullet(text: step.instruction)
            }
            if !actionPlan.recoverySteps.isEmpty {
                Text("Recovery cues")
                    .font(.subheadline.bold())
                    .padding(.top, 4)
                ForEach(actionPlan.recoverySteps) { step in
                    DetailBullet(text: step.instruction)
                }
            }
            Button(buttonLabel) {
                engine.announceActionPlan(actionPlan)
            }
            .buttonStyle(.bordered)
        }
    }

    private func tagRow(title: String, values: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.bold())
            FlexibleTagStack(values: values)
        }
    }

    private func labeledInput<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func sectionCardBackground(for section: GuidanceSection) -> some ShapeStyle {
        if selectedSection == section {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [section.tint, section.tint.opacity(0.78)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }

        return AnyShapeStyle(
            LinearGradient(
                colors: [Color.white.opacity(0.96), Color.white.opacity(0.88)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }

    private var stepAccentColor: Color {
        switch viewModel.nextStep.urgency {
        case .normal:
            return Color(red: 0.09, green: 0.44, blue: 0.49)
        case .caution:
            return .orange
        case .ready:
            return .green
        }
    }

    private var stepIconName: String {
        switch viewModel.nextStep.urgency {
        case .normal:
            return "arrow.forward.circle.fill"
        case .caution:
            return "exclamationmark.triangle.fill"
        case .ready:
            return "checkmark.circle.fill"
        }
    }

    private func trustBadgeColor(for level: GuidanceTrustLevel) -> Color {
        switch level {
        case .high:
            return .green
        case .medium:
            return .orange
        case .low:
            return .red
        }
    }
}

private enum GuidanceSection: String, CaseIterable, Identifiable {
    case mission
    case trust
    case surroundings
    case continuity
    case uiUnderstanding
    case visualAnalysis
    case summary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mission:
            return "Mission plan"
        case .trust:
            return "Trust and fallback"
        case .surroundings:
            return "Live surroundings"
        case .continuity:
            return "Continuity memory"
        case .uiUnderstanding:
            return "UI understanding"
        case .visualAnalysis:
            return "Screenshot analysis"
        case .summary:
            return "Combined summary"
        }
    }

    var detailIntro: String {
        switch self {
        case .mission:
            return "Mission-level navigation tracks the user goal across stages like entry, review, and confirmation."
        case .trust:
            return "Trust makes the assistant honest about confidence and suggests safer next steps when uncertainty rises."
        case .surroundings:
            return "The perception layer reads nearby cues so guidance can adapt to what is happening around the user."
        case .continuity:
            return "Continuity keeps guidance from restarting every time the screen shifts or the user gets interrupted."
        case .uiUnderstanding:
            return "This layer infers likely structure from the visible flow so guidance can reason about intent, actions, and friction."
        case .visualAnalysis:
            return "Screenshot analysis uses OCR and layout cues to reconstruct a more visual model of what is on screen."
        case .summary:
            return "The narrative layer merges the best available signals into one spoken explanation and route."
        }
    }

    var iconName: String {
        switch self {
        case .mission:
            return "map.fill"
        case .trust:
            return "checkmark.shield.fill"
        case .surroundings:
            return "camera.viewfinder"
        case .continuity:
            return "arrow.triangle.branch"
        case .uiUnderstanding:
            return "square.grid.2x2.fill"
        case .visualAnalysis:
            return "viewfinder.circle.fill"
        case .summary:
            return "waveform.badge.mic"
        }
    }

    var tint: Color {
        switch self {
        case .mission:
            return Color(red: 0.08, green: 0.42, blue: 0.48)
        case .trust:
            return Color(red: 0.55, green: 0.27, blue: 0.16)
        case .surroundings:
            return Color(red: 0.13, green: 0.40, blue: 0.63)
        case .continuity:
            return Color(red: 0.35, green: 0.29, blue: 0.62)
        case .uiUnderstanding:
            return Color(red: 0.10, green: 0.36, blue: 0.33)
        case .visualAnalysis:
            return Color(red: 0.44, green: 0.28, blue: 0.19)
        case .summary:
            return Color(red: 0.07, green: 0.28, blue: 0.48)
        }
    }

    @MainActor
    func summary(
        viewModel: TransferPrototypeViewModel,
        scanner: LiveAccessibilityScanner,
        visualAnalyzer: VisualScreenAnalyzer
    ) -> String {
        switch self {
        case .mission:
            return viewModel.missionPlan.currentMilestone.title
        case .trust:
            return viewModel.trustSnapshot(
                hasVisualVerification: visualAnalyzer.latestSnapshot != nil,
                surroundings: scanner.snapshot
            ).level.title
        case .surroundings:
            return "\(scanner.snapshot.recognizedText.count) text cues, \(scanner.snapshot.detectedPeopleCount) people"
        case .continuity:
            return viewModel.continuitySnapshot.transition.spokenLabel.capitalized
        case .uiUnderstanding:
            return "\(Int((viewModel.uiUnderstanding.confidence * 100).rounded()))% confidence"
        case .visualAnalysis:
            return visualAnalyzer.latestSnapshot == nil ? "Not analyzed yet" : "\(visualAnalyzer.latestControlRegions.count) controls inferred"
        case .summary:
            return viewModel.context.nextField?.title ?? "Ready for review"
        }
    }
}

private struct DetailPanel<Content: View>: View {
    let title: String
    let subtitle: String
    let accent: Color
    let content: Content

    init(
        title: String,
        subtitle: String,
        accent: Color,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title)
                        .font(.title3.weight(.semibold))
                    Spacer()
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(accent)
                        .frame(width: 42, height: 8)
                }

                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            content
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.white.opacity(0.98), Color.white.opacity(0.92)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 30, style: .continuous)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 28, y: 14)
    }
}

private struct MetricBadge: View {
    enum Tone {
        case light
        case dark
    }

    let title: String
    let value: String
    let tone: Tone

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(tone == .light ? .white.opacity(0.72) : .secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tone == .light ? .white : .primary)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var background: some ShapeStyle {
        switch tone {
        case .light:
            return AnyShapeStyle(Color.white.opacity(0.14))
        case .dark:
            return AnyShapeStyle(Color.black.opacity(0.05))
        }
    }
}

private struct DetailBullet: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(Color.teal.opacity(0.8))
                .frame(width: 7, height: 7)
                .padding(.top, 7)
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

private struct FlexibleTagStack: View {
    let values: [String]

    var body: some View {
        ViewThatFits(in: .vertical) {
            HStack {
                ForEach(values, id: \.self) { value in
                    tag(value)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(values, id: \.self) { value in
                    tag(value)
                }
            }
        }
    }

    private func tag(_ value: String) -> some View {
        Text(value)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.06), in: Capsule())
    }
}

private struct ReviewTransferView: View {
    let form: TransferFormState
    let engine: AccessibilityEngine
    let onAppearReview: () -> Void
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                LabeledContent("Recipient", value: form.recipient)
                LabeledContent("Account", value: form.accountNumber)
                LabeledContent("Amount", value: form.amount)
                LabeledContent("Note", value: form.note)
            }
            .navigationTitle("Review")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Submit") {
                        onSubmit()
                        engine.confirm("Transfer submitted. A confirmation message has been spoken and a success haptic was sent.")
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            onAppearReview()
            engine.confirm("Review screen. Confirm the recipient, account, amount, and note before submitting.")
        }
    }
}
