# Wear OS app cheat sheet (plain Java, no Gradle)

The app template (`templates/app-location`) is one Java file plus texts. It uses only
the Android framework (`android.jar`): no Gradle, no AndroidX, no Kotlin, no libraries.
That keeps the build to five tools and a few seconds. **(tested on Galaxy Watch, Wear OS 6)**

## Build chain (what `scripts/build_app.sh` does)

1. `aapt2 compile` - compiles `res/` (texts, icons)
2. `aapt2 link` - makes the APK skeleton and generates `R.java` (so code can use `R.string.title`)
3. `javac --release 11` - compiles `src/*.java` against `android.jar`
4. `d8` - converts Java bytecode to Android bytecode (`classes.dex`)
5. add `classes.dex` to the APK, `zipalign`, `apksigner`

Lambdas are fine (d8 desugars them), but the template uses plain anonymous classes for clarity.

## Manifest essentials

```xml
<uses-feature android:name="android.hardware.type.watch" />
<meta-data android:name="com.google.android.wearable.standalone" android:value="true" />
<uses-library android:name="com.google.android.wearable" android:required="false" />
```
- Theme: `@android:style/Theme.DeviceDefault.NoActionBar` (dark, built in).
- Add `<uses-permission>` for what you use (location, internet, body sensors, vibrate …).
- Raise `android:versionCode` for every update you install.

## Layout on a small round screen

- Build the layout in code (`LinearLayout`, `TextView`) - see `text()` and `dp()` helpers in the template.
- Long texts: the template's `set(textView, text)` shrinks the font until the text fits on one line (place names, status line).
- Wrap everything in a `ScrollView` (`setFillViewport(true)`, `requestFocus()` so the rotating bezel/crown scrolls).
- **Users may have large text.** The test watch had font scale 1.3: the bottom button was cut off until
  paddings were reduced and `TextView.setIncludeFontPadding(false)` was used. Check:
  `adb shell settings get system font_scale`, `adb shell wm size`, `adb shell wm density`.
- Always confirm with a screenshot that the top and the bottom element are both visible.

## Accessibility (TalkBack, large text)

Short version - the full list is in `accessibility.md`, part 7:
- `setContentDescription()` on every tappable view; say the action ("Refresh the position").
- `setScreenReaderFocusable(true)` on a container to read related texts as one.
- `setAccessibilityHeading(true)` on section titles; decorative views:
  `setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO)`.
- `setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE)` on a status line that changes.
- Text in **sp**; nothing cut off at `font_scale 2.0`; touch targets at least 48 dp.
- Check with `scripts/check_accessibility.sh <project>` and a TalkBack test on the watch.

## Runtime permissions

Ask in code (`requestPermissions`) and handle `onRequestPermissionsResult`. The system dialog
shows on the watch; the Allow button is often below the edge, so the user has to scroll.
Do not auto-grant with `adb shell pm grant` if you want to test the real first-run experience.

## Location (tested)

- Providers on the test watch: `passive`, `network`, `fused`, `gps`.
- Indoors the fix usually comes from `network` (about ±20 m); `gps` may give nothing indoors.
- `Geocoder` (built in) returned Swedish place names. Nominatim (OpenStreetMap) is the fallback;
  it needs internet and a `User-Agent`, and asks for at most one request per second.

## Texts and languages

Default texts live in `res/values/strings.xml`; translations in `res/values-<lang>/strings.xml`
(the template has Swedish in `values-sv`). The watch picks the right one automatically.

## Logs

`android.util.Log.i("WearApp", "…")` in code, read with `adb logcat -d -s WearApp`.
