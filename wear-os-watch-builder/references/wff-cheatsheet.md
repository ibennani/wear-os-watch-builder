# Watch Face Format (WFF) cheat sheet

Practical notes for writing `res/raw/watchface.xml`. Everything marked **(tested)**
was verified on a Samsung Galaxy Watch (SM-L705F, Wear OS 6, WFF version 4).

Official docs: https://developer.android.com/training/wearables/wff
Official schemas: https://github.com/google/watchface (`third_party/wff/specification/documents/<version>`)

## Versions

| WFF version | Minimum Wear OS | `minSdkVersion` |
|---|---|---|
| 1 | 4 | 33 |
| 2 | 5 | 34 |
| 3 | 5.1 | 35 |
| 4 | 6 | 36 |

- The templates use **version 4** - tested.
- Features per version: https://developer.android.com/training/wearables/wff/features
- Schemas for versions 1-5 are downloaded by the validator.

Set the same version in the manifest property `com.google.wear.watchface.format.version`.
Use the lowest version that has what you need if the face should run on older watches.
`scripts/validate_watchface.sh` validates against the version in the manifest.

## Project layout

```
AndroidManifest.xml          hasCode="false" + the two WFF <property> tags
res/raw/watchface.xml        THE watch face (all drawing)
res/xml/watch_face_info.xml  preview image, editable or not
res/xml/watch_face_shapes.xml  canvas size and which raw file to use
res/xml/watch_face.xml       <wallpaper/> (needed, leave as is)
res/font/*.ttf               fonts; file names lowercase a-z 0-9 _ only
res/drawable-nodpi/*.png     images, incl. preview.png
res/values/strings.xml       app_name (shown in the watch face list)
```

## Coordinates and sizes

- Canvas is `450 x 450` (set in `watch_face_shapes.xml` and on `<WatchFace>`); (0,0) is top-left. The watch scales it.
- `x`, `y`, `width`, `height` on `PartText` / `PartImage` / `PartDraw` must be **integers** (the schema rejects `12.5`). **(tested)**
- A round screen clips the corners: keep important things inside the circle.

## Text and time

```xml
<PartText x="0" y="175" width="450" height="100">
  <Text align="CENTER">
    <Font family="roboto_bold" size="84" color="#ffffffff">
      <Template>%s:%s<Parameter expression="[HOUR_0_23_Z]"/><Parameter expression="[MINUTE_Z]"/></Template>
    </Font>
  </Text>
</PartText>
```

- `family` = font file name in `res/font` without `.ttf`. **(tested)**
- Fixed 24 h: `[HOUR_0_23_Z]:[MINUTE_Z]:[SECOND_Z]` (Z = leading zero). **(tested)**
- Other useful sources: `[DAY]`, `[MONTH_S]`, `[DAY_OF_WEEK_S]`, `[WEEK_IN_YEAR]`, `[BATTERY_PERCENT]`, `[STEP_COUNT]`, `[HEART_RATE]`, `[UTC_TIMESTAMP]`, `[TIMEZONE_ID]`, `[SECOND_MILLISECOND]`. **(tested: WEEK_IN_YEAR, UTC_TIMESTAMP, TIMEZONE_ID, SECOND_MILLISECOND)**
- Colors are `#AARRGGBB` or `#RRGGBB`.
- `<Template>` works like printf: `%s` per `<Parameter>`, and `%%` gives a literal `%` (e.g. `84%`). **(tested)**
- Day and month names follow the watch language automatically: `[DAY_OF_WEEK_S] [DAY] [MONTH_S]` showed `sön 29 nov.` on a Swedish watch. **(tested)**

## Always-on (ambient) mode

Hide or dim things when the watch sleeps:

```xml
<Variant mode="AMBIENT" target="alpha" value="0"/>   <!-- hidden in ambient -->
```
Give an element `alpha="0"` plus a Variant with `value="255"` to show it **only** in ambient. **(tested)**

## Expressions (tested)

- Math: `+ - * / %`, ternary `cond ? a : b`, `sin/cos/asin` (radians), `deg()`, `rad()`, `rand()`.
- `extractColorFromColors("#RRGGBB #RRGGBB …", true, value)` - **every color must start with `#`**, otherwise you get black (logcat: `GradientUtil Unknown color`).
- `colorRgb()` and `<Transform target="tintColor" …>` work. `<Transform target="color">` works on `Fill` and `Font`.
- `<Reference name=… source="angle" defaultValue=…/>` on an invisible 1x1 `PartDraw` computes a value once; read it with `[REFERENCE.name]`.

## Taps (tested)

Put a `<Launch target="…"/>` inside a part (in `PartDraw`, **before** the shape) to open something when tapped.
Give the same part a `<ScreenReader>` that says what the tap does, and make the area at
least 48 x 48 dp (see `accessibility.md`, part 4):
- Built-ins: `ALARM`, `HEALTH_HEART_RATE`
- Any app as `package/activity`, e.g. Samsung timer `com.samsung.android.watch.timer/com.samsung.android.watch.timer.activity.TimerHomeActivity`
- `Launch` cannot pass values to the app (no URI, no extras): an app opened from the face
  cannot get, say, the face's step count. The app must read its data itself.

## Screen reader (TalkBack)

Give every part that carries information **one** `<ScreenReader>` with a text that TalkBack
reads aloud (tested on Wear OS 6). Without it, TalkBack has nothing useful to say.

```xml
<PartText x="0" y="175" width="450" height="100" name="Time">
  <ScreenReader stringId="sr_time">
    <Parameter expression="[HOUR_0_23_Z]"/>
    <Parameter expression="[MINUTE_Z]"/>
  </ScreenReader>
  ...
</PartText>
```
`res/values/strings.xml`: `<string name="sr_time" formatted="false">%s:%s</string>`.
Put it on **parts** (or an invisible `PartDraw` over several parts), not on full-screen
`Group`s - those were not exposed on the test watch. If the part can be tapped, say the
value and the action in one text. Full guide: **`accessibility.md`**.

## User settings

`<UserConfigurations>` with `BooleanConfiguration`, `ListConfiguration`, `ColorConfiguration`. Note: `BooleanOption` takes only **one** child - wrap several elements in a `<Group>`. Set `<Editable value="true"/>` in `watch_face_info.xml`.

## Things a watch face cannot do

- No GPS / location. A rough location can be guessed from `[TIMEZONE_ID]` with a lookup table.
- No network, no custom code. If you need that, build an **app** instead (or a complication provider app).

## Debugging

- Validate first: `scripts/validate_watchface.sh <project>`.
- Accessibility: `scripts/check_accessibility.sh <project>`.
- Show values on screen with a temporary `PartText`, then take a screenshot (`scripts/screenshot.sh`).
- `adb logcat | grep -i -E "watchface|wff|GradientUtil"` shows render errors.
