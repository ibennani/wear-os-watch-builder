# Wear OS Watch Builder

[![Check](https://github.com/ibennani/wear-os-watch-builder/actions/workflows/check.yml/badge.svg)](https://github.com/ibennani/wear-os-watch-builder/actions/workflows/check.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](LICENSE)
[![Claude Code plugin](https://img.shields.io/badge/Claude%20Code-plugin-d97757.svg)](#install-the-skill)
[![Wear OS 6](https://img.shields.io/badge/Wear%20OS-6-4285F4.svg)](#what-you-need)
[![Watch Face Format v4](https://img.shields.io/badge/Watch%20Face%20Format-v4-34A853.svg)](https://developer.android.com/training/wearables/wff)
[![Mentioned in Awesome Wear OS](https://awesome.re/mentioned-badge.svg)](https://github.com/WearOSCommunity/awesome-wear-os)

**Describe a watch face or a small app in plain words. Claude designs it, builds it and installs it on your Wear OS watch over Wi-Fi.**

No Watch Face Studio. No Android Studio. No Gradle. No cable. Tested on a Samsung Galaxy Watch with Wear OS 6.

Listed in [Awesome Wear OS](https://github.com/WearOSCommunity/awesome-wear-os), the community list of Wear OS tools and resources, under Tools > Watch Faces.

![A watch face and an app made with this skill](docs/images/hero.png)

*The two templates that come with the skill: a 24-hour digital watch face and a "where am I" app. (Previews of the templates.) Want to see what they can grow into? See the [showcase](#showcase-a-more-advanced-watch-face).*

<p align="center">
  <a href="docs/media/watch-demo.mp4"><img src="docs/images/watch-demo.gif" width="240" alt="Short film of a watch face made with this skill, on a Galaxy Watch on the wrist: the seconds ring fills up and starts again"></a>
</p>

*A watch face made with this skill, filmed on my wrist. More in the [showcase](#showcase-a-more-advanced-watch-face).*

---

## Contents

- [What is this?](#what-is-this)
- [Why this skill?](#why-this-skill)
- [What can it make?](#what-can-it-make)
- [Showcase: a more advanced watch face](#showcase-a-more-advanced-watch-face)
- [How it works](#how-it-works)
- [What you need](#what-you-need)
- [Install the skill](#install-the-skill)
- [Prepare your watch (once)](#prepare-your-watch-once)
- [Your first watch face, step by step](#your-first-watch-face-step-by-step)
- [Example requests](#example-requests)
- [Using the scripts without Claude](#using-the-scripts-without-claude)
- [What is in the repository](#what-is-in-the-repository)
- [Accessibility](#accessibility)
- [Safety and privacy](#safety-and-privacy)
- [Limitations](#limitations)
- [FAQ](#faq)
- [See also](#see-also)
- [Credits and licenses](#credits-and-licenses)
- [Contributing](#contributing)

---

## What is this?

This is a **skill** for [Claude](https://claude.ai). A skill is a folder with instructions and
helper scripts that teaches Claude how to do one job well. This one teaches Claude to make
things for your smartwatch:

1. You say what you want, for example *"a watch face with a big 24-hour clock, the date in yellow and the battery level"*.
2. Claude draws a **preview picture** first, so you can say yes or ask for changes.
3. Claude builds the real thing and **installs it on your watch over Wi-Fi**.
4. Claude takes a **screenshot of the watch** to check that it looks right, and fixes what is off.

Everything Claude does is done with small, readable shell scripts that you can also run yourself.

**You do not need Samsung's Watch Face Studio** (or Android Studio). The skill writes the
watch face directly in Google's Watch Face Format and builds it with Google's own
command-line tools. It works fine without any graphical design program.

## Why this skill?

You can ask any AI to "make a watch face", but watch faces and watch apps must be in an
exact format, and small mistakes give confusing errors or a black screen. Before this skill
existed, building faces with Claude meant running into problems like these, one at a time:

| Problem we hit | What happened | What the skill does now |
|---|---|---|
| Watch Face Studio project files | A hand-made `.wfs` was rejected with *"Invalid project file"*: the file needs a hidden end marker, and one layer pointed to a text style that did not exist | Skips Watch Face Studio entirely and writes the watch face format directly |
| Wrong XML | Element names, order and attribute types must match Google's schema exactly; decimal coordinates or a time format like `HH` are rejected | Validates every watch face against Google's **official schema** before building |
| Google's schema will not load | The official schema files use features the common validator (`xmllint`) refuses | Downloads and **patches** them automatically |
| Black watch face | A color list without `#` silently renders black | Known pitfalls are listed in the cheat sheet Claude reads first |
| Missing manifest details | A watch face needs `hasCode="false"`, two special properties and matching version numbers; an app needs other settings | Starts every project from a **tested template** with the right structure |
| Resource names | Font files like `Roboto-Bold.ttf` break the build | Templates use valid names (`roboto_bold.ttf`) |
| Face does not show up | Samsung's picker hides sideloaded faces | Activates the face directly after install |
| Cut-off app screens | Watches often use large text; buttons ended up off-screen | App template scrolls and shrinks long text to fit |
| Signing and updates | Android refuses unsigned apps and updates with another key | Creates one private key and signs everything with it |
| Losing the watch | Wireless debugging switched off when the watch slept | Tells you to keep the watch charging and awake (see below) |
| Silent for blind users | A watch face without screen reader texts says nothing in TalkBack; digit-by-digit drawing is read as single digits | Adds screen reader texts by default, checks every build and warns you before anything hard to use is built |

In short: **with this skill you get the right format the first time**, and Claude checks
the result on the real watch instead of guessing.

## What can it make?

| | Watch face | App |
|---|---|---|
| **What it is** | The clock you see on the watch | Something you open from the app list |
| **Made with** | Watch Face Format (WFF): XML, no code | One Java file plus texts |
| **Good for** | Time and date in any style, battery, steps, heart rate, colors that change, always-on mode, tap areas that open apps, user settings | Things a watch face cannot do: GPS position, internet, sensors, buttons, your own logic |
| **Example in this repo** | `watchface-digital`: date, HH:MM:SS, battery | `app-location`: place name, coordinates, accuracy, refresh button (English + Swedish) |

## Showcase: a more advanced watch face

The templates are simple on purpose. Here is what the skill can grow them into: a watch face
built step by step with Claude, from plain-language requests, and running every day on a
Galaxy Watch.

**On a real watch:**

<p align="center">
  <a href="docs/media/watch-demo.mp4"><img src="docs/images/watch-demo.gif" width="300" alt="Short film of the watch face on a Galaxy Watch on the wrist: the seconds ring fills up with a sparkle at its tip, fades out at second 0 and starts again"></a>
</p>

*Filmed on my wrist (this copy uses Swedish labels). [Watch the full video](docs/media/watch-demo.mp4) (11 s).*

**Screenshots from the watch, with English labels:**

![Three screenshots of the watch face: at night, at golden hour and at midday, where the step goal is reached and the step count turns white](docs/images/tydlig-screenshots.png)

**The background follows the sun.** The face works out the sun's height from the date, the
time and your time zone, and colors the sky to match: night, blue hour, sunrise, golden hour,
day and dusk. The date, seconds, step count and seconds ring take a pastel shade of the same sky.

![The watch face in eight phases of the day: night, nautical twilight, blue hour, dusk, sun on the horizon, golden hour, morning / afternoon and the highest sun of the day](docs/images/tydlig-day.png)

What else it does:

- **Seconds ring with a sparkle:** a glowing ring runs once round the edge every minute, with a twinkling star at its tip. At second 0 the full ring fades out while the new one starts.
- **Raised 3D bezel** with minute marks, and fixed-width digits so the time never jumps sideways.
- **Steps today** turn white when you reach the step goal you set in Samsung Health.
- **Battery** with a thin ring and a color from blue (full) to red (low). **Heart rate** is colored by zone.
- **Weather:** a colored icon (sun, moon, partly cloudy, clouds, rain, sleet, snow, thunder, fog) and the temperature.
- **Tap areas:** time opens alarms, seconds open the timer, steps open a step app, heart rate starts a measurement, weather opens the weather app.
- **Settings** in the watch's face editor to hide the seconds, the ring or the sparkle.

Everything is plain Watch Face Format (XML), so it is battery friendly and needs no app running
in the background.

*The three face pictures in the screenshot section and the eight pictures of one day are
screenshots from the watch, with English labels and fixed sample values; the system battery icon
and the notification dot are removed. The eight pictures all show 12:00, so the colors can be
compared: the background of each phase is the color the watch face calculates for that phase.
The copy on my wrist in the film uses Swedish labels.*

**Source code and download:** this watch face is called **Tydlig** and is published, with its
Steps app, in its own repository:
**[ibennani/tydlig-accessible-wear-os-watch-face](https://github.com/ibennani/tydlig-accessible-wear-os-watch-face)**
(English and Swedish, screen reader texts for TalkBack, MIT license). Use it as a worked
example of what the skill can build, or install it on your own watch.

## How it works

```
 You            Claude                                    Your watch
  |  "I want…"    |                                            |
  |-------------->|  1. draws a preview image                  |
  |<--------------|                                            |
  |  "Yes!"       |                                            |
  |-------------->|  2. writes the XML / Java from a template  |
  |               |  3. validates and builds a signed APK      |
  |               |  4. connects with adb over Wi-Fi --------->|
  |               |  5. installs and activates it ------------>|
  |               |  6. takes a screenshot <-------------------|
  |<--------------|     checks it and reports back             |
```

Under the hood it uses only Google's official command-line tools (`aapt2`, `d8`, `zipalign`,
`apksigner`, `adb`). The setup script downloads them for you.

## What you need

- A **Wear OS watch**. Watch faces from the template need **Wear OS 6** (for example recent Samsung Galaxy Watches). Apps work on Wear OS 3 and newer.
- A **computer on the same Wi-Fi** as the watch: Linux, macOS, or Windows with [WSL](https://learn.microsoft.com/windows/wsl/install). A home server works too.
- On that computer: `bash`, `curl`, `unzip`, `python3`, `git`, **Java 17 or newer** (`javac`) and `xmllint`.
  - Ubuntu/Debian: `sudo apt install openjdk-17-jdk-headless python3 unzip curl git libxml2-utils`
  - macOS (Homebrew): `brew install openjdk@17` (the rest is built in)
- **[Claude Code](https://docs.claude.com/en/docs/claude-code/overview)** running on that computer (recommended), so Claude can reach the watch on your network.
- About **500 MB** of disk space for the Android tools.

## Install the skill

### Claude Code plugin (recommended, one step)

In Claude Code, run:

```
/plugin install wear-os-watch-builder --marketplace ibennani/wear-os-watch-builder
```

On Claude Code versions older than 2.1.275, add the marketplace first:

```
/plugin marketplace add ibennani/wear-os-watch-builder
/plugin install wear-os-watch-builder@wear-os-watch-builder
```

You get updates with `/plugin marketplace update`.

### Claude Code (manual copy)

```bash
git clone https://github.com/ibennani/wear-os-watch-builder.git
mkdir -p ~/.claude/skills
cp -r wear-os-watch-builder/wear-os-watch-builder ~/.claude/skills/
```

Start Claude Code and ask *"What can the wear-os-watch-builder skill do?"* to check that it is found.
The first time you build something, Claude runs `scripts/setup_sdk.sh`, which downloads the
Android tools to `~/.wear-os-builder` (takes about a minute).

### claude.ai

Zip the inner `wear-os-watch-builder` folder and upload it as a skill in claude.ai.
Claude can then design and **build** watch faces and apps, and give you the APK file.
Note: Claude in the browser runs in the cloud and **cannot reach a watch on your home Wi-Fi**,
so you install the APK yourself with `adb install` (or use Claude Code instead).

## Prepare your watch (once)

> **Read this first: the watch shows two different port numbers.**
> Both come with the same IP address, but they are **two completely different things**:
>
> | | Where you see it | Example | What it is for |
> |---|---|---|---|
> | **Connection port** | main *Wireless debugging* screen | `192.168.1.50:41234` | connecting, **every time** |
> | **Pairing port + code** | *Pair new device* screen | `192.168.1.50:37099` and `123456` | pairing, **only once** |
>
> Mixing them up is the most common reason it does not work.

![Screen 1 shows the connection port, screen 2 shows the pairing code and a different pairing port](docs/images/two-ports.png)

*Simplified drawing of the two watch screens. Your numbers will be different.*

**Step 1 - Developer options (once).** On the watch open *Settings > About watch > Software information* and tap *Software version* (Samsung) or *Build number* **7 times**, until it says developer mode is on.

**Step 1b - Keep the watch awake (recommended).** A sleeping watch drops Wi-Fi and turns
Wireless debugging off, and then the connection is lost in the middle of the work.
To avoid that:

1. In *Settings > Developer options*, turn on **Stay awake while charging**
   (it is near the top of the list; on a Swedish watch it is called *Vaken vid laddning*).
2. **Put the watch on its charger** while you work. The setting only works while it is charging.

**Step 2 - Wireless debugging (every time).** Put the watch on the **same Wi-Fi** as your computer. Open *Settings > Developer options*, turn on *ADB debugging* and *Wireless debugging*, and accept the question. Tap *Wireless debugging* to open it. Under *IP address & port* you now see the **connection address**, for example:

```
192.168.1.50:41234     IP address = 192.168.1.50   CONNECTION port = 41234
```

**Step 3 - Pair (only the first time).** On the same screen, tap *Pair new device*. A new screen shows a **6-digit code** and an address with the **same IP but a new port**:

```
123456                 the PAIRING CODE
192.168.1.50:37099     same IP address, but this is the PAIRING port = 37099
```

Right away (the code expires in about a minute), tell Claude *"pairing: 192.168.1.50:37099 code 123456"*, or run it yourself:

```bash
scripts/connect_watch.sh pair 192.168.1.50:37099 123456
#                             IP:PAIRING port    code
```

**Step 4 - Connect (every time).** Claude runs `scripts/connect_watch.sh`, which finds the watch on the network by itself. If it cannot, give it the **connection address** from step 2:

```bash
scripts/connect_watch.sh 192.168.1.50:41234
#                        IP:CONNECTION port (from the main Wireless debugging screen)
```

Both ports change every time Wireless debugging is turned on, so always read them fresh from the watch. Full guide: [references/watch-connection.md](wear-os-watch-builder/references/watch-connection.md).

## Your first watch face, step by step

Open Claude Code and type:

> Make me a watch face: black background, a big white 24-hour clock with seconds, the date above it in yellow, and the battery level below.

What happens next:

1. Claude shows a **preview image**. Ask for changes ("bigger date", "green instead of yellow") until you like it.
2. Claude creates the project, writes the XML and **checks it against Google's official schema**.
3. Claude builds `com.example.….apk`, signed with a key that was created just for you.
4. Claude asks you to turn on **Wireless debugging**, connects, installs and **activates** the watch face.
5. Claude takes a **screenshot** of the watch and tells you what it sees.
6. When you are done, turn off Wireless debugging.

Want an app instead? Try:

> Make a small watch app that shows where I am: place name, coordinates and accuracy, with a refresh button.

## Example requests

- *"A minimal analog-style face with only hour and minute markers in grey."*
- *"Show the week number and the step count under the time."*
- *"Make the background color change slowly from blue in the morning to orange in the evening."*
- *"Tapping the date should open the calendar, tapping the time should open the timer."*
- *"Dim everything in always-on mode and hide the seconds."*
- *"An app with one big button that counts my glasses of water today."*
- *"Translate the app texts to German."*

## Using the scripts without Claude

The scripts are normal shell scripts. From the skill folder:

```bash
scripts/setup_sdk.sh                                   # once: download Android tools
scripts/new_project.sh watchface ~/watch/myface "My Face" com.example.myface
# edit ~/watch/myface/res/raw/watchface.xml
scripts/build_watchface.sh ~/watch/myface              # validate + build + sign
scripts/connect_watch.sh                               # find the watch on Wi-Fi
scripts/install.sh ~/watch/myface                      # install, activate, screenshot
```

For an app: `new_project.sh app …`, edit `src/MainActivity.java`, then `build_app.sh`.

## What is in the repository

```
wear-os-watch-builder/            the skill (copy this folder)
├── SKILL.md                      instructions Claude follows
├── scripts/
│   ├── setup_sdk.sh              downloads build-tools, platform and adb
│   ├── make_keystore.sh          creates your private signing key
│   ├── new_project.sh            starts a project from a template
│   ├── validate_watchface.sh     checks watchface.xml against Google's schema
│   ├── check_accessibility.sh    finds screen reader, contrast and tap-area problems
│   ├── a11y_check.py             (the checker itself, used by check_accessibility.sh)
│   ├── patch_wff_xsd.sh          makes Google's schema work with xmllint
│   ├── build_watchface.sh        builds a watch face APK
│   ├── build_app.sh              builds an app APK (javac + d8, no Gradle)
│   ├── connect_watch.sh          pairs/connects adb over Wi-Fi
│   ├── install.sh                installs, activates/opens, screenshots
│   └── screenshot.sh             saves a screenshot of the watch
├── templates/
│   ├── watchface-digital/        24h digital watch face (WFF v4)
│   └── app-location/             "where am I" app (Java, English + Swedish)
└── references/
    ├── accessibility.md          screen readers, contrast, tap areas, testing, WCAG
    ├── wff-cheatsheet.md         watch face tips, tested on a real watch
    ├── app-cheatsheet.md         app tips: layout, permissions, location
    ├── watch-connection.md       developer options, pairing, connecting
    └── troubleshooting.md        common errors and fixes
docs/images/                      pictures for this README
.claude-plugin/                   makes the repo installable as a Claude Code plugin
```

## Accessibility

Everything this skill builds should also work for people who use the **TalkBack** screen
reader, very large text, or who cannot tell some colors apart - **without changing how it
looks** for anyone else.

What Claude does, every time:

1. **Checks the design** while you look at the preview: color as the only signal, low
   contrast, small or crowded tap areas, flashing.
2. **Warns and asks** if something would be hard to use for some people. You get a plain
   explanation, a fix that keeps the look, and the choice: fix it, do it another way, or
   keep it and note it as a known limitation. Claude never decides silently and never
   refuses - it is your watch.
3. **Adds screen reader texts** to the time, date and every value, describes what each tap
   area does ("Steps, opens the step view") and keeps decoration silent.
4. **Runs an automatic check** after the build:
   `scripts/check_accessibility.sh <project>` (MUST FIX / SHOULD CHECK / GOOD TO KNOW).
5. **Offers a TalkBack test** on the watch, and only changes the watch's accessibility
   settings if you say yes - and restores them afterwards.

You do not need to know anything about accessibility to use this. If you do (WCAG,
EN 301 549), [references/accessibility.md](wear-os-watch-builder/references/accessibility.md)
has the full guide, a checklist and a mapping to the requirements.

## Safety and privacy

- **Your signing key stays on your computer** in `~/.wear-os-builder/keystore` with a random password. Never commit or share it. Updates of an app must be signed with the same key.
- **Wireless debugging** lets paired computers install software on the watch. Turn it off when you are done.
- The skill tells Claude **not to uninstall apps, reboot the watch or touch other apps** without asking you.
- The app template sends coordinates to **OpenStreetMap Nominatim** only if the watch's built-in place lookup fails. Remove that part if you do not want it.
- Nothing is sent anywhere else. The build runs locally.

## Limitations

- **Tested on one watch**: Samsung Galaxy Watch (SM-L705F), Wear OS 6, API 36. Other Wear OS 6 watches should work; reports are welcome.
- Watch faces use **WFF version 4**, which needs Wear OS 6. Older watches need a lower version (see [wff-cheatsheet.md](wear-os-watch-builder/references/wff-cheatsheet.md)).
- On Samsung, sideloaded watch faces may **not appear in the watch face picker**. The install script activates them directly; after that they show up among your favourites.
- Apps are plain Java without AndroidX/Compose. Great for small tools, not meant for big apps.
- Publishing to Google Play is not covered (that needs an App Bundle and a Play developer account).
- Windows works through WSL only.

## FAQ

**Do I need Watch Face Studio or Android Studio?**
No. Neither is needed. The skill writes the watch face format directly and builds with Google's command-line tools, which `setup_sdk.sh` downloads for you.

**Does it work on a Pixel Watch or other non-Samsung watches?**
Probably, but it is only tested on a Samsung Galaxy Watch so far. Watch faces need Wear OS 6; apps work on Wear OS 3 and newer. If you try it on another watch, please tell us with the *Watch compatibility report* issue form (see also [issue #2](https://github.com/ibennani/wear-os-watch-builder/issues/2)).

**The connection keeps dropping.**
The watch went to sleep, which turns off Wi-Fi and Wireless debugging. Put it on the charger and turn on *Stay awake while charging* in Developer options, then turn Wireless debugging on again.

**Is it free?**
The skill is free and open source (MIT). The Android tools it downloads are free too. You need your own access to [Claude Code](https://docs.claude.com/en/docs/claude-code/overview) (or claude.ai) to use it with Claude.

**Can I use it without Claude?**
Yes. The build and install scripts work on their own. See [Using the scripts without Claude](#using-the-scripts-without-claude).

**Do I need to know how to code?**
No. You describe what you want and look at previews and screenshots. Knowing a little XML helps if you want to tweak things yourself.

**Can I break my watch?**
Very unlikely. Watch faces and apps are normal installs that you can remove in the watch settings or with `adb uninstall <package>`.

**Why not Android Studio?**
It is huge and slow to set up. A watch face is just XML and images, and a small app is one Java file. Five command-line tools are enough.

**Can I open the result in Samsung's Watch Face Studio?**
No, Watch Face Studio cannot import APKs or raw WFF XML. Advanced WFF features used here (for example expressions) may not exist in Watch Face Studio.

**Can I use my own fonts?**
Yes. Put the `.ttf` in `res/font/` with a lowercase name (e.g. `my_font.ttf`) and use `family="my_font"`. Check the font's license first.

**The bottom of my app is cut off.**
Your watch probably uses large text. See the layout section in [app-cheatsheet.md](wear-os-watch-builder/references/app-cheatsheet.md).

## See also

Made with this skill:

- [ibennani/tydlig-accessible-wear-os-watch-face](https://github.com/ibennani/tydlig-accessible-wear-os-watch-face): *Tydlig*, an accessible watch face whose colors follow the sun, plus a Steps app.

Other people building for Galaxy Watch with Claude Code:

- [JeffClouse77/clawd-watch-face](https://github.com/JeffClouse77/clawd-watch-face): the Claude Code mascot as a living WFF watch face for Galaxy Watch7.
- [Mikalio/wristling](https://github.com/Mikalio/wristling): a pixel creature watch face that shows what Claude Code is doing.
- [Parag-S-Salunkhe/galaxy-watch4](https://github.com/Parag-S-Salunkhe/galaxy-watch4): tuning a Galaxy Watch 4 with Claude Code, plus two WFF faces.
- Official: [Watch Face Format docs](https://developer.android.com/training/wearables/wff), [google/watchface](https://github.com/google/watchface) (schemas and validator), [WFF codelab](https://developer.android.com/codelabs/watch-face-format).

## Credits and licenses

- This repository: [MIT License](LICENSE).
- **Roboto** fonts in the watch face template: SIL Open Font License 1.1, see [ROBOTO-OFL.txt](wear-os-watch-builder/templates/ROBOTO-OFL.txt).
- **Watch Face Format schemas** are downloaded at build time from [google/watchface](https://github.com/google/watchface) (Apache License 2.0); they are not included here.
- Android SDK tools are downloaded from Google and are covered by the [Android SDK license](https://developer.android.com/studio/terms).
- Place names in the app template: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (when the Nominatim fallback is used).

## Contributing

Made something nice with the skill? Tested it on another watch? Please tell us:

- **Show your watch face or app** in [Discussions](https://github.com/ibennani/wear-os-watch-builder/discussions): a photo of the watch and the sentence you gave Claude.
- **Report what works on your watch** (model, Wear OS version) with the *Watch compatibility report* issue form. This is the most useful help right now.
- **Found a bug?** Open a *Bug report* issue.
- New templates, fixes and translations are welcome as pull requests. See [CONTRIBUTING.md](CONTRIBUTING.md).

If the skill saved you time, a ⭐ helps other people find it.

Made by Ilias Bennani with Claude.
