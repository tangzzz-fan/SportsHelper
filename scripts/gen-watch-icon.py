#!/usr/bin/env python3
"""从 iOS 的 1024 图标派生出 Watch 版 1024 图标。

Watch 的图标由系统裁成圆形，而 iOS 版把对勾与星角铺到了画布边缘
（最远半径 520 > 512），直接用会在左右两侧被切掉。

这里做三件事：
1. 用归一化卷积把白色图形从背景里抹掉，还原出一张干净的全幅渐变底
   （背景是低频渐变，重度模糊足够，不会留下可见色块）；
2. 把图形遮罩重新居中并按「最远半径 = 0.80 × 512」缩放，留出圆形安全区；
3. 以白色重新合成，输出不透明 RGB（App Store 不接受带 alpha 的图标）。

输入与输出都是 1024×1024，可重复执行。
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "DongKe/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
OUT_DIR = ROOT / "DongKeWatch/Resources/Assets.xcassets/AppIcon.appiconset"
OUT = OUT_DIR / "AppIcon-1024.png"

SIZE = 1024
SAFE_RATIO = 0.80


def background(image: Image.Image, glyph: np.ndarray) -> Image.Image:
    """归一化卷积：只用非图形像素估计背景，图形区域由邻域插值补上。"""
    arr = np.asarray(image, dtype=np.float64)
    weight = (~glyph).astype(np.float64) * 255.0
    weight_img = Image.fromarray(weight.astype(np.uint8), mode="L")
    blur_w = np.asarray(weight_img.filter(ImageFilter.GaussianBlur(80)), dtype=np.float64)
    blur_w = np.maximum(blur_w, 1e-6)

    channels = []
    for c in range(3):
        premult = arr[:, :, c] * (weight / 255.0)
        blur_c = np.asarray(
            Image.fromarray(np.clip(premult, 0, 255).astype(np.uint8), mode="L")
            .filter(ImageFilter.GaussianBlur(80)),
            dtype=np.float64,
        )
        channels.append(np.clip(blur_c * 255.0 / blur_w, 0, 255))

    return Image.fromarray(np.dstack(channels).astype(np.uint8), mode="RGB")


def main() -> None:
    src = Image.open(SRC).convert("RGB")
    arr = np.asarray(src)
    glyph = arr.min(axis=2) >= 225

    ys, xs = np.nonzero(glyph)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    glyph_img = Image.fromarray((glyph * 255).astype(np.uint8), mode="L").crop(box)

    cx, cy = SIZE / 2, SIZE / 2
    radius = np.hypot(xs - cx, ys - cy).max()
    scale = SAFE_RATIO * cx / radius
    w, h = (int(round(glyph_img.width * scale)), int(round(glyph_img.height * scale)))
    glyph_img = glyph_img.resize((w, h), Image.LANCZOS)

    canvas = Image.new("L", (SIZE, SIZE), 0)
    canvas.paste(glyph_img, (int(round(cx - w / 2)), int(round(cy - h / 2))))

    out = background(src, glyph).convert("RGB")
    out.paste((255, 255, 255), mask=canvas)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out.save(OUT, "PNG")
    print(f"{OUT.relative_to(ROOT)}  {out.size[0]}×{out.size[1]} {out.mode}  缩放 {scale:.3f}")


if __name__ == "__main__":
    main()
