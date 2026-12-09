---
name: background-shell-watch
description: Use when the user invokes @background-shell-watch or asks for a session-bound shell watch that stops on success or failure.
---

# Background Shell Watch

An explicit `@background-shell-watch` invocation selects the `shell` tool with `background: true`. A requested interval sets the delay inside that shell. If shell startup or execution fails, diagnose the error and retry in the shell when appropriate; otherwise report the blocker. Do not create scheduled automation as a fallback or run it alongside the watch. Use scheduled automation only when the user asks for a job that runs independently of the session.

For author-side pull request follow-up through merge, use `fight-for-merge.md` for its cadence and workflow.

1. Define what the shell checks, what action it may take and when, and which observed results mean pending, success, or terminal failure. A check that cannot read the target is different from a target that is still pending. Retry check errors only when the task treats them as retryable. Ask if a missing condition makes the action or stop decision ambiguous.
2. Start one `shell` call with `background: true` in the target working directory. Run the first check immediately and run checks and actions serially. After each pending result, print the [next check time](#watch-time-display) and delay to the shell output. Then call `sleep` directly from Bash: use `sleep 60` by default or the requested interval, such as `sleep 5m`. Call `sleep` from Bash even if a check uses Python. If the deadline comes first, print the deadline wake-up time and wait only until then.
3. Stop on the first terminal result. Run any requested terminal action once, verify that it completed, and print the outcome and its reason. Exit `0` on success or nonzero on terminal failure, including a required action that failed. Apply any user-specified deadline and report expiry separately from the target's result.
4. Use the shell's completion event to report the result. While the watch runs, continue independent work or tell the user it is running. Do not poll the background command from the conversation.

## Watch time display

Show check times and deadlines in shell output and conversation updates using the system's configured time zone unless the user requests another zone. Convert the scheduled instant when displaying it and include the zone abbreviation and UTC offset. For example, use `env -u TZ date -d "@$next_check_epoch" '+%F %H:%M %Z (%:z)'` in the shell that runs the watch.

## Verification

Before launch, trace the pending, success, and failure paths. Confirm each pending wait prints its wake-up time before `sleep`, both terminal paths exit without waiting, and an action cannot run twice in one iteration. On completion, verify the reported outcome against the shell output and exit status.
