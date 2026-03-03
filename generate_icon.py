"""Generate a Sudoku app icon (1024x1024 PNG)."""
from PIL import Image, ImageDraw, ImageFont
import os

SIZE = 1024
PADDING = 80
GRID_SIZE = SIZE - 2 * PADDING
CELL = GRID_SIZE // 9

# Colors
BG_COLOR = (33, 150, 243)       # Material Blue 500
GRID_BG = (255, 255, 255)       # White
LINE_COLOR = (13, 71, 161)      # Dark Blue 900
THIN_LINE = (100, 181, 246)     # Light Blue 300
NUMBER_COLOR = (13, 71, 161)    # Dark Blue 900
HIGHLIGHT_BG = (227, 242, 253)  # Blue 50

# A partial Sudoku board (0 = empty)
numbers = [
    [5, 3, 0, 0, 7, 0, 0, 0, 0],
    [6, 0, 0, 1, 9, 5, 0, 0, 0],
    [0, 9, 8, 0, 0, 0, 0, 6, 0],
    [8, 0, 0, 0, 6, 0, 0, 0, 3],
    [4, 0, 0, 8, 0, 3, 0, 0, 1],
    [7, 0, 0, 0, 2, 0, 0, 0, 6],
    [0, 6, 0, 0, 0, 0, 2, 8, 0],
    [0, 0, 0, 4, 1, 9, 0, 0, 5],
    [0, 0, 0, 0, 8, 0, 0, 7, 9],
]

img = Image.new("RGBA", (SIZE, SIZE), BG_COLOR)
draw = ImageDraw.Draw(img)

# Rounded rectangle background for the grid
r = 24
x0, y0 = PADDING - 12, PADDING - 12
x1, y1 = PADDING + GRID_SIZE + 12, PADDING + GRID_SIZE + 12
draw.rounded_rectangle([x0, y0, x1, y1], radius=r, fill=GRID_BG)

# Draw cell backgrounds for filled cells (subtle highlight)
for row in range(9):
    for col in range(9):
        if numbers[row][col] != 0:
            cx = PADDING + col * CELL
            cy = PADDING + row * CELL
            draw.rectangle([cx + 1, cy + 1, cx + CELL - 1, cy + CELL - 1], fill=HIGHLIGHT_BG)

# Draw thin grid lines
thin_w = 2
for i in range(1, 9):
    if i % 3 == 0:
        continue
    # Vertical
    x = PADDING + i * CELL
    draw.line([(x, PADDING), (x, PADDING + GRID_SIZE)], fill=THIN_LINE, width=thin_w)
    # Horizontal
    y = PADDING + i * CELL
    draw.line([(PADDING, y), (PADDING + GRID_SIZE, y)], fill=THIN_LINE, width=thin_w)

# Draw thick box lines (3x3)
thick_w = 6
for i in range(0, 10, 3):
    x = PADDING + i * CELL
    draw.line([(x, PADDING), (x, PADDING + GRID_SIZE)], fill=LINE_COLOR, width=thick_w)
    y = PADDING + i * CELL
    draw.line([(PADDING, y), (PADDING + GRID_SIZE, y)], fill=LINE_COLOR, width=thick_w)

# Draw outer border
draw.rounded_rectangle([x0, y0, x1, y1], radius=r, outline=LINE_COLOR, width=6)

# Try to use a good font, fall back to default
font_size = CELL - 16
font = None
font_paths = [
    "C:/Windows/Fonts/arialbd.ttf",
    "C:/Windows/Fonts/arial.ttf",
    "C:/Windows/Fonts/segoeui.ttf",
    "C:/Windows/Fonts/calibri.ttf",
]
for fp in font_paths:
    if os.path.exists(fp):
        font = ImageFont.truetype(fp, font_size)
        break
if font is None:
    font = ImageFont.load_default()

# Draw numbers
for row in range(9):
    for col in range(9):
        n = numbers[row][col]
        if n == 0:
            continue
        text = str(n)
        cx = PADDING + col * CELL + CELL // 2
        cy = PADDING + row * CELL + CELL // 2
        bbox = draw.textbbox((0, 0), text, font=font)
        tw = bbox[2] - bbox[0]
        th = bbox[3] - bbox[1]
        tx = cx - tw // 2
        ty = cy - th // 2 - (bbox[1])  # Adjust for font ascent
        draw.text((tx, ty), text, fill=NUMBER_COLOR, font=font)

out_path = os.path.join(os.path.dirname(__file__), "assets", "icon", "sudoku_icon.png")
img.save(out_path, "PNG")
print(f"Icon saved to {out_path}")
print(f"Size: {img.size}")
