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
   - Web: for responsive pages, start with 320×640, 390×844, 768×1024, 1366×768, and 1920×1080 CSS pixels. Include short windows and widths just above and below affected breakpoints.
   - Android and iOS: use the project's device tooling. Include a compact phone and a larger supported device. Check system bars, enlarged text, and the open keyboard on forms. Include tablets or rotation where relevant.
2. Capture the running UI before editing. Wait for fonts, assets, and layout to settle. Match data, theme, scroll position, and animation phase between comparisons. Keep originals separate from each pass. If capture is blocked, identify the missing evidence and continue independent checks.

## Inspect, fix, repeat

1. Open every capture. Compare related screens side by side and inspect suspect areas at full size. Record each issue with its screen, state, size, and observable expected result.
   - Compare heading, body, label, and button sizes. Look for awkward wraps, clipping, and low contrast.
   - Compare margins, alignment, icon sizes, control heights, corners, shadows, and visual emphasis. Check whether artwork or empty space pushes primary actions out of reach.
   - Check horizontal overflow, overlap, scrolling, focus visibility, and touch targets. Allow vertical scrolling where it preserves readable text and usable controls.
2. Fix confirmed issues in scope. Prefer existing tokens and components. Address the shared cause when several sizes fail alike.
3. Recapture affected cases after each pass. Compare with both the baseline and the previous pass. Mark each finding resolved, still present, or blocked. Repeat for remaining issues and regressions. If an issue persists without measurable improvement, investigate the constraint before editing again.

## Verification

Rerun the full set of planned checks after the last edit. Exercise affected controls and return paths, run relevant tests, and check that input and focus survive transitions. Account for every planned case and report unresolved findings and blockers.

Link fresh screenshots grouped by size and theme. Include scrolled views for controls below the fold. For requested video, follow `screen-recording.md`. Verify links, disclose capture-only adjustments, and distinguish observed results from untested cases.
