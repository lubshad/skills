---
name: iterative-ui-refinement
description: Use when reviewing screenshots, iterating on visible UI defects, checking responsive proportions, or matching styles across existing web, Android, and iOS screens.
---

# Iterative UI refinement

## Scope

Identify the target screens, reference, and permitted changes. For “make these feel like one product,” match colors, typography, and control styling. Preserve the layout, artwork, content, actions, and navigation unless the user requests changes to them. Skip this workflow for nonvisual edits and capture-only requests.

For visual changes, start with `frontend-design-consistency.md`. Use `frontend-theming.md` for styling and `frontend-device-layout.md` for layout changes. For review-only requests, inspect the evidence and report findings without editing.

## Establish the baseline

1. List the combinations to check: screen, state, size, and supported theme. Include the user's example and affected states such as filled, validation, loading, or expanded. Use safe test data.
   - **Web:** For responsive pages, run the responsive web checks below. Add short windows and widths just above and below affected breakpoints.
   - **Mobile apps (Android and iOS):** Use the project's device tooling. For each affected platform, check only two layouts: one phone and one tablet. Capture each in light and dark mode where supported. Check system bars, enlarged text, and the open keyboard on forms. Report any unsupported or unavailable layout. Skip the web viewport checks.
2. Capture the running UI before editing. Wait for fonts, assets, and layout to settle. Match data, theme, scroll position, and animation phase between comparisons. Keep originals separate from each pass. If capture is blocked, identify the missing evidence and continue independent checks.

## Responsive web checks

Use the project's browser tooling. Capture every row in light and dark mode where supported. Set the CSS viewport and device pixel ratio (DPR) separately. Verify the saved viewport image dimensions at device scale.

| Display | CSS viewport | DPR | Screenshot pixels |
|---|---|---|---|
| iMac 4.5K | 2240×1260 | 2× | 4480×2520 |
| Desktop | 1920×1080 | 1× | 1920×1080 |
| Laptop | 1366×768 | 1× | 1366×768 |
| Tablet | 768×1024 | 2× | 1536×2048 |
| Mobile | 390×844 | 3× | 1170×2532 |
| Small mobile | 320×640 | 2× | 640×1280 |

Measure sidebar and main content widths in CSS pixels. Compare their proportions across sizes. Check for oversized navigation, excessive gutters, clipped labels, and unintended horizontal scrolling. Exercise expanded and collapsed sidebars and open and closed mobile drawers where available. Verify toggles remain reachable on both sides of each breakpoint.

## Inspect, fix, repeat

1. Open every capture. Compare related screens side by side and inspect suspect areas at full size. Record each issue with its screen, state, size, and observable expected result.
   - Compare heading, body, label, and button sizes. Look for awkward wraps, clipping, and low contrast.
   - Compare margins, alignment, icon sizes, control heights, corners, shadows, and visual emphasis. Check whether artwork or empty space pushes primary actions out of reach.
   - Check horizontal overflow, overlap, scrolling, focus visibility, and touch targets. Allow vertical scrolling where it preserves readable text and usable controls.
2. Fix confirmed issues in scope. Prefer existing tokens and components. Address the shared cause when several sizes fail alike.
3. Recapture affected cases after each pass. Compare with both the baseline and the previous pass. Mark each finding resolved, still present, or blocked. Repeat for remaining issues and regressions. If an issue persists without measurable improvement, investigate the constraint before editing again.

## Verification

Rerun the full set of planned checks after the last edit. Exercise affected controls and return paths, run relevant tests, and check that input and focus survive transitions. Account for every planned case and report unresolved findings and blockers.

For responsive web changes, provide a side-by-side before-and-after comparison for each changed layout. Link fresh screenshots for every tested device, grouped by theme. Include scrolled views for controls below the fold. For requested video, follow `screen-recording.md`. Verify links, disclose capture-only adjustments, and distinguish observed results from untested cases.
