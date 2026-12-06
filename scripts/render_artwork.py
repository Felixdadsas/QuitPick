#!/usr/bin/env python3
"""Draw the app icon and interface illustrations. These are drawings, not Mac screenshots."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ICON_DIR = ROOT / "QuitPick" / "Assets.xcassets" / "AppIcon.appiconset"
DOCS = ROOT / "docs"
LATIN = "/usr/share/fonts/truetype/macos/Inter-Regular.ttf"
LATIN_MED = "/usr/share/fonts/truetype/macos/Inter-Medium.ttf"
LATIN_SEMI = "/usr/share/fonts/truetype/macos/Inter-SemiBold.ttf"
CJK = "/usr/share/fonts/truetype/wqy/wqy-microhei.ttc"

BLUE = (0, 122, 255, 255)
INK = (28, 28, 30, 255)
SECONDARY = (110, 110, 115, 255)
HAIRLINE = (229, 229, 234, 255)
WHITE = (255, 255, 255, 255)
PANEL = (252, 252, 253, 255)
PILL = (236, 236, 240, 255)


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def draw_icon(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    blue = (52, 120, 246, 255)
    radius = max(2, int(round(size * 0.223)))
    draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=blue)

    def u(value: float) -> int:
        return int(round(value * size / 1024))

    if size < 28:
        inset = u(220)
        draw.rounded_rectangle(
            (inset, u(250), size - inset, size - u(250)),
            radius=max(2, u(48)),
            fill=WHITE,
        )
        return image

    body = (u(312), u(286), u(712), u(738))
    draw.rounded_rectangle(body, radius=u(46), fill=WHITE)
    pin_w, pin_h = u(86), u(36)
    for y in (u(372), u(494), u(616)):
        draw.rounded_rectangle((u(226), y, u(226) + pin_w, y + pin_h), radius=u(8), fill=WHITE)
        draw.rounded_rectangle((u(712), y, u(712) + pin_w, y + pin_h), radius=u(8), fill=WHITE)
    draw.rounded_rectangle((u(372), u(400), u(652), u(448)), radius=u(14), fill=blue)
    draw.rounded_rectangle((u(372), u(512), u(560), u(560)), radius=u(14), fill=blue)
    return image


def write_icon_set() -> None:
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        ("icon_16x16.png", 16),
        ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32),
        ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128),
        ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256),
        ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512),
        ("icon_512x512@2x.png", 1024),
    ]
    images = [
        {"filename": name, "idiom": "mac", "scale": "2x" if "@2x" in name else "1x", "size": size_name(name)}
        for name, _pixels in specs
    ]
    for name, pixels in specs:
        draw_icon(pixels).save(ICON_DIR / name)
    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    import json

    (ICON_DIR / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n", encoding="utf-8")
    catalog = ICON_DIR.parent
    (catalog / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n",
        encoding="utf-8",
    )
    draw_icon(256).save(DOCS / "icon.png")


def size_name(filename: str) -> str:
    table = {
        "icon_16x16.png": "16x16",
        "icon_16x16@2x.png": "16x16",
        "icon_32x32.png": "32x32",
        "icon_32x32@2x.png": "32x32",
        "icon_128x128.png": "128x128",
        "icon_128x128@2x.png": "128x128",
        "icon_256x256.png": "256x256",
        "icon_256x256@2x.png": "256x256",
        "icon_512x512.png": "512x512",
        "icon_512x512@2x.png": "512x512",
    }
    return table[filename]


def text_width(draw: ImageDraw.ImageDraw, value: str, face: ImageFont.FreeTypeFont) -> int:
    return int(draw.textlength(value, font=face))


def checkbox(draw: ImageDraw.ImageDraw, x: int, y: int, checked: bool, scale: int) -> None:
    size = 15 * scale
    radius = 4 * scale
    box = (x, y, x + size, y + size)
    if checked:
        draw.rounded_rectangle(box, radius=radius, fill=BLUE)
        draw.line(
            (x + 3 * scale, y + 8 * scale, x + 6 * scale, y + 11 * scale),
            fill=WHITE,
            width=max(2, 2 * scale),
        )
        draw.line(
            (x + 6 * scale, y + 11 * scale, x + 12 * scale, y + 4 * scale),
            fill=WHITE,
            width=max(2, 2 * scale),
        )
    else:
        draw.rounded_rectangle(box, radius=radius, outline=(190, 190, 196, 255), width=max(1, scale))


def pin(draw: ImageDraw.ImageDraw, x: int, y: int, filled: bool, scale: int) -> None:
    color = BLUE if filled else SECONDARY
    width = max(2, int(1.6 * scale))
    # A pushpin: round head, then a short diagonal point.
    draw.line((x + 3 * scale, y + 11 * scale, x + 12 * scale, y + 2 * scale), fill=color, width=width)
    head = 7 * scale
    box = (x, y + 6 * scale, x + head, y + 6 * scale + head)
    draw.ellipse(box, outline=color, width=width)
    if filled:
        draw.ellipse(
            (box[0] + scale, box[1] + scale, box[2] - scale, box[3] - scale),
            fill=color,
        )


def app_glyph(draw: ImageDraw.ImageDraw, x: int, y: int, color: tuple, letter: str, face, scale: int) -> None:
    size = 20 * scale
    draw.rounded_rectangle((x, y, x + size, y + size), radius=5 * scale, fill=color)
    tw = text_width(draw, letter, face)
    draw.text((x + (size - tw) / 2, y + 2 * scale), letter, font=face, fill=WHITE)


def render_running(copy: dict, outfile: Path) -> None:
    scale = 2
    row_count = len(copy["rows"])
    panel_h = (236 + row_count * 46) * scale
    width, height = 560 * scale, 28 * scale + 10 * scale + panel_h + 28 * scale
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for y in range(height):
        t = y / height
        color = (
            int(217 + (247 - 217) * t),
            int(228 + (244 - 228) * t),
            int(245 + (239 - 245) * t),
            255,
        )
        draw.line((0, y, width, y), fill=color)

    bar_h = 28 * scale
    draw.rectangle((0, 0, width, bar_h), fill=(245, 245, 247, 255))
    draw.line((0, bar_h, width, bar_h), fill=(210, 210, 214, 255))
    clock = font(LATIN_MED, 13 * scale)
    draw.text((width - 58 * scale, 6 * scale), "9:41", font=clock, fill=INK)
    chip = draw_icon(128).resize((18 * scale, 18 * scale), Image.Resampling.LANCZOS)
    image.alpha_composite(chip, (width - 92 * scale, 5 * scale))

    panel_w = 380 * scale
    panel_x = width - panel_w - 28 * scale
    panel_y = bar_h + 10 * scale
    shadow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_draw.rounded_rectangle(
        (panel_x - 2 * scale, panel_y + 6 * scale, panel_x + panel_w + 2 * scale, panel_y + panel_h),
        radius=16 * scale,
        fill=(0, 0, 0, 36),
    )
    shadow = shadow.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(8 * scale))
    image.alpha_composite(shadow)
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(
        (panel_x, panel_y, panel_x + panel_w, panel_y + panel_h),
        radius=14 * scale,
        fill=PANEL,
    )
    # Pointer under the menu-bar icon.
    tip_x = width - 83 * scale
    tip_y = panel_y
    draw.polygon(
        [(tip_x - 8 * scale, tip_y + 2), (tip_x + 8 * scale, tip_y + 2), (tip_x, tip_y - 8 * scale)],
        fill=PANEL,
    )

    title_font = font(copy["title_font"], 16 * scale)
    body_font = font(copy["body_font"], 13 * scale)
    caption_font = font(copy["caption_font"], 11 * scale)
    small_font = font(copy["caption_font"], 10 * scale)
    button_font = font(copy["button_font"], 14 * scale)

    x = panel_x + 16 * scale
    y = panel_y + 16 * scale
    draw.text((x, y), copy["title"], font=title_font, fill=INK)
    pill = copy["pressure"]
    pill_font = caption_font
    pill_w = text_width(draw, pill, pill_font) + 16 * scale
    pill_x = panel_x + panel_w - 16 * scale - pill_w
    draw.rounded_rectangle(
        (pill_x, y, pill_x + pill_w, y + 22 * scale),
        radius=11 * scale,
        fill=PILL,
    )
    draw.text((pill_x + 8 * scale, y + 3 * scale), pill, font=pill_font, fill=SECONDARY)
    y += 26 * scale
    draw.text((x, y), copy["memory"], font=caption_font, fill=SECONDARY)
    y += 24 * scale
    draw.line((panel_x, y, panel_x + panel_w, y), fill=HAIRLINE)
    y += 8 * scale

    for row in copy["rows"]:
        checkbox(draw, x, y + 6 * scale, row["checked"], scale)
        app_glyph(draw, x + 26 * scale, y + 4 * scale, row["color"], row["letter"], button_font, scale)
        name_x = x + 54 * scale
        draw.text((name_x, y + 2 * scale), row["name"], font=body_font, fill=INK)
        if row.get("badge"):
            draw.text((name_x, y + 18 * scale), row["badge"], font=small_font, fill=SECONDARY)
        mem = row["memory"]
        mem_w = text_width(draw, mem, caption_font)
        pin_x = panel_x + panel_w - 28 * scale
        draw.text((pin_x - 12 * scale - mem_w, y + 8 * scale), mem, font=caption_font, fill=SECONDARY)
        pin(draw, pin_x, y + 6 * scale, row["kept"], scale)
        y += 46 * scale

    draw.line((panel_x, y, panel_x + panel_w, y), fill=HAIRLINE)
    y += 10 * scale
    link = caption_font
    draw.text((x, y), copy["select_all"], font=link, fill=BLUE)
    draw.text((x + text_width(draw, copy["select_all"], link) + 16 * scale, y), copy["select_none"], font=link, fill=BLUE)
    keep = copy["keep"]
    draw.text((panel_x + panel_w - 16 * scale - text_width(draw, keep, link), y), keep, font=link, fill=BLUE)
    y += 28 * scale
    button = (x, y, panel_x + panel_w - 16 * scale, y + 34 * scale)
    draw.rounded_rectangle(button, radius=8 * scale, fill=BLUE)
    label = copy["quit"]
    lw = text_width(draw, label, button_font)
    draw.text(((button[0] + button[2] - lw) / 2, y + 8 * scale), label, font=button_font, fill=WHITE)
    y += 44 * scale
    max_text = panel_w - 32 * scale
    line = ""
    for character in copy["footer"]:
        if text_width(draw, line + character, small_font) <= max_text:
            line += character
        else:
            draw.text((x, y), line, font=small_font, fill=SECONDARY)
            y += 15 * scale
            line = character
    if line:
        draw.text((x, y), line, font=small_font, fill=SECONDARY)

    DOCS.mkdir(parents=True, exist_ok=True)
    image.convert("RGB").save(outfile, quality=95)


def render_keep(outfile: Path) -> None:
    scale = 2
    width, height = 520 * scale, 380 * scale
    image = Image.new("RGBA", (width, height), (236, 240, 245, 255))
    draw = ImageDraw.Draw(image)
    panel_w = 380 * scale
    panel_x = (width - panel_w) // 2
    panel_y = 24 * scale
    panel_h = 320 * scale
    draw.rounded_rectangle(
        (panel_x, panel_y, panel_x + panel_w, panel_y + panel_h),
        radius=14 * scale,
        fill=PANEL,
    )
    title_font = font(CJK, 16 * scale)
    body_font = font(CJK, 13 * scale)
    caption_font = font(CJK, 11 * scale)
    small_font = font(CJK, 10 * scale)
    x = panel_x + 16 * scale
    y = panel_y + 16 * scale
    draw.text((x, y), "返回", font=body_font, fill=BLUE)
    title = "保留列表"
    draw.text((panel_x + (panel_w - text_width(draw, title, title_font)) / 2, y), title, font=title_font, fill=INK)
    y += 36 * scale
    explanation = "保留的软件默认不勾选。除非你这次手动勾选，否则不会退出。"
    draw.text((x, y), explanation, font=caption_font, fill=SECONDARY)
    y += 36 * scale
    draw.line((panel_x, y, panel_x + panel_w, y), fill=HAIRLINE)
    y += 12 * scale
    rows = [
        ("Terminal", "com.apple.Terminal", None),
        ("Figma", "com.figma.Desktop", "未在运行"),
    ]
    for name, bundle, note in rows:
        draw.text((x, y), name, font=body_font, fill=INK)
        draw.text((x, y + 18 * scale), bundle, font=small_font, fill=(160, 160, 166, 255))
        if note:
            draw.text((x, y + 34 * scale), note, font=small_font, fill=SECONDARY)
            row_h = 58 * scale
        else:
            row_h = 44 * scale
        remove = "移除"
        draw.text(
            (panel_x + panel_w - 16 * scale - text_width(draw, remove, caption_font), y + 8 * scale),
            remove,
            font=caption_font,
            fill=BLUE,
        )
        y += row_h
        draw.line((x, y, panel_x + panel_w, y), fill=HAIRLINE)
        y += 8 * scale
    y = panel_y + panel_h - 58 * scale
    draw.line((panel_x, y, panel_x + panel_w, y), fill=HAIRLINE)
    quit_self = "退出选退"
    draw.text(
        (panel_x + (panel_w - text_width(draw, quit_self, body_font)) / 2, y + 12 * scale),
        quit_self,
        font=body_font,
        fill=SECONDARY,
    )
    version = "选退 1.0"
    draw.text(
        (panel_x + (panel_w - text_width(draw, version, small_font)) / 2, y + 34 * scale),
        version,
        font=small_font,
        fill=(170, 170, 176, 255),
    )
    image.convert("RGB").save(outfile, quality=95)


def main() -> None:
    DOCS.mkdir(parents=True, exist_ok=True)
    write_icon_set()
    rows = [
        {"name": "Google Chrome", "letter": "C", "color": (66, 133, 244, 255), "memory": "1.8 GB", "checked": True, "kept": False},
        {"name": "Slack", "letter": "S", "color": (97, 31, 105, 255), "memory": "640 MB", "checked": True, "kept": False},
        {"name": "Spotify", "letter": "S", "color": (29, 185, 84, 255), "memory": "280 MB", "checked": False, "kept": False},
        {"name": "Notes", "letter": "N", "color": (245, 180, 50, 255), "memory": "160 MB", "checked": True, "kept": False},
        {"name": "Terminal", "letter": "T", "color": (40, 40, 42, 255), "memory": "90 MB", "checked": False, "kept": True, "badge": "Keep"},
    ]
    render_running(
        {
            "title": "QuitPick",
            "title_font": LATIN_SEMI,
            "body_font": LATIN,
            "caption_font": LATIN,
            "button_font": LATIN_SEMI,
            "pressure": "Pressure normal",
            "memory": "11.2 GB of 16 GB used",
            "select_all": "Select All",
            "select_none": "Select None",
            "keep": "Keep List",
            "quit": "Quit Selected (3)",
            "footer": "Normal quit, same as Command-Q. Unsaved work can still prompt.",
            "rows": rows,
        },
        DOCS / "preview-en.png",
    )
    zh_rows = [dict(row) for row in rows]
    zh_rows[-1] = dict(zh_rows[-1], badge="保留")
    render_running(
        {
            "title": "选退",
            "title_font": CJK,
            "body_font": CJK,
            "caption_font": CJK,
            "button_font": CJK,
            "pressure": "压力正常",
            "memory": "已用 11.2 GB / 16 GB",
            "select_all": "全选",
            "select_none": "全不选",
            "keep": "保留列表",
            "quit": "退出所选（3）",
            "footer": "正常退出，与 Command-Q 相同。未保存的内容仍会提示。",
            "rows": zh_rows,
        },
        DOCS / "preview-zh.png",
    )
    render_keep(DOCS / "preview-keep-zh.png")
    print("artwork written")


if __name__ == "__main__":
    main()
