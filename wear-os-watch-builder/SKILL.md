---
name: wear-os-watch-builder
description: Design, build and install custom watch faces (Watch Face Format) and small apps on a Wear OS smartwatch such as a Samsung Galaxy Watch, over Wi-Fi with adb. No Android Studio or Gradle needed. Use when the user wants to make, change or install a watch face or watch app.
---

# Wear OS Watch Builder

Turn a plain description ("a big 24h clock with the date in yellow", "an app that shows
where I am") into a signed APK running on the user's watch. No Watch Face Studio or
Android Studio is needed: always build with the templates and scripts here, which already
have the exact format (manifest, resource names, WFF schema) that the watch requires.

Two kinds of output:

| | **Watch face** | **App** |
|---|---|---|
| What | What the watch shows as its clock | Something you open from the app list |
| Written in | XML (Watch Face Format, WFF) - no code | One Java file + texts |
| Template | `templates/watchface-digital` | `templates/app-location` |
| Build | `scripts/build_watchface.sh` | `scripts/build_app.sh` |
| Can | time, date, battery, steps, heart rate, colors, math, taps, settings, always-on mode | anything Android allows: GPS, internet, sensors, buttons |
| Cannot | GPS, internet, custom code | replace the watch face |

All paths below are relative to this skill's folder. Every script prints what it does and
stops with a clear `ERROR:` line on failure.

## Workflow

### 1. Setup (first time only, ~1 minute, ~500 MB)

```bash
scripts/setup_sdk.sh      # Android build tools + adb into ~/.wear-os-builder
```
Needs bash, curl, unzip, python3, Java 17+ (`javac`), and `xmllint` for watch faces.
Linux and macOS; on Windows use WSL. A private signing key is created automatically on
the first build (`~/.wear-os-builder/keystore`). Never copy that folder into a repo.

### 2. Agree on the design first

Before building, show the user a **preview image** of the proposal and get a yes:
render a mock-up PNG with Python/PIL (black circle 450x450, the texts in the planned
fonts and colors) and show it. Changing a picture is faster than rebuilding and
reinstalling. Ask about language, 12/24 h, colors and what must be readable at a glance.

**Check the design for accessibility at the same time** (read `references/accessibility.md`,
part 1): meaning shown only by color, low contrast, tiny or crowded tap areas, digit-by-digit
time, flashing or large motion. If you find something, **warn and ask**: say in plain words
who it affects, offer a fix that keeps the look, and let the user choose (fix / another way /
keep it and document it). Never decide silently and never refuse. Many users have never
thought about accessibility - explain briefly, without lecturing.

### 3. Create the project

```bash
scripts/new_project.sh watchface ~/watch/bigclock "Big Clock" com.example.bigclock
scripts/new_project.sh app       ~/watch/whereami "Where Am I" com.example.whereami
```
Package names: lowercase, dotted, unique per project.

### 4. Edit

- Watch face: edit `res/raw/watchface.xml`. Read `references/wff-cheatsheet.md` first
  (coordinates, time formats, ambient mode, expressions, taps, known pitfalls).
  **Always** add screen reader texts (`<ScreenReader>`) to the time, the date and every
  value, describe every tap area, and keep decoration silent - see
  `references/accessibility.md`, parts 2-4. This does not change the look, so do it
  without being asked.
  Fonts go in `res/font/` with lowercase names; refer to them as `family="file_name"`.
  Update `res/drawable-nodpi/preview.png` to match the design.
- App: edit `src/MainActivity.java` and `res/values*/strings.xml`. Read
  `references/app-cheatsheet.md` (build chain, round-screen layout, large text, permissions)
  and `references/accessibility.md`, part 7 (TalkBack, large text, rotary input).
- For every update after the first install, raise `android:versionCode` in `AndroidManifest.xml`.

### 5. Build

```bash
scripts/build_watchface.sh ~/watch/bigclock   # validates XML against Google's schema first
scripts/build_app.sh ~/watch/whereami
```
Output: `<project>/build/<package>.apk`. Fix any validation error before going on; the
message names the line and what was expected.

Then run the accessibility check and read the result:

```bash
scripts/check_accessibility.sh ~/watch/bigclock
```
Fix every **MUST FIX** item, or - if the fix would change what the user asked for - tell the
user and ask (warn and ask). Mention **SHOULD CHECK** items briefly. Write accepted
limitations into the project notes.

### 6. Connect to the watch

Ask the user to put the watch **on its charger**, check that **Stay awake while charging** is on
(Settings > Developer options, near the top), turn on **Wireless debugging**, and confirm.
A watch that falls asleep drops the connection. Do nothing on the watch before they confirm.
Then:

```bash
scripts/connect_watch.sh                                  # finds the watch with mDNS
scripts/connect_watch.sh 192.168.1.50:41234               # CONNECTION ip:port, by hand
scripts/connect_watch.sh pair 192.168.1.50:37099 123456   # once: PAIRING ip:port + code
```

The watch shows **two different ports with the same IP**, and users often mix them up.
Always say exactly which one you need and where it is:
- **Connection port**: main *Wireless debugging* screen, *IP address & port*. Used to connect, every session.
- **Pairing port + 6-digit code**: the *Pair new device* screen. Used once per computer, only with `pair`.

If connecting fails and the computer was never paired, ask the user to tap **Pair new
device** and send *"pairing: IP:port code"* from that screen; run `pair` immediately because
the code expires. If auto-discovery fails, ask for the **connection** IP:port from the main
screen. Full guide with a picture: `references/watch-connection.md`.

### 7. Install, show and check

```bash
scripts/install.sh ~/watch/bigclock
```
Installs, then activates the watch face (Samsung's picker often hides sideloaded faces, so
the script uses a debug broadcast) or opens the app, then saves
`<project>/build/screenshot.png`. **Look at the screenshot** and check that nothing is cut
off by the round screen, texts fit and colors are right. Apps that ask for a permission
show a system dialog first; let the user tap Allow (it may need scrolling).

For apps, `adb logcat -d -s WearApp` shows the template's log lines.

**Offer a TalkBack test** at the end of a new design or an accessibility change
(`references/accessibility.md`, part 8). Ask first: TalkBack changes how the whole watch is
operated. Either the user turns it on and tells you what they hear, or - after a yes - you
turn it on with adb, check, and **restore the user's original setting** afterwards.

### 8. Iterate, then finish

Repeat edit > build > install until the user is happy. At the end, remind the user to turn
off Wireless debugging.

## Rules

- Only change what the user asked for. Show a preview before larger visual changes.
- Accessibility by default: screen reader texts, silent decoration, described tap areas.
  When a request would make something hard to use for some people, **warn and ask** -
  never decide silently, never refuse. See `references/accessibility.md`.
- Never change the user's accessibility or display settings (TalkBack, font size,
  animations) without asking, and always restore them afterwards.
- Never uninstall packages, reboot the watch or touch other apps without asking first.
  Activating a newly installed watch face is fine when the user asked to install it.
- Never type passwords (Wi-Fi etc.) on the user's behalf.
- Keep `~/.wear-os-builder/keystore` private. Updates must be signed with the same key.
- If something fails, check `references/troubleshooting.md` before improvising.

## Tested on

Samsung Galaxy Watch (model SM-L705F), Wear OS 6 / Android 16 / API 36,
font scale 1.3. Other Wear OS watches should work; watch faces need Wear OS 6 for WFF
version 4 (use a lower WFF version for older watches).
