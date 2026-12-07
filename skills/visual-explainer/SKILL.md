---
name: visual-explainer
description: Use when visually explaining a plan, implementation, workflow, comparison, or concept with an image or interactive HTML.
---

# Visual Explainer

**Show behavior, not decorative arrows around prose.** Answer what happens, why, and what changes with one dominant visual and minimal supporting copy.

## Workflow

1. **Scope.** Identify the audience, question, evidence, and permissions. Use inspected sources for existing behavior; label proposals, assumptions, and open decisions. Keep discussion-only requests in chat.
2. **Model.** Identify actors, trigger, decisions, visible and persisted results, and relevant failure paths. Choose a diagram that makes their order and relationships clear. Use short labels and distinguish states with more than color.
3. **Choose the format.** For an authorized visual artifact with no required format, use the image generation tool first if available. Choose HTML when the tool is unavailable, fails to return an image, or the user requests HTML or working interactions.
4. **Image.** Send the image tool the diagram layout, exact labels, arrow directions, branches, and evidence status. Use only details safe to share with the tool. Generate one PNG and wait for the result. For project documentation, use the [workspace output rule](VISUAL-GUIDE.md#1-establish-mode-and-scope).
5. **HTML.** Follow the [visual guide](VISUAL-GUIDE.md) and adapt the [starter template](templates/visual-explanation.html). The guide owns HTML layout, accessibility, interactions, and browser validation.

## Verification

- **Image:** Inspect the returned PNG for readable labels, correct arrows, complete branches, and agreement with the evidence. Lead with the image or its link and give a short text summary. State any material defects or checks you could not complete.
- **HTML:** Use the guide’s [browser checks](VISUAL-GUIDE.md#5-serve-and-validate-in-the-browser) and [delivery rules](VISUAL-GUIDE.md#6-deliver-concisely). If HTML is a fallback, state why image generation was unavailable or unsuccessful.
