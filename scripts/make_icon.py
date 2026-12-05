import os
import sys

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4
OUT = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "SitUp",
    "Resources",
    "Assets.xcassets",
    "AppIcon.appiconset",
    "AppIcon.png",
)

TOP = (16, 158, 146)
BOTTOM = (11, 96, 90)
WHITE = (255, 255, 255, 255)
TEAL = (11, 96, 90, 255)


def vertical_gradient(width: int, height: int) -> Image.Image:
    column = Image.new("RGB", (1, height))
    for y in range(height):
        t = y / max(height - 1, 1)
        column.putpixel(
            (
                0,
                y,
            ),
            (
                round(TOP[0] + (BOTTOM[0] - TOP[0]) * t),
                round(TOP[1] + (BOTTOM[1] - TOP[1]) * t),
                round(TOP[2] + (BOTTOM[2] - TOP[2]) * t),
            ),
        )
    return column.resize((width, height), Image.BILINEAR)


def draw_icon() -> Image.Image:
    w = SIZE * SCALE
    image = vertical_gradient(w, w).convert("RGBA")
    draw = ImageDraw.Draw(image)

    def box(coords):
        return [int(v * SCALE) for v in coords]

    # 椅背
    draw.rounded_rectangle(box((200, 268, 296, 596)), radius=int(44 * SCALE), fill=WHITE)
    # 坐垫
    draw.rounded_rectangle(box((200, 560, 620, 656)), radius=int(46 * SCALE), fill=WHITE)
    # 椅腿
    draw.rounded_rectangle(box((252, 656, 316, 830)), radius=int(30 * SCALE), fill=WHITE)
    draw.rounded_rectangle(box((512, 656, 576, 830)), radius=int(30 * SCALE), fill=WHITE)

    # 时钟：白色圆盘 + 表盘内圈 + 指针
    center = (790, 756)
    radius = 140
    draw.ellipse(
        box((center[0] - radius, center[1] - radius, center[0] + radius, center[1] + radius)),
        fill=WHITE,
    )
    inner = radius - 30
    draw.ellipse(
        box((center[0] - inner, center[1] - inner, center[0] + inner, center[1] + inner)),
        outline=TEAL,
        width=int(22 * SCALE),
    )
    hand_width = int(24 * SCALE)
    draw.line(
        box((center[0], center[1], center[0], center[1] - 84)),
        fill=TEAL,
        width=hand_width,
    )
    draw.line(
        box((center[0], center[1], center[0] + 74, center[1] + 16)),
        fill=TEAL,
        width=hand_width,
    )
    for point in (
        (center[0], center[1] - 84),
        (center[0] + 74, center[1] + 16),
    ):
        draw.ellipse(
            box((point[0] - 12, point[1] - 12, point[0] + 12, point[1] + 12)),
            fill=TEAL,
        )
    draw.ellipse(
        box((center[0] - 30, center[1] - 30, center[0] + 30, center[1] + 30)),
        fill=TEAL,
    )

    return image.resize((SIZE, SIZE), Image.LANCZOS)


def main() -> int:
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    draw_icon().convert("RGB").save(OUT, "PNG", optimize=True)
    print(f"wrote {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
