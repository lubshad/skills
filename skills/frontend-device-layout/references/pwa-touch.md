# Mobile PWA touch styles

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
