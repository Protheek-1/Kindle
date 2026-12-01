from PIL import Image, ImageDraw, ImageFont

ROWS = [
    " .\\|/   ", # Row 0 (Alpha ~0.1): Tall connected grass blades (' ', '.', '\', '|', '/')
    " .oO0@&%",  # Row 1 (Alpha ~0.3): Tree leaves
    " .:|/=#H",  # Row 2 (Alpha ~0.5): Wood & Stone
    " .^*()&@",  # Row 3 (Alpha ~0.7): Campfire & Glowing Wisps
    " |-/\\+X#", # Row 4 (Edge Override): Shape-following strokes
]

W, H = 6, 9
img = Image.new("L", (W * 8, H * len(ROWS)), 0)
draw = ImageDraw.Draw(img)
font = ImageFont.load_default()

for r, chars in enumerate(ROWS):
    for c, ch in enumerate(chars):
        draw.text((c * W + 1, r * H - 1), ch, fill=255, font=font)

img.save("font_atlas.png")
