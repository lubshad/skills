---
name: screen-recording
description: Use when the user requests a screen recording or video walkthrough of a mobile, web, or desktop app, including journeys that leave the browser tab.
---

# Screen Recording

Record the requested app journey and save the video in `recordings/` at the root of the current working directory.
This skill covers requested recordings, not screenshots, performance traces, video-player implementation, or routine UI checks without a recording request.

## Workflow

1. **Target.** Identify the app and requested journey. Resolve the current working directory once; use `<current-directory>/recordings/` even if later commands run elsewhere. Read `project-connections.md` when locating a connected app, URL, or device environment.
2. **Tool readiness.** Select the branch below for each surface the journey touches. Verify that the interaction tools are connected and the recorder covers every requested surface. Choose the [delivery format](#delivery-format) and check `ffmpeg -encoders` for the required encoders.
3. **Capture.** Create the output directory if needed and apply the [Git ignore rule](#git-ignore). Use a unique descriptive filename with a timestamp and the actual video extension. Start before the first requested interaction. Keep recording through sign-in and approval prompts. Stop and finalize after the last interaction or, if possible, when the journey fails.
4. **Save.** Transfer or decode the completed video into the output directory when the tool returns remote bytes, base64, or a tool-local artifact. Preserve existing recordings. The destination is project-relative `recordings/`, not the filesystem directory `/recordings/`.
5. **Encode.** Preserve the raw capture as a working file. If encoding fails, keep the source and report the blocker.
6. **Verify and deliver.** Apply [Verification](#verification) and link the finished recording using [Report delivery](#report-delivery).

## Delivery format

Encode and deliver exactly one video per requested recording. Honor an explicit format request; otherwise detect the system running the session (`uname -s` on Unix):

- **Linux:** WebM (VP9/Opus) for OpenCode preview. Some Linux players lack H.264 support.
- **macOS (`Darwin`), Windows, other or unknown systems:** MP4 (H.264/AAC).

Set `capture` to the saved source and `base` to a unique output path without an extension under `recordings/`. Run only the command for the selected extension:

```sh
ffmpeg -n -i "$capture" -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2,setsar=1" -c:v libvpx-vp9 -row-mt 1 -crf 30 -b:v 0 -pix_fmt yuv420p -c:a libopus -b:a 96k "$base.webm"
ffmpeg -n -i "$capture" -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2,setsar=1" -c:v libx264 -preset slow -crf 28 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 96k "$base.mp4"
```

## Git ignore

If `git rev-parse --show-toplevel` run from the resolved working directory returns that same directory, ensure its root `.gitignore` covers `/recordings/`. Append that rule if needed, preserving existing entries and tracked files. Verify with `git check-ignore --no-index -- recordings/`. If the working directory is a subdirectory of a repository or is outside Git, leave ignore files alone.

## Report delivery

- **Short delivery:** for a single recording with a brief outcome, return the video link and outcome in the response; a report file is optional.
- **Large report:** when delivery covers multiple journeys or needs detailed steps, findings, or evidence sections, write a uniquely named HTML report in the resolved `recordings/` directory instead of a Markdown report. Honor an explicit user request for another format.
- Organize the HTML with an outcome summary, section links, and one section per journey or finding. Include the observed result, relevant steps, capture limits, and the matching video; distinguish completed, failed, and unverified work.
- Use a native `<video controls preload="metadata">` player with a relative `src` and a direct download link to the same adjacent file. If playback is unsupported, state the limit.
- Keep report styling inline and independent of remote assets. Escape inserted text and attribute values. Use readable, responsive sections and descriptive headings; native controls must remain keyboard-accessible. Share the HTML together with its referenced videos so relative links continue to work.
- Before delivery, confirm each media link resolves to the intended saved file. Check the HTML in an available browser for layout and playback, and state any check that could not be run. Return the HTML report link as the main deliverable and keep the final message brief.

## Android and iOS apps

- Use Appium for device interactions and screen recording. Load `appium-skill` if listed. Otherwise use `appium driver list --installed` and the installed platform driver's documentation to verify recording support.
- **Resume:** Verify existing builds match the requested variant and source revision. Reuse valid builds and finalized captures. Preserve partial files and check the device state before repeating any action with side effects.
- For Android emulators:
  1. Check running emulators, active sessions and captures without disturbing them. Treat uncertain ownership as busy. Never interrupt another session’s recording. If no emulator is running, you may reserve and boot one existing compatible Android Virtual Device (AVD).
  2. Before attaching or booting, atomically reserve the AVD with `mkdir "$HOME/.cache/android-emulators/<AVD-name>.lock"` on the emulator host after creating the parent directory. Write a unique task ID to `token` and retain it across retries. Recheck availability under the lock. If busy, release your newly acquired claim and try the next candidate.
     - **Existing lock:** Reuse only if the token matches this interrupted task, the previous worker has stopped, and the AVD is free. Skip missing, unknown or foreign tokens regardless of age. Recheck the token before attaching and before cleanup.
  3. If all compatible running emulators are busy, ask once: **Start another emulator or wait for one to become free?**
     - **Start another:** Reserve and boot a separate compatible AVD. Ask before creating a new AVD.
     - **Wait:** Run one cancellable background job that checks running emulators and attempts reservation every **60 seconds** without prompting again. Stop polling on acquisition or cancellation. Once reserved, confirm the task is active and the token matches, then immediately resume recording setup on the reserved serial.
  4. Hold the lock through capture finalization and session teardown. On completion, failure or cancellation, release only locks matching your token, including any acquired during cancellation.
- For iOS simulators only, select a device before starting the app session:
  1. Check running devices and active sessions. Reuse a compatible idle device. If ownership is unclear, ask the user whether another session is using it.
  2. If all compatible running devices are busy, leave them untouched. Ask the user to choose: wait for one to become free or start another. If they choose to wait, confirm the device is free before attaching.
  3. Get explicit user approval before creating a virtual device or running an additional instance. If no device is running, you may boot one existing compatible device.
- **Server readiness:** Start a task-owned Appium server in the background on a free loopback port. Save its process ID and log. Continue when `GET /status` returns `value.ready: true` from that server. Bound startup to 30 seconds including HTTP timeouts. The server stays running through capture.
  - On early exit or timeout, inspect the log and port owner. Stop only the verified task-owned process. Retry once after correcting the cause (for example, choose another port after a bind conflict). If still blocked, report the failed check and relevant redacted error.
- **Device readiness:** Confirm the app session targets the reserved device and check the driver's recording prerequisites. On success, failure or cancellation, finalize any active capture, close the task's app session and stop its server before releasing reservations.
- Use the driver's supported start/stop recording operations and export the resulting video. If unsupported or disconnected, report the missing capability or setup and ask for the needed user action.

## Web apps

- Use the browser-extension MCP (`browse`) for in-tab interactions, including mobile-sized pages, PWAs, and Flutter Web. Its server instructions own browser interaction; the `browser` companion covers the separate in-app browser and is not required for this branch. If the journey leaves the tab, follow **Desktop and OS surfaces** for those steps and for capture that spans the handoff.
- Discover `browse.status`, `browse.navigate`, `browse.snapshot`, `browse.recording`, and file-transfer tools before use. Check the connection with `status`; if disconnected, relay its `nextStep` to the user and wait. If the MCP or recording tool is unavailable, ask the user to enable it before continuing.
- Open the target with `navigate` and retain the returned `tab` for every capture and interaction call. Use an existing user tab only when lent or explicitly requested. Follow inspect–act–verify with fresh snapshots around interactions.
- Start `recording` with `action: "start"`, the target `tab`, and a unique `.mkv` capture path before the journey; encode it in the Encode step. Set `maxDurationMs` to bound capture.
- Stop with `recording` using `action: "stop"` and the same `tab`, including after a failed journey where possible. Inspect the returned `path`, `bytes`, `durationMs`, `frameCount`, and any `endedBecause` value for empty or truncated capture. A screenshot, trace, or `demonstrate` action log does not satisfy a video request.
- Save directly to the resolved output directory only when it is inside the MCP's allowed file roots and on the same filesystem. Otherwise record in an allowed private folder, then transfer the completed file to the local output directory using supported file operations. A tool-host path alone is not evidence of a local save; report blocked transfer or verification explicitly.
- Finalize and save the recording before closing tabs opened for this task. Leave lent user tabs open.

## Desktop and OS surfaces

- Use the `agent-desktop` MCP for native desktop app interactions and OS steps outside the browser tab, such as file pickers, system dialogs, and handoffs to another app. Use `browse` for the in-tab steps of the same journey.
- Discover the available MCP operations and confirm the tool is connected to the intended desktop session. Verify it can inspect and interact with the target window, including an elevated app if the test requires one.
- Confirm video capture and export support before starting. For one continuous browser-to-desktop video, use desktop capture that covers both surfaces and start it before the first browser step. If the user requested separate clips, each surface can use its own recorder. Use the smallest capture area that covers the requested journey.
- Run each desktop step against a fresh view of the target and verify its result. If `agent-desktop` is unavailable or the requested capture or export is unsupported, name the missing capability and report which steps or footage are blocked. A browser tab recording cannot cover an OS window.

## Verification

- Required platform tool was available and connected before capture.
- Capture was stopped and finalized; the saved video is under the resolved `recordings/` directory without overwriting existing files.
- Each requested recording has one finished video. A probe or decoder confirmed the selected video codec and positive duration. Report failed or unavailable checks. Claim target-player compatibility only after testing playback there.
- Delivery format follows Report delivery; HTML media links resolve, and layout/playback checks or their limits are reported when an HTML report is produced.
- Final response gives the saved path and any incomplete journey or capture failure. A documentation-only change to this skill does not require a live recording.
