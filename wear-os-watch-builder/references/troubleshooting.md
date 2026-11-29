# Troubleshooting

| Problem | Cause and fix |
|---|---|
| `Android SDK not found` | Run `scripts/setup_sdk.sh`. Set `WOB_HOME` or `ANDROID_SDK_ROOT` if you keep it elsewhere. |
| `Java 17 or newer is needed` | Install a JDK (e.g. `sudo apt install openjdk-17-jdk-headless`, or `brew install openjdk@17`). |
| `xmllint is missing` | `sudo apt install libxml2-utils` (Debian/Ubuntu). macOS has it built in. |
| Schema error `is not a valid value of the atomic type 'xs:integer'` | x/y/width/height must be whole numbers. |
| Schema error `This element is not expected` | Typo in an element name or element in the wrong place. The message lists what is allowed there. |
| aapt2: `invalid file name` | Resource file names must be lowercase `a-z 0-9 _` (e.g. `roboto_bold.ttf`, not `Roboto-Bold.ttf`). |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Same package already installed with another signing key. `adb uninstall <package>`, then install again. |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | Raise `android:versionCode` in the manifest. |
| `INSTALL_FAILED_OLDER_SDK` | The watch is older than `minSdkVersion`. For watch faces, use a lower WFF version (see wff-cheatsheet.md). |
| Watch face not in the watch face list | Common on Samsung for sideloaded faces. `scripts/install.sh` activates it directly with a debug broadcast; afterwards it shows among favourites. |
| Watch face is all black / a color is black | In `extractColorFromColors` every color needs `#`. Check `adb logcat \| grep -i GradientUtil`. |
| App: bottom of the screen cut off | Large font scale. Use a `ScrollView`, smaller paddings, `setIncludeFontPadding(false)`. |
| App: location never appears | Permission denied, or indoors with GPS only. The template also listens to network/fused providers. |
| Connection worked, then `Connection refused` | The watch slept and Wireless debugging turned off. Put the watch on its charger, turn on *Stay awake while charging* (Developer options), turn Wireless debugging on again, connect. |
| `connect_watch.sh` finds nothing | Same Wi-Fi? Wireless debugging still on? Paired? Try `adb connect <ip:port>` from the watch screen. |
| Pairing code rejected | It expired; tap Pair new device again and run the pair command immediately. |
| Screenshot is black | The watch screen was off. Tap the watch and try again. |
| TalkBack reads nothing on the watch face | No `<ScreenReader>` texts. See `accessibility.md`, part 2. |
| TalkBack reads the time digit by digit | The digits are separate parts. Put them in one `<Group>` with one `<ScreenReader>`. |
| TalkBack stops on empty or "unlabelled" items | A part has an empty or meaningless screen reader text. Remove it from decoration. |
| TalkBack reads a text id instead of the text | The `stringId` is missing from `res/values/strings.xml`. `check_accessibility.sh` lists these. |
| Stuck with TalkBack on | Double-tap to activate, swipe to move. Turn it off in Settings > Accessibility, or restore the saved `enabled_accessibility_services` value with adb. |
