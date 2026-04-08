# AccessPulse Architecture

## Core idea

AccessPulse is not just a screen reader and not just a camera assistant.

It is a layered system that tries to answer five questions:

1. What is around the user?
2. What is on the screen?
3. What is the user trying to accomplish?
4. What should happen next?
5. How certain is the system?

## System layers

### 1. Perception layer

Purpose:
- Gather real-world context that may affect the user task.

Current inputs:
- OCR text from the camera
- nearby-person detection
- image classification and scene cues

Current outputs:
- `SurroundingsSnapshot`
- visible text
- safety notes
- derived scene descriptions

Why it matters:
- It gives the guidance engine context beyond the app itself.

### 2. UI understanding layer

Purpose:
- Infer the likely structure and meaning of the current interface.

Current inputs:
- form state
- screen context
- screenshot OCR regions
- detected layout rectangles

Current outputs:
- `UIUnderstandingSnapshot`
- inferred screen type
- UI elements
- reading order
- semantic zones
- spatial relationships
- friction points
- confidence

Why it matters:
- This is the key differentiator. It aims to interpret UI the way a human would, even when accessibility metadata is incomplete.

### 3. Guidance layer

Purpose:
- Turn perception and UI understanding into helpful instructions.

Current outputs:
- combined spoken summaries
- action plans
- adaptive routes
- confidence-oriented or fast-track guidance

Key idea:
- The system should not only describe the interface. It should help the user move through it.

### 4. Continuity layer

Purpose:
- Remember progress across changes, interruptions, and screen transitions.

Current outputs:
- resume point
- transition type
- continuity summary

Why it matters:
- Accessibility guidance becomes much more useful when it can resume instead of restarting.

### 5. Mission layer

Purpose:
- Understand the broader task across multiple stages.

Current outputs:
- `GuidanceMissionPlan`
- milestones for entry, completion, review, and submission
- task-level progress summaries

Why it matters:
- It lets the system guide the user toward the outcome, not just the next field.

### 6. Trust layer

Purpose:
- Communicate uncertainty and choose safer fallback behavior.

Current outputs:
- trust level
- reasons for confidence or caution
- recommended fallback

Why it matters:
- A credible accessibility assistant must know when to slow down, verify, or recover.

## Package and app split

### Shared package

[AccessPulseAccessibilityKit](/Users/abhishekgangdeb/Documents/Playground/AccessPulseGuidance/Packages/AccessPulseAccessibilityKit)

Responsibilities:
- models
- UI understanding
- narrative composition
- continuity
- mission planning
- trust and fallback logic

### Reference client

[AccessPulse Guidance Demo](/Users/abhishekgangdeb/Documents/Playground/AccessPulseGuidance/Examples/AccessPulseDemo)

Responsibilities:
- present the prototype experience
- connect camera scanning, screenshot analysis, and form flow
- demonstrate spoken and haptic guidance
- showcase the reasoning stack in a concrete scenario

## What is real today

- Controlled form-heavy flow guidance
- Live surroundings scan
- Screenshot OCR and layout-cue analysis
- Reading order and spatial explanation
- Adaptive planning
- Resume and mission tracking
- Trust-aware fallback

## What is not claimed yet

- universal support for arbitrary third-party apps
- custom object detection for every object class
- complete replacement of platform accessibility APIs

## Strongest next expansions

- richer role inference for visually detected controls
- broader screen archetypes beyond banking and forms
- SDK ergonomics for host-app integration
- more validation with real inaccessible interface examples

## Suggested external framing

For demos, talks, and public writing, the most accurate high-level framing is:

`AccessPulse is a prototype accessibility intelligence layer for iOS that combines perception, UI understanding, continuity, and trust-aware guidance to help users complete high-friction mobile tasks.`
