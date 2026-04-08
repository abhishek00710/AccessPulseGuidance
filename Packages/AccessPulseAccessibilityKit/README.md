# AccessPulseAccessibilityKit

AccessPulseAccessibilityKit is the shared reasoning core behind the AccessPulse prototype.

It is designed as a reusable `accessibility intelligence layer` for iOS-style workflows, especially high-friction experiences such as forms, review steps, and confirmation flows.

## What the package covers

- Screen-context summarization
- UI-structure inference for form-heavy flows
- Visual UI inference from screenshot OCR regions and layout cues
- Camera-surroundings summarization
- Form progress modeling
- Adaptive action-plan generation
- Continuity memory and resume logic
- Mission-level milestone tracking across screens
- Trust evaluation and fallback recommendation
- Environment-driven launch configuration helpers

## Version

Current package version constant: `0.1.0`

## Main types

- `TransferFormState`
  Model a form-heavy workflow and compute completion state, warnings, and next required field.
- `ScreenContext`
  Generate a spoken summary of the current screen state.
- `UIUnderstandingEngine`
  Infer likely screen structure, primary actions, friction points, zones, and relationships.
- `UIUnderstandingSnapshot`
  Describe inferred screen type, detected UI elements, issues, and confidence.
- `UIScreenArtifact`
  Represent OCR-derived text regions and visual control candidates from a captured screen.
- `VisualUIUnderstandingEngine`
  Infer UI structure from screenshot text and layout placement.
- `SurroundingsSnapshot`
  Describe nearby people, visible text, and inferred scene cues.
- `SurroundingsAnalyzer`
  Convert raw camera observations into accessible surroundings language.
- `GuidancePlanner`
  Produce next-step guidance and adaptive action plans.
- `GuidanceContinuityEngine`
  Preserve context across interruptions and screen changes.
- `GuidanceMissionPlanner`
  Track milestone progress across a larger user goal.
- `GuidanceTrustEngine`
  Evaluate confidence, explain uncertainty, and recommend fallback actions.
- `AccessibilityNarrativeComposer`
  Merge on-screen and surroundings context into one spoken summary.
- `DemoLaunchConfiguration`
  Apply deterministic launch presets for demos and UI tests.

## Example

```swift
import AccessPulseAccessibilityKit

let form = TransferFormState(
    recipient: "Ava Patel",
    accountNumber: "12345678",
    amount: "250.00",
    note: "Consulting invoice",
    isAcknowledged: false
)

let uiUnderstanding = UIUnderstandingEngine.analyze(
    context: form.context,
    form: form
)

let continuity = GuidanceContinuityEngine.update(
    previous: nil,
    context: form.context,
    uiUnderstanding: uiUnderstanding,
    lastFocusedField: form.nextIncompleteField
)

let mission = GuidanceMissionPlanner.missionPlan(
    context: form.context,
    continuity: continuity,
    hasReviewed: false,
    hasSubmitted: false
)

let trust = GuidanceTrustEngine.evaluate(
    uiUnderstanding: uiUnderstanding,
    continuity: continuity,
    mission: mission,
    hasVisualVerification: false,
    surroundings: .empty
)

let actionPlan = GuidancePlanner.actionPlan(
    for: uiUnderstanding,
    mode: .confidence,
    continuity: continuity
)
```

## Reference client

The package is consumed by the demo app at [AccessPulse Guidance Demo](/Users/abhishekgangdeb/Documents/Playground/AccessPulseGuidance/Examples/AccessPulseDemo).

## Verify

```bash
env SWIFTPM_MODULECACHE_OVERRIDE=/tmp/AccessPulsePkgModuleCache CLANG_MODULE_CACHE_PATH=/tmp/AccessPulsePkgClangCache swift test
```
