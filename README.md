# love_court

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Share Card Manual QA Checklist

### 1) Pre-check
- Run app with a verdict available (reach `VerdictScreen`).
- Confirm `Share Card` button is visible.
- In debug mode, confirm `Preview Share Card (Debug)` is shown.

### 2) Card Content Safety
- Confirm card contains:
  - `LOVE Court` title
  - Heat badge label only (no numeric score)
  - Applied Articles (Article 1~5 if present)
  - Closing Principle line (Article 6 as principle only)
  - Judge Summary
  - 2~4 mediation suggestions
  - Judge Closing Comment
  - Footer disclaimer: `For fun & reconciliation. Not legal advice.`
- Confirm card does **not** contain:
  - Raw chat transcript
  - Internal debug evidence
  - Blame-oriented wording added by UI

### 3) Rendering Quality
- Tap `Share Card`.
- Confirm no crash/snackbar error.
- Confirm output image is not blurry (high-resolution PNG).
- Confirm long text is truncated with ellipsis and layout remains stable (no internal scroll).

### 4) Web Behavior
- Platform: Flutter Web (Chrome/Edge).
- Tap `Share Card`.
- Confirm file is downloaded as `love_court_verdict.png`.
- Open downloaded PNG and verify content/safety items from sections 2 and 3.

### 5) Mobile Behavior
- Platform: Android/iOS.
- Tap `Share Card`.
- Confirm OS share sheet opens.
- Confirm shared item is PNG image (`love_court_verdict.png` from temp path).
- Share to a target app and verify image readability.

### 6) Regression Spot Check
- RED mode verdict: card renders and shares normally.
- Verdict with very long summary/suggestions/comment: no overflow crash.
- Verdict with fewer suggestions: still shows at least 2 bullet points.
