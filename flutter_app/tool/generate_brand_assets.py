#!/usr/bin/env python3
"""Generate the app icon, splash mark and their PNG renders from one source.

The mark is an arch (a hall doorway) on a step, with a sparkle. It is drawn once
here and reused at every size, so changing the shape in one place changes the
icon, the adaptive layers, the splash and the in-app intro mark.

Run from flutter_app/:
    python3 tool/generate_brand_assets.py

Writes assets/brand/*.svg (the editable source) and the PNGs the platform tools
consume. Requires ImageMagick (`magick`) on PATH.
"""
import pathlib
import subprocess

BRAND = pathlib.Path("assets/brand")
VIOLET = "#7C3AED"
DEEP = "#4C1D95"
GOLD = "#FCD34D"

# The mark in its own 1024 coordinate space. Bbox: x 286..834, y 214..820.
ARCH = (
    "M316 768 V572 A196 196 0 0 1 708 572 V768 "
    "H628 V624 A116 116 0 0 0 396 624 V768 Z"
)
STEP = "M286 772 h452 a24 24 0 0 1 24 24 v0 a24 24 0 0 1 -24 24 h-452 a24 24 0 0 1 -24 -24 v0 a24 24 0 0 1 24 -24 z"
SPARKLE = (
    "M748 214 C758 268 780 290 834 300 C780 310 758 332 748 386 "
    "C738 332 716 310 662 300 C716 290 738 268 748 214 Z"
)
MARK_BBOX = (286, 214, 834, 820)


def mark(fill="#FFFFFF", sparkle=GOLD, opacity=1.0):
    return (
        f'<g opacity="{opacity}">'
        f'<path d="{ARCH}" fill="{fill}" fill-rule="evenodd"/>'
        f'<path d="{STEP}" fill="{fill}"/>'
        f'<path d="{SPARKLE}" fill="{sparkle}"/>'
        "</g>"
    )


def svg(body, size=1024):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
        f'viewBox="0 0 {size} {size}">{body}</svg>\n'
    )


def gradient_defs():
    return (
        "<defs>"
        '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">'
        f'<stop offset="0" stop-color="{VIOLET}"/>'
        f'<stop offset="1" stop-color="{DEEP}"/>'
        "</linearGradient>"
        '<linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.18"/>'
        '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>'
        "</linearGradient>"
        "</defs>"
    )


def centered_mark(fill_ratio, size=1024, **kw):
    """Mark scaled so its bbox is `fill_ratio` of the canvas, and centred."""
    x0, y0, x1, y1 = MARK_BBOX
    w, h = x1 - x0, y1 - y0
    s = fill_ratio * size / max(w, h)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    tx, ty = size / 2 - cx * s, size / 2 - cy * s
    return f'<g transform="translate({tx:.2f} {ty:.2f}) scale({s:.4f})">{mark(**kw)}</g>'


def write(name, text):
    path = BRAND / name
    path.write_text(text)
    print("wrote", path)


def render(src, out, size):
    subprocess.run(["magick", "-background", "none", str(BRAND / src),
                    "-resize", f"{size}x{size}", str(BRAND / out)], check=True)
    print("rendered", BRAND / out, size)


def main():
    BRAND.mkdir(parents=True, exist_ok=True)

    # Full icon: gradient rounded square with the mark.
    write("app_icon.svg", svg(
        gradient_defs()
        + '<rect width="1024" height="1024" rx="228" fill="url(#bg)"/>'
        + '<rect width="1024" height="1024" rx="228" fill="url(#sheen)"/>'
        + mark()
    ))
    # Adaptive background layer: full bleed, no rounding (the launcher masks it).
    write("app_icon_background.svg", svg(
        gradient_defs()
        + '<rect width="1024" height="1024" fill="url(#bg)"/>'
    ))
    # Adaptive foreground layer: mark inside the 66/108 safe zone.
    write("app_icon_foreground.svg", svg(centered_mark(0.85)))
    # Themed (monochrome) layer: one colour, the system tints it.
    write("app_icon_monochrome.svg", svg(centered_mark(0.58, sparkle="#FFFFFF")))
    # Splash: mark alone on transparency, for a dark brand background.
    write("splash_mark.svg", svg(centered_mark(0.78)))

    render("app_icon.svg", "app_icon_1024.png", 1024)
    render("app_icon_background.svg", "app_icon_background_1024.png", 1024)
    render("app_icon_foreground.svg", "app_icon_foreground_1024.png", 1024)
    render("app_icon_monochrome.svg", "app_icon_monochrome_1024.png", 1024)
    render("splash_mark.svg", "splash_mark_1024.png", 1024)
    # Android 12+ splash icon: 1152px, mark inside the inner two thirds.
    render("splash_mark.svg", "splash_mark_android12_1152.png", 1152)


if __name__ == "__main__":
    main()
