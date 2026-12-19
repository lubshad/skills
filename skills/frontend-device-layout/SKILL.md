---
name: frontend-device-layout
description: Use when changing device-class layouts, responsiveness, scroll ownership, safe areas, admin density, mobile PWA zoom and touch gestures, or mobile fallbacks.
---

# Device Layout

Design by class, scale within class, and reflow at class boundaries or unreadable content—not through zoom/transforms, clipping, overlap, or hidden primary actions. Keep fixed-format controls stable across labels/icons/hover/loading; wrap/truncate with clear context or constrain text widths.

- Mobile: one-column, touch-first vertical flows, reachable/sticky actions and fullscreen complex tasks.
- Tablet: retain desktop hierarchy with fewer columns and touch-friendly spacing.
- Desktop/admin: dense scanning/comparison, stable navigation, visible controls, keyboard/mouse use and persistent toolbars/footers. Narrow fallback does not replace the desktop-first workflow.

## Scroll ownership

Document pages scroll naturally; PWA installation is not a fixed-shell mandate. Bounded app shells stay within available viewport, scrolling only named content regions while headers/navigation/actions stay outside. Long content, short landscape, and keyboards cannot strand focus/actions. Keep browser zoom and panning available when locking document scroll. Apply the mobile PWA gesture policy below where it matches. Adapters own viewport/overflow/keyboard syntax.

Admin tables fill shell space with top controls/pagination reachable. Desktop tab pages change through visible tabs, not horizontal swipe/drag; gestures are narrow-screen fallback only.

## Mobile PWA zoom and touch gestures

For mobile PWAs in a browser or standalone, follow Any Service when the primary pointer is coarse **or** the viewport is at most 800 CSS pixels wide. Scope the rules to the PWA document, including portalled sheets and dropdowns. On shared origins, apply a root class only while the PWA is mounted. Leave ordinary websites, desktop review controls and native apps unchanged.

```css
@media (pointer: coarse), (max-width: 800px) {
  html.mobile-pwa {
    touch-action: pan-x pan-y;
    -webkit-text-size-adjust: 100%;
    text-size-adjust: 100%;
  }

  html.mobile-pwa :is(input, textarea, select, [contenteditable="true"], [contenteditable=""], [contenteditable="plaintext-only"]) {
    font-size: max(1rem, 16px);
  }
}
```

- Restrict pinch and double-tap zoom where supported. Preserve both scrolling axes and test nested scrollers. Scope custom gesture handling to its control.
- Keep editable text at least 16 CSS pixels to reduce iOS focus zoom. Preserve larger type and check computed styles after component overrides.
- This can limit magnification for low-vision users. Keep browser zoom, OS accessibility overrides and larger text settings available. Use normal viewport metadata; avoid scale caps and document-wide gesture cancellation.

## Safe areas, once

For prototypes/production/browser/standalone, clear **content and controls**, not the shell: backgrounds/hero/media/backdrops remain edge-to-edge. Derive native runtime top/bottom/left/right insets with zero fallback, naturally updating by orientation/mode; no device-name/universal offsets.

Consume each inset once. Flowing headers/content inherit their spacer/parent clearance; fixed/absolute controls bypass flow and need own edge offsets from the same source plus intended gap, unless their containing block is already inset. Audit profile/menu/back, camera previews, notices, nav/actions, media controls, and landscape sides.

Simulated profile insets/OS chrome belong only to desktop previews; actual mobile uses native values. Next.js uses `nextjs-responsive-scaling.md`; Flutter uses matching layout adapters.

## Verification

Check zero/nonzero insets, portrait/landscape, browser/standalone, flow and overlay clearance exactly once, unchanged shell/background bounds, reachable top/bottom/side actions, and no clipping/document overflow. Injected insets support regression checks but do not replace real-device verification.

For mobile PWAs, check 800 and 801px with a fine pointer and a wider coarse-pointer tablet. Test pinch, double-tap, horizontal and vertical scrolling, keyboard focus in fields and dropdown searches, and 200% desktop browser zoom. Report browser overrides and any gestures unverified on real devices.
