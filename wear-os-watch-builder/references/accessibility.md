# Accessibility for watch faces and watch apps

A watch is used by people who are blind or have low vision, who cannot tell some colors
apart, who use very large text, who have tremor or reduced fine motor control, or who
get dizzy or have seizures from flashing light. This guide explains, step by step, how to
make what you build usable for them **without changing how it looks** for everybody else.

Most users of this skill are **not accessibility experts**. That is fine. Claude follows
this guide, explains things in plain words and **asks the user** before choosing anything
that affects accessibility (see part 1).

Status markers used below:
- **(tested)** - verified on the test watch (Samsung Galaxy Watch SM-L705F, Wear OS 6).
- **(documented)** - from Google's official documentation, not yet verified on a watch.
- **(to verify)** - our best understanding; test it with TalkBack before relying on it.

Contents

1. [How Claude handles accessibility](#1-how-claude-handles-accessibility)
2. [Screen reader texts on a watch face](#2-screen-reader-texts-on-a-watch-face)
3. [Silent decoration and reading order](#3-silent-decoration-and-reading-order)
4. [Tap areas](#4-tap-areas)
5. [Color and contrast](#5-color-and-contrast)
6. [Motion, flashing and animation](#6-motion-flashing-and-animation)
7. [Apps: TalkBack, large text, rotary input](#7-apps-talkback-large-text-rotary-input)
8. [Testing with TalkBack on the watch](#8-testing-with-talkback-on-the-watch)
9. [The automatic check](#9-the-automatic-check)
10. [Checklist and requirement mapping](#10-checklist-and-requirement-mapping)
11. [What a watch face cannot do](#11-what-a-watch-face-cannot-do)

---

## 1. How Claude handles accessibility

**Accessibility is part of every build, not an extra.** Claude:

1. **At the design step** (preview picture): checks the design against parts 4-6 below
   (tap area size, color-only meaning, contrast, flashing) and tells the user about any
   problem in plain words *before* building.
2. **While building**: adds screen reader texts (part 2), keeps decoration silent (part 3)
   and gives tap areas a description (part 4) - by default, without being asked, because
   none of this changes the look.
3. **After building**: runs `scripts/check_accessibility.sh <project>` and reads the result.
4. **After installing**: offers a TalkBack test (part 8).

### Warn and ask - never decide silently

When a request would make the result **harder or impossible to use** for someone, Claude
does **not** just build it, and does **not** refuse either. It:

1. **Says what the problem is and who it affects**, in one or two plain sentences.
   Example: *"The red and green dots would be the only way to see if the battery is low.
   About 1 in 12 men cannot tell red from green, and a screen reader cannot see colors."*
2. **Offers a fix that keeps the look**, if there is one (usually: say it in the screen
   reader text, or add a number or symbol).
3. **Asks the user how to proceed**, with clear choices, for example:
   - *Fix it* (recommended) - the fix, in one line.
   - *Another way* - an alternative design.
   - *Keep it as it is* - and write the known limitation into the project notes / README.
4. Respects the answer. The watch belongs to the user. If they keep it, record it as a
   **known limitation** so the next person knows.

Typical things that trigger "warn and ask":

| Request | Problem | Usual fix that keeps the look |
|---|---|---|
| Meaning shown only by color (green = goal reached) | Color blindness, screen readers | Say it in the screen reader text ("goal reached") |
| Very small or thin text, low contrast colors | Low vision, sunlight | Check contrast (part 5); bolder weight or brighter tone |
| Time drawn digit by digit (fixed-width digits) | TalkBack reads "1, 4, colon, 3, 2" | One Group with one screen reader text for the time |
| Many small tap areas close together | Tremor, large fingers | Fewer, larger invisible tap areas (part 4) |
| Blinking, sparkling, fast animation | Seizures, migraine, distraction | Small area, < 3 flashes/s, a setting to turn it off |
| An app with a fixed layout | Large text gets cut off | Scrolling + text that may wrap or shrink (part 7) |
| A tap that opens something without telling | Screen reader users don't know what it does | Describe the action ("Steps, opens the step view") |

If the user says they know accessibility well, keep explanations short.

---

## 2. Screen reader texts on a watch face

**TalkBack** is the screen reader on Wear OS: it reads aloud what is on the screen. On a
watch face, TalkBack cannot read your drawing - it can only read texts you attach with
`<ScreenReader>`. **(documented)**

```xml
<ScreenReader stringId="sr_steps">
  <Parameter expression="[STEP_COUNT]"/>
  <Parameter expression="[STEP_GOAL]"/>
</ScreenReader>
```

- Group- and part-based elements (`PartText`, `PartImage`, `PartDraw`, `Group`,
  `ComplicationSlot`) can have **one** `<ScreenReader>` (Wear OS 4+). **(documented)**
- **Put it on parts, not on big groups.** On the test watch, texts on parts with tight
  bounds were exposed to TalkBack; texts on full-screen (450 x 450) `Group` elements were
  **not**. **(tested)** If several drawn parts belong together (date + week, digits of the
  time), put one invisible `PartDraw` (transparent rectangle) over them and give *it* the
  `<ScreenReader>`.
- `stringId` is required. Use the **name of a string resource** in `res/values/strings.xml`
  so the text can be translated. Plain `%s` placeholders are filled in order; add
  `formatted="false"` so aapt2 accepts several of them: **(tested)**

  ```xml
  <!-- res/values/strings.xml -->
  <string name="sr_steps" formatted="false">%s steps of %s%s</string>
  <!-- res/values-sv/strings.xml -->
  <string name="sr_steps" formatted="false">%s steg av %s%s</string>
  ```
- The `stringId` itself cannot be an expression. To say something completely different in
  some cases (e.g. "weather unavailable"), use a `<Condition>` with two parts, each with
  its own `<ScreenReader>`; for small additions use a parameter like
  `([STEP_COUNT] >= [STEP_GOAL] ? ", goal reached" : "")`. **(tested)**
- `<Parameter expression="…"/>` fills in live values, in order. The same expressions as
  everywhere else work (data sources, math, `? :`).
- Put the `<ScreenReader>` **inside** the element it describes, next to `<Launch>`,
  `<Transform>` and `<Variant>`.

### Write good texts

| Do | Don't |
|---|---|
| "14:32" or "14 32" - the time as one unit | "1", "4", ":", "3", "2" |
| "Saturday 29 November, week 48" - full words | "sat 29 nov." - abbreviations are read letter by letter or oddly |
| "6 482 steps of 10 000, goal reached" | "6482" alone - what is it? |
| "Battery 64 percent" / "Battery 15 percent, low" | "64%" or a color change only |
| "Heart rate 71 beats per minute" | "71" |
| "Minus 2 degrees, partly cloudy" / "Weather not available" | "-2°" or a picture of a cloud |
| Short, the most important word first | Long sentences, decoration ("a lovely sparkle") |

- **Group related values into one text.** The date and the week number are one thing to
  hear. The time is one thing. Each separate focus costs the user one swipe.
- **Value and action in one focus.** If a value can be tapped, put the screen reader text
  on the tap area and say both: *"6 482 steps of 10 000, opens steps view"*. Otherwise the
  user hears the value and the tap area as two separate stops. **(tested)**
- **Fixed-width digits / digit-by-digit drawing**: give the digits no `<ScreenReader>` and
  put one text for the whole time on an invisible part (or the tap area) covering them.
- **Information shown with color** must be said in words (part 5).
- **Weather codes**: map every `[WEATHER.CONDITION]` value to words, including "unknown"
  and the case `[WEATHER.IS_AVAILABLE] == 0` ("weather not available").
- **Language**: write the texts in the user's language and add translations in
  `res/values-<lang>/strings.xml`. TalkBack pronounces with the watch's language.
- **Numbers**: TalkBack reads "6 482" correctly in most languages; avoid unusual formats.
- **Labels that are drawn separately** ("steps today", "battery") belong *inside* the
  value's text, not as their own focus.

---

## 3. Silent decoration and reading order

**Decoration must be silent.** Backgrounds, shadows, bezels, tick marks, glow, sparkles,
progress rings that repeat a number, and helper elements (for example invisible
`Reference` parts) should give TalkBack nothing to read. WFF has no "hidden from screen
reader" attribute; an element **without** `<ScreenReader>` is not announced. **(to verify)**

Parts without `<ScreenReader>` were not exposed on the test watch. **(tested)**

Convention in this skill: give silent-on-purpose parts a `name` starting with `decor`
(e.g. `name="decor_bezel"`). This also works for a whole `Group` (e.g. `decor_seconds`
when the seconds are drawn but the time is read without them). The automatic check
(part 9) then knows it was intended.

A complete example: [Tydlig](https://github.com/ibennani/tydlig-accessible-wear-os-watch-face)
(`watchface/res/raw/watchface.xml`) has screen reader texts for every value, described tap
areas, silent decoration and English and Swedish strings.

**Reading order** should follow how a sighted person reads: top to bottom, left to right,
most important first. For a typical face: date -> time -> main value (steps) -> small
values (battery, heart rate) -> weather. Keep the XML in reading order. On the test watch
the accessibility tree did **not** simply follow the XML order (Samsung's system seems to
sort the items itself), so check the spoken order with TalkBack. **(to verify)**

---

## 4. Tap areas

- Minimum size **48 x 48 dp** (Android/Wear OS guideline; WCAG 2.5.8 asks at least 24 x 24 CSS px). **(documented)**
- A tap area may be **larger than what it looks like**: put the `<Launch>` in an invisible
  `PartDraw` (transparent rectangle) that covers the text plus some margin.
- Tap areas must **not overlap**. If the design is so dense that 48 dp is impossible,
  **warn and ask** (part 1): fewer tap areas, a larger shared area, or accept and document.
- Every tap area needs a **screen reader text that says what happens**: "Steps, opens
  the step view", "Time, opens alarms". **(documented: Launch and ScreenReader on the same element)**

Converting the 450 x 450 canvas to dp: `dp = units x (screen_px / 450) / (dpi / 160)`.
Get the real values from the watch: `adb shell wm size` and `adb shell wm density`.
Example: 480 px and 320 dpi -> 1 unit = 0.53 dp, so 48 dp = 90 units.

---

## 5. Color and contrast

### Don't use color as the only signal (WCAG 1.4.1)

If a color **means** something (battery low = red, goal reached = white, heart-rate zone),
the same meaning must be available another way. Usually the number is already shown, so
it is enough to say the meaning in the screen reader text ("battery 15 percent, low").
For sighted color-blind users, a number or a symbol (✓, !) is the fix; **ask** before
adding visible symbols.

### Contrast (WCAG 1.4.3 and 1.4.11)

| What | Minimum ratio | Better (AAA) |
|---|---|---|
| Normal text | 4.5 : 1 | 7 : 1 |
| Large text (≥ 24 px, or ≥ 18.7 px bold, on a 450 canvas roughly ≥ 32 units) | 3 : 1 | 4.5 : 1 |
| Graphics that carry meaning (a progress ring, an icon) | 3 : 1 | - |
| Pure decoration | none | - |

Watches are often read **outdoors in sunlight**; aim for the AAA column.

**When colors change** (time-of-day backgrounds, color zones): check the **worst case** -
every text color against every background color it can appear on, at the text's position
(gradients and shadows change the background color from top to bottom). A short Python
loop over the color lists with the WCAG formula is enough; the automatic check only does
plain static colors.

### Other color settings

Users may turn on **color inversion**, **grayscale** or **color correction** in the watch's
accessibility settings. After that, colors no longer carry meaning at all - another reason
to say meanings in words and numbers.

---

## 6. Motion, flashing and animation

- **Flashing** (WCAG 2.3.1): nothing may flash more than **3 times per second** unless the
  flashing area is small (well under a quarter of the central field of view; on a watch,
  roughly a small icon). Random sparkles (`rand()`) and blinking are flashing.
- **Always offer a setting** to turn animations off (`BooleanConfiguration`), and name it
  clearly ("Sparkle (animated)"). A watch face **cannot read** the system setting "Remove
  animations", so the user must be able to switch it off themselves.
- **Avoid** large moving backgrounds, parallax (`Gyro`) and spinning elements as default;
  if the user asks for them, mention motion sickness and offer the off switch.
- **Apps**: respect "Remove animations" (`Settings.Global.ANIMATOR_DURATION_SCALE == 0`).

---

## 7. Apps: TalkBack, large text, rotary input

Apps (Java or Kotlin) have the full Android accessibility system. Apply these:

### Screen reader
- Every tappable thing has a text: `setContentDescription(...)` (View) or
  `Modifier.semantics { contentDescription = ... }` (Compose). Say the **action**:
  "Increase the goal by 500", not "+".
- **Group** related texts into one focus: `setScreenReaderFocusable(true)` on the
  container (View, API 28+) or `Modifier.semantics(mergeDescendants = true)` (Compose).
- Mark **section titles** as headings: `setAccessibilityHeading(true)` / `Modifier.semantics { heading() }`.
- **Hide decoration**: `setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO)` /
  `contentDescription = null` on decorative images, `Modifier.clearAndSetSemantics {}`.
- **Progress** (a ring toward a goal): expose it as progress -
  `AccessibilityNodeInfo.RangeInfo` / `Modifier.progressSemantics(value, 0f..goal)` - plus a
  text like "6 482 of 10 000 steps, 65 percent".
- **Changing values**: a polite live region (`setAccessibilityLiveRegion(POLITE)` /
  `liveRegion = LiveRegionMode.Polite`) so a change is announced - but not for something
  that changes every second (that would talk non-stop).
- **State in words**, not only color: "goal reached", "searching", "no permission".

### Large text and bold text
- Text sizes in **sp**, never px or dp for text. Wear OS users often use large text
  (the test watch used font scale 1.3). **(tested)**
- Nothing may be cut off at the largest size. Use a scrolling container
  (`ScrollView`, `ScalingLazyColumn`), let rows grow in height, let long text wrap, or
  shrink to fit with a floor (the template's `set()` shrinks to at most 60 %).
- Check: `adb shell settings put system font_scale 2.0`, screenshot, then put it back
  (`... font_scale 1.0` or the user's original value; read it first with `settings get`).
  **Ask before changing the user's settings**, and restore them afterwards.

### Touch and input
- Touch targets **48 x 48 dp** at least (padding counts).
- The **rotating bezel / crown** should scroll: give the scrolling container focus
  (`requestFocus()`; Compose: `rotaryScrollable` / `ScalingLazyColumn` handles it).
- Never require a long-press, a swipe or a two-finger gesture as the **only** way to do something.
- No time limits; if something times out, let the user extend it.

### Permissions and dialogs
- The system permission dialog is accessible, but its button is often below the edge:
  tell the user to scroll. Explain **why** you ask, in the app, before asking.

---

## 8. Testing with TalkBack on the watch

The automatic check cannot hear anything. **Only a real test shows what a user hears.**

**Always ask the user first**: turning on TalkBack changes how the whole watch is
operated. With TalkBack on: **swipe right/left** = next/previous item, **double-tap** =
activate, **two-finger swipe** = scroll. **(documented; to verify per watch)**

Two ways:

1. **The user turns it on** in the watch's *Settings > Accessibility* (the menu is called
   *TalkBack* or *Screen reader* depending on the watch) and tells Claude what they hear.
   Easiest and safest.
2. **Claude turns it on with adb** (only after a yes), reads what TalkBack says, and turns
   it **off again** afterwards. First save the current setting:

   ```bash
   adb shell settings get secure enabled_accessibility_services   # save this value!
   adb shell settings get secure accessibility_enabled
   ```
   On the Galaxy Watch (Wear OS 6) the service is
   `com.google.android.marvin.talkback/.TalkBackService` **(tested)**; on other watches find
   it with `adb shell dumpsys accessibility | grep -i -E "talkback|screenreader"`.
   Restore the saved values when done and check with `settings get`. If the saved value
   was empty, `settings delete secure enabled_accessibility_services` is the way back
   (`settings put … ""` is refused). Never leave TalkBack on by accident.
   Expect TalkBack's own welcome screen, and possibly a dialog asking to allow
   notifications for "Android Accessibility" - leave those to the user.

   **What adb can and cannot do here (tested on Galaxy Watch, Wear OS 6):** an injected
   `adb shell input swipe` is not taken as a TalkBack gesture - it opened the
   notification panel instead of moving focus - and D-pad key events did not move the
   focus either. Logcat shows that text-to-speech runs, but not the spoken text. So adb
   can switch TalkBack on and off, but **the spoken order and wording must be checked by
   a person listening** (option 1). Say so to the user rather than claiming it was
   tested.

**See what TalkBack can read, without hearing it**: with the watch face visible,
`adb shell uiautomator dump /sdcard/ui.xml && adb pull /sdcard/ui.xml` lists the exposed
items with their text and bounds (delete the file afterwards). This works even with
TalkBack off and is the quickest check that every text is there with its values filled
in. **(tested)** It does not tell you the spoken order; the list may be sorted by the
watch's own system.

**Testing another language**: `cmd locale set-app-locales <package> --locales en-US` did
**not** change the language of a watch face - the face is drawn by the system's watch face
runtime, which uses the system language. **(tested)** To test another language, the user
changes the watch's language (and changes it back), or you check the strings files by hand.

What to check, on the watch face:

1. Swipe through everything. Is every piece of information read, once, in a sensible order?
2. Is the time read as a time (not digit by digit)?
3. Are decorations silent (no "unlabelled", no empty stops)?
4. Does each tap area say what it does, and does double-tap open the right thing?
5. Is meaning shown by color also said in words?
6. With *Remove animations* or the face's own animation switch off: is it calm?

On an app, also: headings, the progress value, live updates, every button's text, and
the layout at the largest font size.

Write down what you tested and the result (watch model, Wear OS version, date) in the
project notes. Report problems you cannot fix as known limitations.

---

## 9. The automatic check

```bash
scripts/check_accessibility.sh ~/watch/bigclock
scripts/check_accessibility.sh ~/watch/bigclock --screen-px 480 --dpi 320   # real values from the watch
scripts/check_accessibility.sh ~/watch/whereami                              # apps too
```

It reads the project files and prints three groups:

- **MUST FIX** - a screen reader user will clearly be stopped (no screen reader text at
  all, a tap area that does not say what it does, a time read digit by digit, contrast
  below the minimum on a plain background, a missing string resource).
- **SHOULD CHECK** - probably a problem (text without a screen reader text, tap area
  smaller than 48 dp, flashing, app text in px).
- **GOOD TO KNOW** - things a human must judge (color that changes with a condition,
  contrast on images or gradients).

`--strict` returns exit code 1 if anything is in MUST FIX (useful in CI). Claude runs it
after every build and **tells the user about every MUST FIX**, using "warn and ask" (part 1).

---

## 10. Checklist and requirement mapping

Watch faces and apps are software, so **EN 301 549 chapter 11** applies. Its clauses follow
WCAG's numbering: WCAG criterion *a.b.c* is EN 301 549 clause **11.a.b.c** (some clauses are
split into *.1 open functionality* - with a screen reader - and *.2 closed functionality*).
EN 301 549 v3.2.1 is based on **WCAG 2.1**; WCAG 2.2 adds e.g. 2.5.8 Target size. Clause
**11.7 User preferences** asks software to follow the platform's settings (text size, colors).

| Check | WCAG (level A/AA) | Watch face | App |
|---|---|---|---|
| Every piece of information has a text for screen readers | 1.1.1, 4.1.2 | `<ScreenReader>` | contentDescription / semantics |
| Structure and order make sense when read aloud | 1.3.1, 1.3.2 | group values, XML in reading order | focus order, headings |
| Color is not the only way to show meaning | 1.4.1 | say it in words | text / state |
| Text contrast 4.5:1 (large text 3:1) | 1.4.3 | worst case over all backgrounds | theme colors |
| Text can be enlarged to 200 % without loss | 1.4.4 | not possible (part 11) - choose large sizes | sp, scrolling, wrap or shrink |
| No scrolling in two directions | 1.4.10 | - | vertical scrolling only |
| Meaningful graphics 3:1 | 1.4.11 | rings, icons | rings, icons |
| Everything works with the screen reader | 2.1.1 (via 11.x open functionality) | tap areas announce their action | every control reachable |
| No time limits | 2.2.1 | - | - |
| Moving / blinking content can be stopped | 2.2.2 | animation switch | respect Remove animations |
| No more than 3 flashes per second | 2.3.1 | small sparkles only | - |
| No gesture-only actions | 2.5.1 | - | single taps |
| Target size (WCAG 2.2 only) | 2.5.8 | tap areas ≥ 48 dp | buttons ≥ 48 dp |
| Language of the content | 3.1.1 | strings.xml per language | strings.xml per language |
| Name, role, value of controls | 4.1.2 | ScreenReader on tap areas | buttons, progress semantics |
| Status changes are announced | 4.1.3 | - | polite live region |
| Follow the user's settings (text size, contrast, animations) | EN 301 549 11.7 | partly impossible (part 11) | yes |

Quick checklist before saying "done":

- [ ] `scripts/check_accessibility.sh` has no MUST FIX (or each was accepted by the user and documented)
- [ ] Every value has a screen reader text in plain words, translated
- [ ] Time read as one unit; date with full words
- [ ] Decoration silent; reading order checked
- [ ] Tap areas ≥ 48 dp, not overlapping, each describes its action
- [ ] Color meanings also in words
- [ ] Worst-case contrast checked (≥ 4.5:1 text, ≥ 3:1 graphics)
- [ ] Animation can be turned off; no large fast flashing
- [ ] App: sp text, nothing cut off at font scale 2.0, rotary scrolling, headings, progress semantics
- [ ] TalkBack test done on the watch (or offered, and the user declined)
- [ ] Known limitations written down

---

## 11. What a watch face cannot do

Be honest with the user about these limits:

- A watch face **cannot follow the system text size**: its text sizes are fixed in the
  design. Choose large sizes from the start, and offer a "large text" variant via
  `ListConfiguration` if the user wants.
- It **cannot read** system settings like *Remove animations*, *High contrast text* or
  *Bold text*. Offer its own switches instead.
- There is **no explicit "hide from screen reader"** attribute; leave out `<ScreenReader>`.
  On the test watch, parts without one were not exposed. **(tested)**
- The **spoken order** cannot be set explicitly; the watch may sort the items itself.
- Complications (small data slots filled by other apps) are read with the text the
  providing app gives; you cannot change it, only place the slot sensibly.
- Samsung's own watch face picker and editor are outside your control.

Official sources:
- WFF `ScreenReader`: https://developer.android.com/reference/wear-os/wff/common/screen-reader
- Wear OS accessibility: https://developer.android.com/training/wearables/accessibility
- Android accessibility: https://developer.android.com/guide/topics/ui/accessibility
- WCAG 2.2: https://www.w3.org/TR/WCAG22/
- EN 301 549: https://www.etsi.org/standards (search "EN 301 549")
