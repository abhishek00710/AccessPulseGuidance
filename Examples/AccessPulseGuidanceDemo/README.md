# AccessPulse Guidance Demo

AccessPulse Guidance Demo is a showcase iOS app for a broader idea:

`Universal Accessibility Intelligence Layer`

Instead of treating camera assistance and app navigation as separate tools, this prototype combines:

- real-world perception
- UI understanding
- adaptive voice and haptic guidance
- continuity memory
- task-level mission tracking
- trust-aware fallback behavior

The result is a form-heavy accessibility assistant that can explain what is on screen, what the user is trying to accomplish, what step comes next, and what to do when confidence drops.

## Why this demo matters

Most accessibility tools solve one side of the problem:

- camera tools describe the world around the user
- screen readers read accessible UI elements
- human-assistance tools help in exceptional cases

This prototype explores the missing layer between them:

`AI that interprets app UI like a human and guides the user through high-friction workflows`

The current reference flow is a banking-style transfer experience, but the architecture is meant to generalize to other form-heavy tasks.

## What the demo shows

- Live screen-context summarization for the active form
- UI understanding that infers likely structure, primary action, friction points, screen zones, and spatial relationships
- Screenshot-based visual analysis using OCR and layout cues from the visible UI
- OCR-based surroundings reading and nearby-person detection
- Scene cues from Vision image classification plus derived contextual hints
- Adaptive guidance modes: `Concise`, `Confidence`, and `Fast track`
- Cross-screen continuity memory so the assistant can resume where the user left off
- Mission-level tracking across entry, form completion, review, and confirmation
- Trust and fallback guidance that explains confidence and recommends the safest next action
- Voice and haptic guidance for the next required step

## Platform split

The reusable core lives in [AccessPulseAccessibilityKit](/Users/abhishekgangdeb/Documents/Playground/AccessPulseGuidance/Packages/AccessPulseAccessibilityKit).

This app is the reference client for that package and demonstrates how the SDK can power a guided accessibility flow.

## Architecture

- `AccessPulseAccessibilityKit`
  Reusable accessibility core for screen summaries, UI inference, screenshot analysis, surroundings analysis, continuity memory, mission planning, trust evaluation, and guidance planning.
- `AccessPulseGuidanceDemo`
  Showcase app that imports the package and presents a complete voice/haptic guided transfer flow.

## Build

```bash
xcodebuild -project AccessPulseGuidanceDemo.xcodeproj -scheme AccessPulseGuidanceDemo -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## Test on a concrete simulator

```bash
xcodebuild -project AccessPulseGuidanceDemo.xcodeproj -scheme AccessPulseGuidanceDemo -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.2' CODE_SIGNING_ALLOWED=NO test
```

## Demo presets

The app reads these optional launch environment variables:

- `ACCESSPULSE_RECIPIENT`
- `ACCESSPULSE_ACCOUNT`
- `ACCESSPULSE_AMOUNT`
- `ACCESSPULSE_NOTE`
- `ACCESSPULSE_ACKNOWLEDGED`
- `ACCESSPULSE_VOICE`
- `ACCESSPULSE_HAPTICS`
- `ACCESSPULSE_SCENE_TEXT`
- `ACCESSPULSE_PEOPLE`

These let you start the demo in partially completed or scenario-specific states for presentations and UI tests.

## Suggested live demo flow

1. Start with the hero, mission, and trust cards to frame the system as an accessibility intelligence layer, not just a screen reader.
2. Show the surroundings scan and explain that the app combines nearby cues with UI understanding.
3. Walk through the UI understanding and screenshot analysis cards to show how the system infers structure even without explicit accessibility labels.
4. Switch guidance modes to demonstrate adaptive planning.
5. Move through the transfer form and show continuity memory updating as the user progresses.
6. Open review, then submit, to show mission-level milestone tracking across screens.
7. End on the trust card and explain fallback recommendations when confidence drops.

## Related guide

Use [DemoScript.md](/Users/abhishekgangdeb/Documents/Playground/AccessPulseGuidance/Examples/AccessPulseDemo/DemoScript.md) for a tighter presentation script aimed at judges, media, or technical reviewers.
