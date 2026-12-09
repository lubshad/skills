---
name: visual-explainer
description: Use when visually explaining a plan, implementation, workflow, comparison, or concept.
---

# Visual Explainer

**Show behavior, not decorative arrows around prose.** Answer what happens, why, and what changes with one dominant visual and minimal supporting copy.

## Workflow

1. **Scope.** Identify the audience, question, evidence, and permissions. Use inspected sources for existing behavior; label proposals, assumptions, and open decisions. Keep discussion-only requests in chat.
2. **Model.** Identify actors, trigger, decisions, visible and persisted results, and relevant failure paths. Choose a diagram that makes their order and relationships clear. Use short labels and distinguish states with more than color.
3. **Choose one format** for an authorized visual:
   - **HTML only if the user explicitly requests HTML.** Follow the [visual guide](VISUAL-GUIDE.md) and adapt the [starter template](templates/visual-explanation.html).
   - **Otherwise, use `generate_image`.** Create `<session-working-directory>/generated_images/` if needed and apply the [Git ignore rule](#git-ignore). Pass a unique, descriptive, timestamped `.png` path there. Specify the layout, exact labels, arrow directions, branches, and evidence status using details safe to share with the tool. Generate one PNG and wait for the result. If the tool is unavailable or returns no image, report the blocker and stop.

## Git ignore

If `git rev-parse --show-toplevel` run from the session’s working directory returns that same directory, ensure its root `.gitignore` covers `/generated_images/`. Append that rule if needed, preserving existing entries and tracked files. Verify with `git check-ignore --no-index -- generated_images/`. If the working directory is a subdirectory of a repository or is outside Git, leave ignore files alone.

## Verification

- **Image:** Confirm the PNG was saved at the requested path. Inspect it for readable labels, correct arrows, complete branches, and agreement with the evidence. Lead with the saved image or its link and give a short text summary. State any material defects or checks you could not complete.
- **HTML:** Use the guide’s [browser checks](VISUAL-GUIDE.md#5-serve-and-validate-in-the-browser) and [delivery rules](VISUAL-GUIDE.md#6-deliver-concisely).
