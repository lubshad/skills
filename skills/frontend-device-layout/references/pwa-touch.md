# Mobile PWA touch styles

```css
@media (pointer: coarse), (max-width: 800px) {
  html.mobile-pwa {
    -webkit-text-size-adjust: 100%;
    text-size-adjust: 100%;
  }

  html.mobile-pwa,
  html.mobile-pwa body,
  html.mobile-pwa :is(.app-shell, .overlay-root, dialog),
  html.mobile-pwa :is(.app-shell, .overlay-root, dialog) * {
    touch-action: manipulation;
    touch-action: pan-x pan-y;
  }

  html.mobile-pwa :is(input, textarea, select, [contenteditable="true"], [contenteditable=""], [contenteditable="plaintext-only"]) {
    font-size: max(1rem, 16px);
  }
}
```

Use the app's actual root selectors. Check computed styles on the touched element and its scrolling ancestors. `manipulation` allows pinch; it is a fallback for engines that lack the two-axis rule. An inner scroll region can limit which ancestor rules participate in gesture handling.

If WebKit still zooms, attach non-passive listeners on the mounted app shell and separate overlay surfaces. Cancel only cancelable multi-touch pinch starts and WebKit gesture events under the same media condition. For double-tap fallback, limit cancellation to a second nearby tap on the same noninteractive target. Exclude controls, links, labels and editable text. Avoid canceling single-touch scrolling, replaying clicks or intercepting desktop wheel or keyboard zoom. Clean up listeners on unmount.
