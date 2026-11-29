# Contributing

Thank you for helping! This project is small and friendly. You do not need to be an Android expert.

## The most useful help right now

**Test on your watch and tell us how it went.** The skill is tested on one watch only
(Samsung Galaxy Watch SM-L705F, Wear OS 6). Open a
[Watch compatibility report](https://github.com/ibennani/wear-os-watch-builder/issues/new?template=watch-compatibility.yml)
with your watch model, Wear OS version and what worked or failed. Reports from older
Wear OS versions and non-Samsung watches are especially welcome.

## Other ways to help

- **Share what you made** in [Discussions](https://github.com/ibennani/wear-os-watch-builder/discussions):
  a photo of the watch and the request you gave Claude.
- **Report a bug** with the bug report form. Include the command or request, the full error
  text and your computer's OS.
- **Improve the cheat sheets** in `wear-os-watch-builder/references/`. If you found a
  Watch Face Format pitfall, add it with a short tested example.
- **Add a template**, for example an analog watch face or a complication. Keep the same
  structure as the existing templates and make sure `scripts/build_watchface.sh` or
  `scripts/build_app.sh` builds it without errors.
- **Translate** the app template texts (`res/values-xx/strings.xml`).
- **Test with TalkBack** and report what you hear, or improve `references/accessibility.md`.
  Anything marked *(to verify)* there is especially welcome. Run
  `scripts/check_accessibility.sh` on your project before a pull request.

## Pull requests

1. Fork the repo and create a branch.
2. Keep changes small and focused. Shell scripts should stay readable and work with `bash` on
   Linux and macOS.
3. If you change a template or script, build a watch face or app with it and, if you can,
   install it on a real watch. Say in the pull request which watch you tested on.
4. Never commit signing keys, keystores or passwords.

## Plain language

The README is written for people who are not developers. Please keep new text short and
clear, explain technical words the first time you use them, and use numbered steps for
anything the reader has to do.

By contributing you agree that your contribution is released under the [MIT License](LICENSE).
