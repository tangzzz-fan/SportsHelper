"""把原始截图排版成 App Store 商品图（中英双语）。

**尺寸不是 1320×2868。** Apple 2026 年的规范改了分档：必需的是
「iPhone with Dynamic Island (**medium** display)」，也就是 iPhone 18 Pro /
17 Pro / 16 Pro 这一档，接受 1179×2556 与 **1206×2622**。
1320×2868 属于「Dynamic Island (large display)」，那是可选档。

    iPhone with Dynamic Island (large)   iPhone Air / 18 Pro Max / 17 Pro Max …
                                        1260×2736 · 1290×2796 · 1320×2868
    iPhone with Dynamic Island (medium)  iPhone 18 Pro / 17 Pro / 16 Pro / 15 Pro
                                        1179×2556 · **1206×2622**   ← 必需
    iPhone with Face ID (large)          1284×2778 · 1242×2688（没提供上面那档时才用）

所以默认出 1206×2622，另外顺带出一套 1320×2868 备用。所有排版常量按画布宽
等比缩放，两套是同一份设计，不是把大图缩下来的。

三条硬要求：精确像素、RGB 不带 alpha、单张 ≤ 8 MB。

用法：

    python3 compose.py            # 中英各 5 张 × 2 个尺寸
    python3 compose.py --lang en  # 只出英文
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# 设计稿基准宽度：所有常量按这个宽度写，渲染时按目标宽等比缩放。
BASE_W = 1320

# 中文：Hiragino Sans GB（W6 粗 / W3 细）。英文：Helvetica Neue，别用中文字体拼英文，
# 字距与字重都不对，细笔画会发虚。
FONT_ZH = "/System/Library/Fonts/Hiragino Sans GB.ttc"
FONT_EN = "/System/Library/Fonts/HelveticaNeue.ttc"

INK = (16, 36, 31)
INK_SUB = (84, 102, 96)

ASSETS = Path(__file__).resolve().parent.parent / "assets"

TARGETS = [
    (1206, 2622, "1206x2622"),   # Dynamic Island (medium) —— 必需
    (1320, 2868, "1320x2868"),   # Dynamic Island (large) —— 可选
]

# (源文件, 输出名, 标题两行, 副标题)
#
# 只放 5 张：计划页在内容超过一屏时会被浮动标签栏盖住一段（可滚开，但商品图不取这种中间态）。
ZH_PAGES = [
    ("1-今日.png", "01-今日", ("今天练什么", "已经排好了"), "按目标、器材、时间自动排课"),
    ("2-训练中.png", "02-训练中", ("跟着做就行", "不用记组数"), "首组讲要领，之后只报数"),
    ("4-动作库.png", "03-动作库", ("每个动作", "都有要领"), "58 个动作，配图示与降阶"),
    ("5-总结.png", "04-总结", ("完成了多少", "一眼看清"), "完成率、降阶、跳过分开记"),
    ("6-记录.png", "05-记录", ("练过的", "都算数"), "每周有效组、训练天、连续天数"),
]

EN_PAGES = [
    ("1-今日.png", "01-today", ("Know what", "to do today"), "Plans built from your goal, gear and time"),
    ("2-训练中.png", "02-training", ("Just follow", "along"), "Form cues on set one, then it just counts"),
    ("4-动作库.png", "03-library", ("Every move", "has its cues"), "58 exercises with art and easier versions"),
    ("5-总结.png", "04-summary", ("See exactly", "what you did"), "Completion, regressions and skips, counted apart"),
    ("6-记录.png", "05-history", ("All your work", "adds up"), "Effective sets, training days, streaks"),
]

PROFILES = {
    "zh": {"pages": ZH_PAGES, "bold": 2, "reg": 0, "tracking": 3, "dir": "marketing"},
    "en": {"pages": EN_PAGES, "bold": 1, "reg": 0, "tracking": 0, "dir": "marketing-en"},
}


def background(w: int, h: int, s: float) -> Image.Image:
    y = np.linspace(0, 1, h)[:, None, None]
    top = np.array([226, 240, 234], dtype=np.float32)
    bottom = np.array([243, 244, 246], dtype=np.float32)
    img = np.repeat(top * (1 - y) + bottom * y, w, axis=1)

    xs = np.arange(w)[None, :]
    ys = np.arange(h)[:, None]
    dist = np.sqrt((xs - w / 2) ** 2 + (ys - 240 * s) ** 2)
    glow = np.clip(1 - dist / (900 * s), 0, 1) ** 2 * 0.14
    img = img * (1 - glow[..., None]) + np.array([14, 124, 102]) * glow[..., None]
    return Image.fromarray(img.clip(0, 255).astype(np.uint8), "RGB")


def fit_font(path: str, index: int, size: int, text: str, max_w: float, tracking: float) -> int:
    """英文比中文长得多，标题放不下就缩字号——宁可小一点，不要溢出画布。"""
    while size > 24:
        font = ImageFont.truetype(path, size, index=index)
        width = sum(font.getlength(ch) for ch in text) + tracking * max(0, len(text) - 1)
        if width <= max_w:
            return size
        size -= 4
    return size


def draw_tracked(draw, text, font, center_x, top, fill, tracking):
    """PIL 没有字距，逐字画。中文标题加一点字距会松快很多，英文保持 0。"""
    widths = [font.getlength(ch) for ch in text]
    total = sum(widths) + tracking * (len(text) - 1)
    x = center_x - total / 2
    for ch, cw in zip(text, widths):
        draw.text((x, top), ch, font=font, fill=fill)
        x += cw + tracking


def compose(src: Path, out: Path, headline, subline, w: int, h: int, profile) -> Path:
    s = w / BASE_W
    font_path = FONT_EN if profile is PROFILES["en"] else FONT_ZH
    tracking = round(profile["tracking"] * s)

    card_w = round(1120 * s)
    card_top = round(520 * s)
    radius = round(52 * s)
    head_top = round(136 * s)
    sub_gap = round(34 * s)
    max_text_w = w * 0.86

    shot = Image.open(src).convert("RGB")
    card_h = round(shot.height * card_w / shot.width)
    shot = shot.resize((card_w, card_h), Image.LANCZOS)

    # 先圆角再裁底：反过来的话圆角落在裁切边上，画布最底下会抠出两个豁口。
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, shot.width - 1, shot.height - 1], radius=radius, fill=255
    )
    card = Image.new("RGBA", shot.size, (0, 0, 0, 0))
    card.paste(shot, (0, 0))
    card.putalpha(mask)
    card = card.crop((0, 0, card_w, min(card_h, h - card_top)))

    canvas = background(w, h, s).convert("RGBA")
    card_x = w // 2 - card_w // 2

    pad = round(120 * s)
    shadow = Image.new("RGBA", (card_w + pad * 2, card.height + pad * 2), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [pad, pad, pad + card_w, pad + card.height], radius=radius, fill=(12, 34, 28, 64)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(round(34 * s)))
    canvas.alpha_composite(shadow, (card_x - pad, card_top - pad + round(14 * s)))
    canvas.alpha_composite(card, (card_x, card_top))

    draw = ImageDraw.Draw(canvas)
    head_size = max(
        fit_font(font_path, profile["bold"], round(104 * s), line, max_text_w, tracking)
        for line in headline
    )
    sub_size = fit_font(font_path, profile["reg"], round(44 * s), subline, max_text_w, 0)
    head_font = ImageFont.truetype(font_path, head_size, index=profile["bold"])
    sub_font = ImageFont.truetype(font_path, sub_size, index=profile["reg"])
    head_step = round(head_size * 1.2)

    y = head_top
    for line in headline:
        draw_tracked(draw, line, head_font, w // 2, y, INK, tracking=tracking)
        y += head_step
    draw_tracked(draw, subline, sub_font, w // 2, y + sub_gap, INK_SUB, tracking=0)

    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(out, "PNG", optimize=True)
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--lang", choices=["zh", "en", "all"], default="all")
    args = parser.parse_args()

    langs = ["zh", "en"] if args.lang == "all" else [args.lang]
    for lang in langs:
        profile = PROFILES[lang]
        for w, h, tag in TARGETS:
            out_dir = ASSETS / profile["dir"] / tag
            for src_name, out_name, head, sub in profile["pages"]:
                src = ASSETS / lang / src_name
                if not src.exists():
                    print("缺", src)
                    continue
                p = compose(src, out_dir / f"{out_name}.png", head, sub, w, h, profile)
                im = Image.open(p)
                print(f"{lang}/{tag:<10} {p.name:<16} {im.size} {im.mode} {p.stat().st_size / 1048576:.2f} MB")
    print("->", ASSETS)


if __name__ == "__main__":
    main()
