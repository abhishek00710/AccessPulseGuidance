# AccessPulse Demo Script

## One-line pitch

AccessPulse is a prototype `accessibility intelligence layer` for iOS that combines real-world perception, UI understanding, adaptive guidance, continuity memory, and trust-aware fallback to help users complete high-friction mobile tasks.

## Two-minute version

1. `Open with the gap`
   Existing tools either describe the physical world or read accessible UI. AccessPulse explores the missing middle: AI that understands a difficult app screen and guides the user through it.

2. `Show the mission plan`
   Start on the `Mission plan` card and explain that the system tracks the user goal across screens, not just the current field.

3. `Show the trust card`
   Point out that the assistant exposes confidence and fallback behavior. The important message is not “the AI is always right,” but “the AI knows when to be cautious.”

4. `Show surroundings plus UI understanding`
   Explain that AccessPulse combines nearby text, people detection, screenshot OCR, layout cues, and screen analysis to build one accessibility narrative.

5. `Show adaptive guidance`
   Switch between `Concise`, `Confidence`, and `Fast track` to demonstrate that the guidance is tailored to user needs.

6. `Show continuity`
   Move through the form and call out how the `Continuity memory` card remembers where the user was and resumes the route instead of restarting from the top.

7. `Show review and completion`
   Open the review sheet, then submit, and show how the mission milestones advance from form completion to review to confirmation.

## Five-minute version

### Problem

- Accessibility support in many apps is incomplete.
- VoiceOver depends heavily on developers labeling and structuring UI correctly.
- Camera assistance tools help with the outside world, but they do not guide users through inaccessible in-app tasks.

### What AccessPulse does

- Reads nearby cues through OCR, people detection, and scene classification
- Interprets form-heavy UI through inferred structure and screenshot-based analysis
- Converts that understanding into voice, haptic, and step-by-step guidance
- Maintains continuity across steps and screens
- Tracks the user mission, not only the current field
- Recommends fallbacks when confidence drops

### What to highlight during the demo

- `UI understanding engine`
  The system infers headers, form fields, action zones, and spatial relationships from the visible interface.

- `Continuity memory`
  The guide remembers where the user was working and provides a resume point after interruption or redirection.

- `Mission plan`
  The system understands the difference between entering the flow, completing the form, reviewing, and confirming submission.

- `Trust and fallback`
  The app explicitly surfaces confidence and suggests safer next actions like screenshot analysis or returning to the last confirmed milestone.

## Positioning language

Use:

- `accessibility intelligence layer`
- `guidance engine`
- `UI understanding`
- `continuity-aware assistive navigation`
- `trust-aware fallback`

Avoid:

- `works on any app today`
- `solves accessibility completely`
- `custom object detection for everything`

## Honest scope statement

This is a strong prototype and reference architecture for accessibility intelligence on iOS. It demonstrates the product shape and core reasoning layers in a controlled form-heavy flow. It is not yet a universal assistive layer for every third-party app.

## Best closing line

AccessPulse shows what accessibility can look like when perception, UI interpretation, task memory, and trust-aware guidance are treated as one system.
