"""Extract reusable pixel-art sprites from the supplied forest reference sheet."""

from __future__ import annotations

from pathlib import Path
import random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "reference" / "forest_sprite_reference.png"
OUT = ROOT / "assets" / "images" / "forest"
BACKGROUND = (189, 198, 193)

# Coordinates are bounds around individual sprites in the supplied 1800x1200 sheet.
CROPS = {
    "pine_large": (65, 70, 302, 324),
    "pine_medium": (300, 105, 500, 324),
    "pine_small": (500, 180, 648, 324),
    "pine_bright_large": (675, 55, 886, 324),
    "pine_bright_medium": (890, 115, 1058, 324),
    "pine_bright_small": (1055, 195, 1174, 324),
    "lime_tree_large": (1195, 70, 1398, 324),
    "lime_tree_medium": (1405, 108, 1597, 324),
    "lime_tree_small": (1595, 155, 1765, 324),
    "oak_dark_large": (65, 325, 302, 590),
    "oak_dark_medium": (302, 355, 498, 590),
    "oak_dark_small": (495, 420, 652, 590),
    "oak_light_large": (660, 320, 880, 590),
    "oak_light_medium": (880, 370, 1058, 590),
    "oak_light_small": (1055, 445, 1170, 590),
    "rock_0": (1210, 360, 1395, 590),
    "rock_1": (1400, 405, 1538, 590),
    "rock_2": (1555, 445, 1680, 590),
    "rock_3": (1675, 485, 1765, 590),
    "stump_0": (68, 588, 168, 694),
    "stump_1": (180, 590, 255, 690),
    "stump_2": (300, 590, 425, 695),
    "stump_3": (438, 585, 575, 705),
    "log_0": (67, 660, 325, 792),
    "log_1": (330, 656, 440, 790),
    "log_2": (455, 675, 586, 785),
    "bush_0": (615, 610, 725, 720),
    "bush_1": (730, 625, 823, 715),
    "bush_2": (835, 640, 910, 715),
    "bush_3": (915, 590, 1022, 720),
    "bush_4": (1025, 610, 1122, 718),
    "bush_5": (1190, 607, 1300, 720),
    "bush_6": (1305, 620, 1403, 718),
    "bush_7": (1440, 605, 1555, 720),
    "bush_8": (1555, 630, 1660, 718),
    "bush_9": (1660, 650, 1755, 718),
    "mushroom_0": (1195, 910, 1305, 1010),
    "mushroom_1": (1295, 915, 1415, 1010),
    "mushroom_2": (1415, 920, 1505, 1010),
    "flower_0": (1575, 920, 1655, 1005),
    "flower_1": (1640, 935, 1702, 1005),
    "flower_2": (1685, 938, 1745, 1008),
    "reed_0": (1500, 1010, 1590, 1140),
    "reed_1": (1570, 1005, 1670, 1145),
    "reed_2": (1650, 1002, 1755, 1145),
    "ancient_grove_0": (68, 785, 408, 1145),
    "ancient_grove_1": (420, 885, 668, 1105),
    "ancient_grove_2": (670, 900, 875, 1138),
    "ancient_grove_3": (885, 955, 1045, 1138),
}

PALETTES = {
    1: ((81, 125, 84), (105, 145, 89), (143, 119, 83), (91, 75, 58)),
    2: ((93, 151, 95), (126, 174, 103), (165, 137, 94), (112, 84, 60)),
    3: ((119, 119, 80), (153, 139, 83), (157, 119, 78), (91, 69, 53)),
    4: ((58, 93, 99), (80, 122, 121), (108, 111, 146), (58, 66, 88)),
}

TREE_VARIANTS = {
    1: (("pine_small", "pine_medium", "pine_large"), ("pine_bright_small", "pine_bright_medium", "pine_bright_large")),
    2: (("oak_dark_small", "oak_dark_medium", "oak_dark_large"), ("lime_tree_small", "lime_tree_medium", "lime_tree_large")),
    3: (("oak_light_small", "oak_light_medium", "oak_light_large"), ("oak_dark_small", "oak_dark_medium", "oak_dark_large")),
    4: (("pine_bright_small", "pine_bright_medium", "pine_bright_large"), ("lime_tree_small", "lime_tree_medium", "lime_tree_large")),
}
TREE_SIZES = {"small": (18, 24), "medium": (26, 32), "large": (34, 40)}

TARGET_SIZES = {
    **{f"rock_{i}": size for i, size in enumerate(((28, 28), (24, 24), (20, 20), (16, 16)))},
    **{f"stump_{i}": (20, 22) for i in range(4)},
    "log_0": (34, 18), "log_1": (20, 24), "log_2": (26, 18),
    **{f"bush_{i}": (26, 24) for i in range(10)},
    **{f"mushroom_{i}": (20, 18) for i in range(3)},
    **{f"flower_{i}": (16, 16) for i in range(3)},
    **{f"reed_{i}": (20, 26) for i in range(3)},
    **{f"ancient_grove_{i}": (56, 56) for i in range(4)},
}


def extract(sheet: Image.Image, box) -> Image.Image:
    crop = sheet.crop(box).convert("RGBA")
    pixels = crop.load()
    for y in range(crop.height):
        for x in range(crop.width):
            r, g, b, _ = pixels[x, y]
            distance = max(abs(r - BACKGROUND[0]), abs(g - BACKGROUND[1]), abs(b - BACKGROUND[2]))
            if distance <= 8:
                pixels[x, y] = (r, g, b, 0)
            elif distance < 30:
                opacity = (distance - 8) / 22
                clean = tuple(
                    max(0, min(255, round((value - background * (1 - opacity)) / opacity)))
                    for value, background in zip((r, g, b), BACKGROUND)
                )
                pixels[x, y] = (*clean, round(opacity * 255))
    bounds = crop.getchannel("A").getbbox()
    if bounds:
        crop = crop.crop(bounds)
    return crop


def save_tile(name, image):
    image.save(OUT / f"{name}.png", optimize=True)


def fit_sprite(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Downsample cleanly to the sprite's logical map footprint."""
    target_width, target_height = size
    image = image.convert("RGBA")
    image.thumbnail(size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    x = (target_width - image.width) // 2
    y = target_height - image.height
    canvas.alpha_composite(image, (x, y))
    return canvas


def sprite_tile(chapter: int, kind: str, variant: int) -> Image.Image:
    grass, highlight, path, edge = PALETTES[chapter]
    rng = random.Random(chapter * 1009 + variant * 97 + (0 if kind == "grass" else 5000))
    base = grass if kind == "grass" else path
    tile = Image.new("RGB", (16, 16), base)
    draw = ImageDraw.Draw(tile)

    if kind == "grass":
        light = tuple(min(255, c + 20) for c in grass)
        shade = tuple(max(0, c - 20) for c in grass)
        # Small grouped pixels read as blades and ground cover at game scale.
        for _ in range(18):
            x, y = rng.randint(2, 13), rng.randint(2, 13)
            tone = rng.choice((highlight, light, shade))
            draw.point((x, y), fill=tone)
            draw.point((max(1, x - 1), y), fill=tone)
            if rng.random() < 0.7:
                draw.point((x, min(14, y + 1)), fill=tone)
        for _ in range(3):
            x, y = rng.randint(3, 12), rng.randint(3, 12)
            draw.point((x, y), fill=edge)
    else:
        # Gravel and packed-earth flecks stay away from tile edges so adjacent
        # tiles join cleanly when the path bends or widens.
        pale = (190, 163, 123) if chapter != 4 else (139, 142, 166)
        dark = tuple(max(0, c - 19) for c in path)
        for _ in range(21):
            x, y = rng.randint(2, 13), rng.randint(2, 13)
            tone = rng.choice((pale, pale, dark, edge))
            draw.point((x, y), fill=tone)
            if rng.random() < 0.25:
                draw.point((min(14, x + 1), y), fill=tone)
    return tile


def path_autotile(chapter: int, mask: int, variant: int) -> Image.Image:
    """Transparent dirt path tile with cardinal links and a soft pixel edge."""
    road = sprite_tile(chapter, "path", mask * 2 + variant).convert("RGBA")
    shape = Image.new("L", (16, 16), 0)
    draw = ImageDraw.Draw(shape)
    north, east, south, west = (bool(mask & bit) for bit in (1, 2, 4, 8))
    left, top = (0 if west else 3), (0 if north else 3)
    right, bottom = (15 if east else 12), (15 if south else 12)
    draw.rounded_rectangle((left, top, right, bottom), radius=4, fill=255)
    links = []
    if north:
        links.append((3, 0, 12, 8))
    if east:
        links.append((8, 3, 15, 12))
    if south:
        links.append((3, 8, 12, 15))
    if west:
        links.append((0, 3, 8, 12))
    for box in links:
        draw.rectangle(box, fill=255)

    rng = random.Random(chapter * 1009 + mask * 31 + variant * 7)
    result = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    road_pixels, mask_pixels, result_pixels = road.load(), shape.load(), result.load()
    for y in range(16):
        for x in range(16):
            if mask_pixels[x, y]:
                result_pixels[x, y] = road_pixels[x, y]
                continue
            edge_neighbor = any(
                0 <= nx < 16 and 0 <= ny < 16 and mask_pixels[nx, ny]
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            )
            if edge_neighbor and rng.random() < 0.30:
                r, g, b, _ = road_pixels[x, y]
                result_pixels[x, y] = (r, g, b, 150)
    return result


def lake_water_tile(chapter: int, variant: int) -> Image.Image:
    """Seamless square water texture tile; shore shapes are separate overlays."""
    palettes = {
        1: ((63, 139, 153), (117, 181, 177), (45, 107, 129)),
        2: ((56, 129, 150), (116, 183, 179), (42, 99, 125)),
        3: ((61, 127, 151), (137, 180, 159), (43, 96, 123)),
        4: ((55, 116, 151), (129, 174, 185), (39, 86, 123)),
    }
    base, glint, shadow = palettes[chapter]
    image = Image.new("RGB", (16, 16), base)
    draw = ImageDraw.Draw(image)
    rng = random.Random(chapter * 701 + variant * 109)
    # Keep the border quiet so repeated square tiles do not show seams.
    for _ in range(7):
        x, y = rng.randint(2, 11), rng.randint(2, 13)
        length = rng.randint(2, 5)
        color = rng.choice((glint, glint, shadow))
        draw.line((x, y, min(13, x + length), y), fill=color, width=1)
        if rng.random() < 0.45:
            draw.point((x + 1, y - 1), fill=glint)
    return image


def lake_shore_tile(chapter: int, side: str) -> Image.Image:
    grass, grass_light, dirt, edge = PALETTES[chapter]
    image = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    p = image.load()
    for y in range(16):
        for x in range(16):
            if side == "n":
                depth = 5 - y
            elif side == "s":
                depth = y - 10
            elif side == "w":
                depth = 5 - x
            elif side == "e":
                depth = x - 10
            elif side == "nw":
                depth = 10 - x - y
            elif side == "ne":
                depth = 10 - (15 - x) - y
            elif side == "sw":
                depth = 10 - x - (15 - y)
            else:
                depth = 10 - (15 - x) - (15 - y)
            if depth < 0:
                continue
            if depth == 0:
                color = edge
            elif depth <= 2:
                color = dirt if (x + y) % 3 else edge
            else:
                color = grass_light if (x * 3 + y * 7 + chapter) % 11 == 0 else grass
                if depth > 4 and (x * 5 + y * 3 + chapter) % 19 == 0:
                    color = grass_light
            p[x, y] = (*color, 255)
    return image


def generated_lantern() -> Image.Image:
    image = Image.new("RGBA", (16, 28), (0, 0, 0, 0))
    p = image.load()
    for x in range(7, 9):
        for y in range(1, 11): p[x, y] = (90, 64, 43, 255)
    for x in range(3, 13):
        for y in range(9, 23): p[x, y] = (197, 132, 64, 255)
    for x in range(5, 11):
        for y in range(11, 21): p[x, y] = (255, 211, 112, 255)
    for x in range(7, 9):
        for y in range(12, 19): p[x, y] = (255, 240, 176, 255)
    return image


def chapter_gate_tile(chapter: int, is_open: bool) -> Image.Image:
    """Mystical pixel-art chapter portal, sealed or awakened."""
    portal_colors = {
        1: ((42, 89, 103), (104, 205, 196), (223, 244, 197)),
        2: ((53, 72, 117), (128, 169, 225), (229, 229, 255)),
        3: ((79, 66, 111), (181, 143, 221), (250, 222, 255)),
        4: ((57, 72, 116), (135, 191, 225), (231, 244, 255)),
    }
    dark, glow, light = portal_colors[chapter]
    stone = (91, 91, 75) if chapter != 4 else (75, 80, 103)
    stone_light = (146, 135, 103) if chapter != 4 else (126, 135, 164)
    image = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    if is_open:
        draw.ellipse((3, 4, 45, 55), fill=(*glow, 65))

    # Basalt arch and its block seams.
    draw.pieslice((4, 2, 44, 48), 180, 360, fill=stone)
    draw.rectangle((4, 25, 44, 54), fill=stone)
    draw.rounded_rectangle((8, 5, 40, 53), radius=15, fill=stone_light)
    draw.pieslice((10, 7, 38, 48), 180, 360, fill=dark if not is_open else glow)
    draw.rectangle((10, 28, 38, 51), fill=dark if not is_open else glow)

    if is_open:
        draw.arc((13, 11, 35, 43), 190, 350, fill=light, width=2)
        draw.line((16, 34, 21, 25, 25, 36, 31, 20), fill=light, width=2)
        draw.point((18, 16), fill=light)
        draw.point((32, 29), fill=light)
        draw.point((27, 43), fill=light)
    else:
        draw.arc((14, 12, 34, 43), 200, 340, fill=(*glow, 255), width=2)
        draw.ellipse((20, 26, 28, 34), outline=stone_light, width=2)
        draw.rectangle((19, 32, 29, 39), fill=stone_light)
        draw.point((24, 35), fill=dark)

    # Carved stone joints and a small moonstone crest.
    draw.line((7, 17, 11, 17), fill=stone_light, width=2)
    draw.line((37, 17, 41, 17), fill=stone_light, width=2)
    draw.rectangle((5, 31, 9, 36), fill=stone_light)
    draw.rectangle((39, 31, 43, 36), fill=stone_light)
    draw.polygon(((19, 5), (24, 0), (29, 5), (24, 10)), fill=light)
    draw.point((24, 4), fill=glow)
    draw.rectangle((7, 51, 41, 58), fill=(65, 55, 43, 255))
    draw.rectangle((10, 52, 38, 55), fill=stone_light)
    draw.line((4, 58, 44, 58), fill=(54, 47, 38, 255), width=2)
    return image


def recolor_flower(source: Image.Image, color) -> Image.Image:
    image = source.copy()
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, alpha = pixels[x, y]
            if alpha and min(r, g, b) > 155:
                pixels[x, y] = (*color, alpha)
    return image


def generated_leaf() -> Image.Image:
    image = Image.new("RGBA", (10, 8), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.polygon(((1, 3), (4, 0), (9, 2), (7, 6), (3, 7)), fill=(197, 129, 57, 255))
    draw.line(((2, 5), (7, 2)), fill=(236, 184, 79, 255), width=1)
    return image


def generated_hero() -> Image.Image:
    """Small pixel-art forest hero, drawn locally with the game's palette."""
    image = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    # Soft ground shadow and boots.
    draw.ellipse((3, 27, 20, 30), fill=(27, 48, 38, 105))
    draw.rectangle((6, 25, 10, 29), fill=(83, 51, 38, 255))
    draw.rectangle((14, 25, 18, 29), fill=(83, 51, 38, 255))
    draw.point((7, 28), fill=(179, 125, 69, 255))
    draw.point((15, 28), fill=(179, 125, 69, 255))

    # Green cape and tunic, with deliberately stepped pixel edges.
    draw.polygon(((5, 13), (8, 11), (16, 11), (19, 14), (20, 24),
                  (17, 27), (6, 27), (3, 24)), fill=(39, 105, 73, 255))
    draw.polygon(((7, 15), (9, 13), (15, 13), (17, 16), (17, 23),
                  (15, 25), (8, 25), (6, 23)), fill=(67, 151, 94, 255))
    draw.rectangle((9, 17, 14, 19), fill=(91, 173, 102, 255))
    draw.rectangle((10, 20, 13, 22), fill=(47, 117, 78, 255))

    # Hood framing a warm face, facing the viewer/down-screen.
    draw.polygon(((4, 12), (6, 6), (10, 3), (15, 3), (19, 7),
                  (20, 13), (17, 17), (6, 17)), fill=(34, 91, 66, 255))
    draw.polygon(((7, 8), (10, 5), (15, 5), (17, 8), (17, 13),
                  (15, 15), (8, 15), (6, 12)), fill=(221, 170, 117, 255))
    draw.rectangle((8, 9, 9, 10), fill=(48, 54, 43, 255))
    draw.rectangle((14, 9, 15, 10), fill=(48, 54, 43, 255))
    draw.point((11, 12), fill=(174, 93, 74, 255))
    draw.point((12, 12), fill=(174, 93, 74, 255))

    # Hood highlight, gold hero emblem, and a short trailing scarf.
    draw.line((8, 6, 11, 4), fill=(103, 178, 107, 255), width=1)
    draw.polygon(((10, 18), (12, 16), (14, 18), (12, 21)),
                 fill=(242, 204, 104, 255))
    draw.point((12, 18), fill=(255, 238, 167, 255))
    draw.polygon(((18, 14), (22, 16), (20, 19), (17, 17)),
                 fill=(171, 66, 74, 255))
    draw.point((19, 15), fill=(235, 127, 105, 255))
    return image


def generated_mage() -> Image.Image:
    """Chapter guide in a small, crisp pixel-art wizard outfit."""
    image = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.ellipse((4, 27, 20, 30), fill=(27, 40, 51, 105))

    # Wand with a tiny moon crystal.
    draw.line((20, 12, 20, 28), fill=(119, 78, 48, 255), width=2)
    draw.polygon(((18, 9), (20, 5), (22, 9), (20, 12)), fill=(238, 209, 123, 255))
    draw.point((20, 8), fill=(255, 246, 192, 255))

    # Robe, sleeves, belt, and boots.
    draw.polygon(((6, 15), (9, 12), (15, 12), (18, 15), (20, 25),
                  (17, 28), (6, 28), (3, 25)), fill=(58, 61, 111, 255))
    draw.polygon(((8, 16), (10, 14), (14, 14), (16, 17), (16, 25),
                  (8, 25), (6, 18)), fill=(98, 93, 157, 255))
    draw.rectangle((8, 24, 11, 29), fill=(61, 46, 43, 255))
    draw.rectangle((13, 24, 17, 29), fill=(61, 46, 43, 255))
    draw.rectangle((10, 19, 14, 20), fill=(220, 183, 93, 255))
    draw.polygon(((11, 16), (13, 14), (15, 16), (13, 19)), fill=(255, 226, 137, 255))

    # Beard, face, and broad pointed hat.
    draw.polygon(((7, 9), (9, 6), (15, 6), (17, 10), (16, 15),
                  (13, 18), (9, 16)), fill=(205, 164, 113, 255))
    draw.rectangle((9, 9, 10, 10), fill=(45, 42, 48, 255))
    draw.rectangle((14, 9, 15, 10), fill=(45, 42, 48, 255))
    draw.polygon(((8, 12), (16, 12), (15, 17), (12, 20), (9, 17)),
                 fill=(225, 224, 211, 255))
    draw.polygon(((2, 8), (8, 6), (11, 0), (15, 6), (22, 8), (20, 11), (4, 11)),
                 fill=(61, 57, 112, 255))
    draw.line((11, 2, 14, 6, 18, 7), fill=(139, 131, 193, 255), width=1)
    draw.polygon(((10, 7), (12, 5), (14, 7), (12, 9)), fill=(242, 210, 122, 255))
    return image


def main():
    if not SOURCE.exists():
        raise SystemExit(f"Não encontrei a imagem de referência: {SOURCE}")
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.png"):
        old.unlink()
    sheet = Image.open(SOURCE).convert("RGB")
    extracted = {name: extract(sheet, box) for name, box in CROPS.items()}
    tree_sources = {name for variants in TREE_VARIANTS.values() for group in variants for name in group}
    for name, sprite in extracted.items():
        if name in tree_sources:
            continue
        size = TARGET_SIZES.get(name)
        save_tile(name, fit_sprite(sprite, size) if size else sprite)

    daisy = fit_sprite(extracted["flower_0"], (16, 16))
    save_tile("flower_1", recolor_flower(daisy, (235, 121, 147)))
    save_tile("flower_2", recolor_flower(daisy, (244, 204, 92)))

    for chapter, choices in TREE_VARIANTS.items():
        for size_index, size_name in enumerate(TREE_SIZES):
            for variant in range(2):
                source_name = choices[variant][size_index]
                sprite = fit_sprite(extracted[source_name], TREE_SIZES[size_name])
                save_tile(f"tree_{chapter}_{size_name}_{variant}", sprite)

    for chapter in range(1, 5):
        for variant in range(3):
            save_tile(f"grass_{chapter}_{variant}", sprite_tile(chapter, "grass", variant))
        for mask in range(16):
            for variant in range(2):
                save_tile(
                    f"path_{chapter}_{mask}_{variant}",
                    path_autotile(chapter, mask, variant),
                )
    for chapter in range(1, 5):
        for variant in range(4):
            save_tile(
                f"lake_water_{chapter}_{variant}",
                lake_water_tile(chapter, variant),
            )
        for side in ("n", "s", "e", "w", "nw", "ne", "sw", "se"):
            save_tile(f"lake_{side}_{chapter}", lake_shore_tile(chapter, side))
        save_tile(f"chapter_gate_{chapter}_closed", chapter_gate_tile(chapter, False))
        save_tile(f"chapter_gate_{chapter}_open", chapter_gate_tile(chapter, True))
    save_tile("lantern", generated_lantern())
    save_tile("moonstone", fit_sprite(extracted["rock_0"], (20, 24)))
    save_tile("leaf", fit_sprite(generated_leaf(), (8, 6)))
    save_tile("hero", generated_hero())
    save_tile("mage", generated_mage())


if __name__ == "__main__":
    main()
