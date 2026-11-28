---
name: background-shell-watch
description: Use when a task needs a background shell to check a condition or run an action at intervals until it succeeds or fails.
---

# Background Shell Watch

Use this skill for a session-bound watch with a terminal result. Use scheduled automation for reminders or recurring jobs that should run independently of the session. For author-side pull request follow-up through merge, use `fight-for-merge.md` and its cadence.

1. Define what the shell checks, what action it may take and when, and which observed results mean pending, success, or terminal failure. A check that cannot read the target is different from a target that is still pending. Retry check errors only when the task treats them as retryable. Ask if a missing condition makes the action or stop decision ambiguous.
2. Start one `shell` call with `background: true` in the target working directory. Run the first check immediately. Run checks and actions serially, then sleep for 60 seconds after a pending iteration unless the user specifies another interval. Keep the sleep inside the background shell.
3. Stop on the first terminal result. Run any requested terminal action once, verify that it completed, and print the outcome and its reason. Exit `0` on success or nonzero on terminal failure, including a required action that failed. Apply any user-specified deadline and report expiry separately from the target's result.
4. Use the shell's completion event to report the result. While the watch runs, continue independent work or tell the user it is running. Do not poll the background command from the conversation.

## Verification

Before launch, trace the pending, success, and failure paths. Confirm only pending sleeps, both terminal paths exit, and an action cannot run twice in one iteration. On completion, verify the reported outcome against the shell output and exit status.
