# AI Notifier

A menu-bar macOS app that periodically runs an AI agent (`claude -p <prompt>` or `agent -p <prompt>`), captures stdout, uses a second agent call to semantically diff the new report against the previous one, and surfaces new signal as a persistent notification panel in the top-right of the screen.

Target: Apple Silicon, macOS 14+.

## Build

Needs Xcode Command Line Tools (`xcode-select --install` if missing).

```
./build.sh
```

Output: `build/AI Notifier.app`

## Run

```
open "build/AI Notifier.app"
```

Or drag `AI Notifier.app` into `/Applications` and launch it from there.

The first launch puts a bell icon in the menu bar. Open **Settings…** and configure:

- **Binary path**: full path to `claude` or `agent` (e.g. `/opt/homebrew/bin/claude`). `which claude` will tell you.
- **Prompt**: the prompt passed to the polling agent. The agent is invoked as `<binary> -p <prompt>` — whatever the agent writes to stdout is the report.
- **Interval (min)**: default 60.

Tick 1 after launch always shows the report. Subsequent ticks run a second agent invocation with a diff prompt; if the first line of its stdout starts with `DIFFERENT`, the rest is displayed (one-paragraph summary + links). If it starts with `SAME`, nothing is shown.

## Behavior

- Menu bar icon: `bell` (idle), `bell.badge` (poll running), `bell.slash` (last tick failed).
- Notifications stack vertically below the top-right of the screen. They do not steal focus. They persist until dismissed (× button on each, or **Dismiss all** in the menu).
- Cap of 10 visible panels — oldest is dropped when an 11th arrives.
- No state persisted across app restarts — on restart, tick 1 behaves like first launch.
- Logs: `~/Library/Logs/AINotifier/ai-notifier.log` (also available via **Reveal logs in Finder** in the menu).
- Subprocess timeout: 5 min. On timeout, the tick is skipped; next tick runs at the next interval.

## Install to /Applications

```
cp -R "build/AI Notifier.app" /Applications/
```

First launch from `/Applications` will be blocked by Gatekeeper because the app is unsigned. Either:

1. Right-click the app → **Open** → **Open** in the prompt. This whitelists it forever.
2. Or System Settings → Privacy & Security → scroll to the bottom → **Open Anyway**.

## Launch at login

Turn on **Launch at login** in Settings. This uses `SMAppService.mainApp`, which registers the current bundle path with `launchd`. If you move the `.app` after enabling it, toggle off and on to re-register.

## Share with teammates

Because the app is ad-hoc signed, teammates will also hit Gatekeeper on first launch. Two paths:

**A. Send the unsigned `.app` (2–3 people, free)**

```
cd build
zip -r "AI Notifier.zip" "AI Notifier.app"
```

Tell recipients to unzip, move to `/Applications`, then **right-click → Open** the first time. Works on any Mac.

**B. Developer ID signing + notarization (wider distribution, $99/yr)**

If you grow past a handful of users, sign up for an Apple Developer account, get a **Developer ID Application** certificate, and replace the `codesign --sign -` line in `build.sh` with your identity, then add a notarization step. No code changes needed — purely a build-step change. Once done, users get the standard "downloaded from internet" prompt instead of Gatekeeper blocking.

## Uninstall

```
rm -rf "/Applications/AI Notifier.app"
defaults delete com.mstanek.ainotifier
rm -rf ~/Library/Logs/AINotifier
```

If you enabled **Launch at login**, also remove it in System Settings → General → Login Items.

## Limitations

- **Fullscreen apps**: the notification panel is at `.statusBar` level with `.fullScreenAuxiliary` collection behavior, but some fullscreen contexts still hide it until you exit fullscreen.
- **MDM popups** (Jamf, Kandji, Privacy prompts) can briefly cover the panel; the panel is not destroyed and reappears when those close.
- **Sleep**: polling pauses while the Mac sleeps; resumes on wake.
- **No sandboxing**: required to spawn arbitrary subprocesses. Means this cannot ship via the Mac App Store.
- **Prompt length**: the full prompt is passed as an argv entry. macOS ARG_MAX is ~1 MB, so reports of tens of KB are fine; if you push into hundreds of KB, edit `AgentRunner.swift` to pipe via stdin.

## Files

```
Sources/              — Swift sources
Resources/Info.plist  — bundle plist
build.sh              — compiles and ad-hoc signs into build/AI Notifier.app
```
