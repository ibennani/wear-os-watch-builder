#!/usr/bin/env python3
"""Accessibility check for a watch face or app project made with this skill.

It reads the project files (no watch needed) and lists things that may make the
result hard or impossible to use for people who use the TalkBack screen reader,
large text, or who cannot tell colors apart.

It cannot prove that something IS accessible - only a real test with TalkBack on
the watch can do that (see references/accessibility.md). It finds the common
mistakes early, so they can be fixed or consciously accepted.

Usage:  a11y_check.py <project-folder> [--screen-px 480] [--dpi 320] [--strict]
        --screen-px / --dpi : the watch's screen width in pixels and density
                              (adb shell wm size / adb shell wm density).
        --strict            : exit code 1 if anything in "MUST FIX" was found.
Exit code 0 otherwise. Plain text output, grouped by severity.
"""
import argparse
import os
import re
import sys
import xml.etree.ElementTree as ET

A = "{http://schemas.android.com/apk/res/android}"
PARTS = ("PartText", "PartImage", "PartDraw", "PartAnimatedImage", "ComplicationSlot", "Group")
MIN_DP = 48          # Android / Wear OS minimum touch target
DECOR_PREFIXES = ("decor", "deco_", "deco:", "ref_")   # names of parts that are silent on purpose

must, should, info = [], [], []


def where(el):
    n = el.get("name")
    return f'{el.tag} "{n}"' if n else el.tag


# ---------------------------------------------------------------- colors
def parse_color(s):
    if not s or not s.startswith("#"):
        return None
    h = s[1:]
    if len(h) == 8:
        h = h[2:]
    if len(h) != 6:
        return None
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lum(c):
    def lin(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(v) for v in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


# ---------------------------------------------------------------- watch face
def check_watchface(proj, scale_dp):
    path = os.path.join(proj, "res", "raw", "watchface.xml")
    root = ET.parse(path).getroot()
    parent = {c: p for p in root.iter() for c in p}

    def has_sr(el):
        return el.find("ScreenReader") is not None

    def announced_by_ancestor(el):
        p = parent.get(el)
        while p is not None:
            if p.tag in PARTS and has_sr(p):
                return True
            p = parent.get(p)
        return False

    def covered_by_sr_part(el):
        # an invisible part with a ScreenReader that covers this part counts as its text
        try:
            x, y = int(el.get("x")), int(el.get("y"))
            w, h = int(el.get("width")), int(el.get("height"))
        except (TypeError, ValueError):
            return False
        cx, cy = x + w / 2, y + h / 2
        for o in root.iter():
            if o.tag in ("PartDraw", "PartText", "PartImage") and o is not el and has_sr(o):
                try:
                    ox, oy = int(o.get("x")), int(o.get("y"))
                    ow, oh = int(o.get("width")), int(o.get("height"))
                except (TypeError, ValueError):
                    continue
                if ow < 400 and ox <= cx <= ox + ow and oy <= cy <= oy + oh:
                    return True
        return False

    def is_decor(el):
        # silent on purpose: the element itself or one of its groups is named decor...
        while el is not None:
            if (el.get("name") or "").lower().startswith(DECOR_PREFIXES):
                return True
            el = parent.get(el)
        return False

    sr_count = sum(1 for _ in root.iter("ScreenReader"))
    if sr_count == 0:
        must.append("The watch face has no <ScreenReader> at all. With TalkBack on, the user "
                    "hears nothing useful (or only fragments). Add a ScreenReader text to the "
                    "time and to every piece of information. See references/accessibility.md, part 2.")

    # time digits (handled together in check 3)
    digit_re = re.compile(r"(floor\(\s*\[(HOUR|MINUTE|SECOND)[A-Z0-9_]*\]\s*/\s*10\s*\))|(\[(HOUR|MINUTE|SECOND)[A-Z0-9_]*\]\s*%\s*10)")
    digit_parts = [el for el in root.iter("PartText")
                   if digit_re.search(" ".join(p.get("expression", "") for p in el.iter("Parameter")))]

    # 0. screen reader texts on big groups (not exposed on the test watch)
    for el in root.iter("Group"):
        if not has_sr(el):
            continue
        try:
            w, h = int(el.get("width")), int(el.get("height"))
        except (TypeError, ValueError):
            continue
        if w >= 400 and h >= 400:
            must.append(f"{where(el)}: the ScreenReader text is on a full-screen Group ({w} x {h}). "
                        "On the test watch such texts were not read at all. Move it to a part with tight "
                        "bounds, e.g. an invisible PartDraw over the drawn text.")

    # 1. visible text without a screen reader text
    for el in root.iter("PartText"):
        if el in digit_parts or has_sr(el) or announced_by_ancestor(el) or is_decor(el) or covered_by_sr_part(el):
            continue
        should.append(f"{where(el)}: text without a ScreenReader text (and not inside a Group that has one). "
                      "If it carries information, give it one. If it is only a label that is already "
                      "part of another text, name it decor_... to mark it silent on purpose.")

    # 2. tap targets
    for el in root.iter("Launch"):
        part = parent.get(el)
        if part is None:
            continue
        if not (has_sr(part) or announced_by_ancestor(part)):
            must.append(f"{where(part)} opens \"{el.get('target')}\" when tapped but has no ScreenReader "
                        "text. A TalkBack user cannot know what the area does. Describe it, e.g. "
                        "\"Steps, opens the step view\".")
        try:
            w, h = int(part.get("width")), int(part.get("height"))
        except (TypeError, ValueError):
            continue
        wdp, hdp = w * scale_dp, h * scale_dp
        if wdp < MIN_DP or hdp < MIN_DP:
            should.append(f"{where(part)}: tap area is about {wdp:.0f} x {hdp:.0f} dp, below the "
                          f"recommended {MIN_DP} x {MIN_DP} dp. Make the invisible tap area larger "
                          "(it can be bigger than the text) if it does not overlap another tap area.")

    # 3. time or numbers split into single digits
    digit_parts = [e for e in digit_parts if not is_decor(e)]
    if digit_parts and not all(announced_by_ancestor(e) or has_sr(e) or covered_by_sr_part(e) for e in digit_parts):
        must.append("The time is drawn digit by digit (" + ", ".join(where(e) for e in digit_parts) +
                    "). TalkBack would read single digits. Give the single digits no ScreenReader and put ONE "
                    "text for the whole time on an invisible part (or the tap area) covering them.")

    # 4. meaning carried by color
    for el in root.iter("Transform"):
        if el.get("target") in ("color", "tintColor") and "?" in (el.get("value") or ""):
            p = parent.get(el)
            while p is not None and p.tag not in PARTS:
                p = parent.get(p)
            info.append(f"{where(p) if p is not None else 'An element'} changes color depending on a "
                        "condition. If the color MEANS something (goal reached, battery low), say it in "
                        "the ScreenReader text too (WCAG 1.4.1 Use of color).")

    # 5. flicker / animation
    rand_parts = set()
    for el in root.iter("Transform"):
        if "rand(" in (el.get("value") or ""):
            p = parent.get(el)
            while p is not None and p.tag not in PARTS:
                p = parent.get(p)
            if p is not None:
                rand_parts.add(where(p))
    if rand_parts or root.find(".//PartAnimatedImage") is not None:
        names = sorted(rand_parts)
        shown = ", ".join(names[:4]) + (f" and {len(names) - 4} more" if len(names) > 4 else "")
        should.append("The face has flicker or animation (" + (shown or "animated image") +
                      "). Keep flashing areas small and never more than 3 flashes per second over a large "
                      "area (WCAG 2.3.1), and offer a setting to turn the animation off "
                      "(BooleanConfiguration). Watch faces cannot read the system 'remove animations' setting.")

    # 6. static text contrast against a plain background
    scene = root.find("Scene")
    bg = parse_color(scene.get("backgroundColor")) if scene is not None else None
    has_images = root.find(".//PartImage") is not None or root.find(".//Fill") is not None
    if bg and not has_images:
        for font in root.iter("Font"):
            fc = parse_color(font.get("color"))
            if not fc or font.find("Transform") is not None:
                continue
            size = float(font.get("size") or 0)
            need = 3.0 if size >= 24 * 1.333 else 4.5   # rough "large text" rule in canvas units
            r = contrast(fc, bg)
            if r < need:
                must.append(f"Text color {font.get('color')} on background {scene.get('backgroundColor')} "
                            f"has contrast {r:.1f}:1, below {need}:1 (WCAG 1.4.3).")
    else:
        info.append("Background uses images or changing colors, so text contrast cannot be checked "
                    "automatically. Check the worst case of every text against the background "
                    "(see references/accessibility.md, part 5).")

    # 7. string resources for ScreenReader ids
    strings = {}
    for folder in os.listdir(os.path.join(proj, "res")):
        if folder == "values" or folder.startswith("values-"):
            f = os.path.join(proj, "res", folder, "strings.xml")
            if os.path.isfile(f):
                for s in ET.parse(f).getroot().iter("string"):
                    strings.setdefault(s.get("name"), []).append(folder)
    for sr in root.iter("ScreenReader"):
        sid = sr.get("stringId") or ""
        if re.fullmatch(r"[a-z0-9_]+", sid) and sid not in strings:
            must.append(f'ScreenReader stringId "{sid}" is not in res/values/strings.xml.')
    if not os.path.isfile(os.path.join(proj, "res", "values", "strings.xml")):
        should.append("No res/values/strings.xml: screen reader texts cannot be translated.")

    # 8. ambient mode
    if root.find(".//Variant[@mode='AMBIENT']") is None:
        info.append("No always-on (ambient) variant. That is fine if the user does not use always-on, "
                    "but then say so in the project notes.")


# ---------------------------------------------------------------- app
def check_app(proj):
    src = ""
    for dp, _, files in os.walk(os.path.join(proj, "src")):
        for f in files:
            if f.endswith((".java", ".kt")):
                with open(os.path.join(dp, f), encoding="utf-8") as fh:
                    src += fh.read() + "\n"
    if not src:
        return
    if re.search(r"setOnClickListener|clickable\s*\(", src) and not re.search(r"setContentDescription|contentDescription", src):
        must.append("The app has tappable things but no content descriptions. Every button needs a "
                    "text that TalkBack can read (setContentDescription / Modifier.semantics).")
    if re.search(r"ImageView|Image\(", src) and "setImportantForAccessibility" not in src and "contentDescription = null" not in src:
        should.append("Images: mark purely decorative images as not important for accessibility, and give "
                      "informative images a description.")
    if re.search(r"COMPLEX_UNIT_(PX|DIP)", src) and "set(" not in src:
        should.append("Text sizes set in px or dp do not follow the user's text size setting. Use sp.")
    if not re.search(r"setAccessibilityHeading|heading\(\)", src):
        info.append("No headings marked. If the screen has sections, mark the section titles as headings "
                    "so TalkBack users can jump between them.")
    if not re.search(r"LiveRegion|liveRegion", src):
        info.append("No live region. If a value changes while the user looks at it (a counter, a status), "
                    "consider a polite live region so TalkBack announces the change.")
    if not re.search(r"ScrollView|ScalingLazyColumn|rotary", src):
        should.append("No scrolling container found. With large text the content may not fit; use a "
                      "ScrollView (or ScalingLazyColumn) that the rotating bezel/crown can scroll.")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("project")
    ap.add_argument("--screen-px", type=float, default=480)
    ap.add_argument("--dpi", type=float, default=320)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args()
    proj = os.path.abspath(a.project)
    # 1 canvas unit (450 wide) -> px -> dp
    scale_dp = (a.screen_px / 450.0) / (a.dpi / 160.0)

    face = os.path.isfile(os.path.join(proj, "res", "raw", "watchface.xml"))
    if face:
        check_watchface(proj, scale_dp)
    else:
        check_app(proj)

    print(f"Accessibility check: {proj} ({'watch face' if face else 'app'})")
    print(f"Assumed screen: {a.screen_px:.0f} px wide, {a.dpi:.0f} dpi "
          "(check with: adb shell wm size / adb shell wm density)\n")
    for title, items in (("MUST FIX", must), ("SHOULD CHECK", should), ("GOOD TO KNOW", info)):
        print(f"{title} ({len(items)})")
        for i in items:
            print(f"  - {i}")
        print()
    print("This check reads the files only. Always finish with a real TalkBack test on the watch "
          "(references/accessibility.md, part 8).")
    sys.exit(1 if a.strict and must else 0)


if __name__ == "__main__":
    main()
