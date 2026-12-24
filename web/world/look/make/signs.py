"""All words and small pictures of the street in one picture, made/signs.png. Colour, and in the alpha what shines at night.
   All names are our own. The fonts are only used to paint."""
import json, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
F = "/usr/share/fonts/"; SANS = F + "truetype/dejavu/DejaVuSans-Bold.ttf"; SERIF = F + "truetype/dejavu/DejaVuSerif-Bold.ttf"; THIN = F + "opentype/inter/InterDisplay-Bold.otf"; HEAVY = F + "opentype/inter/Inter-ExtraBold.otf"; BOOK = F + "truetype/liberation/LiberationSerif-Bold.ttf"
N = 2048; Q = 2
def tint(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
class Sheet:
    def __init__(s): s.c = Image.new("RGB", (N, N), (60, 60, 60)); s.a = Image.new("L", (N, N), 0); s.x = s.y = s.row = 0; s.at = {}
    def put(s, name, im, glow):
        w, h = im.size
        if s.x + w > N: s.x = 0; s.y += s.row; s.row = 0
        assert s.y + h <= N, name
        s.c.paste(im, (s.x, s.y)); s.a.paste(glow, (s.x, s.y)); s.at[name] = [(s.x + 1) / N, (s.y + 1) / N, (s.x + w - 1) / N, (s.y + h - 1) / N]; s.x += w; s.row = max(s.row, h)
    def at_place(s, name, im, x, y):
        w, h = im[0].size; assert x + w <= N and y + h <= N; s.c.paste(im[0], (x, y)); s.a.paste(im[1], (x, y)); s.at[name] = [(x + 1) / N, (y + 1) / N, (x + w - 1) / N, (y + h - 1) / N]
def fit(text, font, w, h):
    k = h
    while k > 6:
        f = ImageFont.truetype(font, k); b = f.getbbox(text)
        if b[2] - b[0] <= w and b[3] - b[1] <= h: return f, b
        k -= 2
def grain(im, k, seed):
    r = np.random.default_rng(seed); a = np.asarray(im).astype(float); n = r.standard_normal((a.shape[0] // 4 + 1, a.shape[1] // 16 + 1)); n = np.asarray(Image.fromarray(n).resize((a.shape[1], a.shape[0]), Image.BICUBIC)); drip = np.linspace(1.04, .92, a.shape[0])[:, None]
    return Image.fromarray(np.clip(a * ((1 + n * k) * drip)[..., None], 0, 255).astype("uint8"))
def board(text, w, h, ground, ink, font, line=None, style="paint", small=None):
    w *= Q; h *= Q; im = Image.new("RGB", (w, h), tint(ground)); g = Image.new("L", (w, h), 0); d = ImageDraw.Draw(im); e = ImageDraw.Draw(g); m = h * .10
    if line: d.rectangle([m, m, w - m, h - m], outline=tint(line), width=max(2, h // 40))
    th = h * (.52 if small is None else .42); f, b = fit(text, font, w - h * .9, int(th)); x = (w - (b[2] - b[0])) / 2 - b[0]; y = h * (.5 if small is None else .40) - (b[3] - b[1]) / 2 - b[1]
    dark = tuple(v // 3 for v in tint(ground)); off = max(2, h // 34)
    if style == "letters":                       # letters that stand before the board and shine
        for i in range(off * 2, 0, -1): d.text((x + i, y + i), text, font=f, fill=dark)
        d.text((x, y), text, font=f, fill=tint(ink)); e.text((x, y), text, font=f, fill=255)
    elif style == "gold":
        d.text((x + off, y + off), text, font=f, fill=dark); d.text((x - 1, y - 1), text, font=f, fill=tuple(min(v + 50, 255) for v in tint(ink))); d.text((x + 1, y + 1), text, font=f, fill=tint(ink)); e.text((x, y), text, font=f, fill=70)
    elif style == "tube":                        # bent glass tubes with light in them
        halo = Image.new("L", (w, h), 0); ImageDraw.Draw(halo).text((x, y), text, font=f, fill=255, stroke_width=2); soft = halo.filter(ImageFilter.GaussianBlur(h * .07)); im = Image.composite(Image.new("RGB", (w, h), tint(ink)), im, soft.point(lambda v: int(v * .45))); d = ImageDraw.Draw(im)
        d.text((x, y), text, font=f, fill=tint(ground), stroke_width=max(2, h // 36), stroke_fill=tint(ink)); g = Image.new("L", (w, h), 0); e = ImageDraw.Draw(g); e.text((x, y), text, font=f, fill=0, stroke_width=max(2, h // 36), stroke_fill=255); e.text((x, y), text, font=f, fill=25); g = Image.fromarray(np.maximum(np.asarray(g), (np.asarray(soft) * .35).astype("uint8")))
    else: d.text((x, y), text, font=f, fill=tint(ink)); e.text((x, y), text, font=f, fill=40)
    if small: f2, b2 = fit(small, THIN, w * .8, int(h * .15)); d.text(((w - b2[2]) / 2, h * .70), small, font=f2, fill=tint(ink))
    return grain(im, .035, hash(text) % 9 if False else len(text)).resize((w // Q, h // Q), Image.LANCZOS), g.resize((w // Q, h // Q), Image.LANCZOS)
def plain(w, h, ground, paint):
    im = Image.new("RGB", (w * Q, h * Q), tint(ground)); g = Image.new("L", im.size, 0); paint(ImageDraw.Draw(im), ImageDraw.Draw(g), w * Q, h * Q); return im.resize((w, h), Image.LANCZOS), g.resize((w, h), Image.LANCZOS)
def main():
    s = Sheet()
    for name, a in dict(noodles=("CORNER NOODLES", 1024, 96, "12343c", "f6e2a8", HEAVY, None, "letters"), diner=("OLD CLOCK DINER", 1024, 96, "4a1614", "ffd9a0", SERIF, "b88a4a", "letters"),
                        wash=("WASH & FOLD", 1024, 96, "e8e2d2", "9c2c22", HEAVY, "9c2c22"), pawn=("PAWN & MORE", 1024, 96, "30203a", "f0c860", SERIF, "c89a40", "gold"),
                        hotel=("HOTEL MIRA", 1024, 96, "22301f", "f0e2b8", BOOK, "a08c58", "gold"), radio=("RADIO + TELEVISION", 1024, 96, "c89a30", "1c1812", HEAVY), bakery=("MORNING BAKERY", 1024, 96, "7c4a1c", "fbeacb", BOOK, "e8c890", "gold"),
                        books=("SECOND PAGE BOOKS", 1024, 96, "1c2c4a", "f0e8d0", BOOK, None, "gold"), savings=("HARBOR SAVINGS", 1024, 96, "202836", "e8e4d8", BOOK, None, "letters"), tools=("TOOLS & PAINT", 1024, 96, "244a40", "f4e8c8", HEAVY)).items(): s.put(name, *board(*a))
    s.put("hotel_blade", *turned("HOTEL MIRA", 128, 768, "3a1210", "ffb070")); s.put("open", *board("OPEN", 192, 96, "141218", "ff5a3c", HEAVY, None, "tube")); s.put("noodle_tube", *board("HOT NOODLES", 384, 96, "101418", "50e0ff", THIN, None, "tube")); s.put("late", *board("LATE  TILL  TWO", 384, 96, "141014", "ff7ab0", THIN, None, "tube"))
    s.put("eat", *board("EAT", 256, 160, "701c14", "ffe6a8", HEAVY, "ffe6a8", "tube")); s.put("sale", *board("SALE", 192, 128, "d8c030", "a01c14", HEAVY)); s.put("menu", *menu()); s.put("no_park", *noparking()); s.put("street_a", *board("LANTERN AV", 320, 64, "1c4a38", "f0f0e8", THIN, "f0f0e8")); s.put("street_b", *board("HARBOR ST", 320, 64, "1c4a38", "f0f0e8", THIN, "f0f0e8"))
    s.put("sea", *sea()); s.put("line7", *board("LINE 7", 256, 96, "f0ece0", "24406a", HEAVY, "24406a")); s.put("halt", *hand(False)); s.put("walk", *hand(True)); s.put("plate_a", *plate("H4K 210")); s.put("plate_b", *plate("LV7 635")); s.put("plate_c", *plate("R20 88M"))
    for i in range(6): s.put(f"poster{i}", *poster(i))
    s.put("taxi", *board("CAB 24", 256, 72, "f4e8c0", "20201c", HEAVY, None, "paint")); s.put("bus", *board("7  HARBOR", 384, 72, "0c0c0c", "ffa020", F + "truetype/dejavu/DejaVuSansMono-Bold.ttf", None, "letters")); s.put("ferry", *board("LINE 7  FERRY", 768, 96, "17364a", "f4ecd8", HEAVY, "f4ecd8", "letters")); s.put("tickets", *board("TICKETS", 384, 72, "8c2c20", "fbeacb", HEAVY, None, "letters"))
    # what came later stands in the free corner beside the hotel's blade, so that every older place stays where it was
    s.at_place("soups", chalk("TODAY'S SOUPS", [("Leek and barley", "4"), ("Hot red bean", "5"), ("Clear mushroom", "4"), ("Fish and dill", "6"), ("Pumpkin", "4")], "bread is on us"), 136, 742)
    s.at_place("times", chalk("LINE 7  FERRY", [("Lantern Pier", "6.10"), ("Old Baths", "6.24"), ("Mill Steps", "6.41"), ("North Quay", "6.58"), ("last boat", "23.40")], "mind the wet planks", "17364a"), 462, 742)
    for i, a in enumerate((("NET LOFT", "2c4a44", "f0e6c8", HEAVY), ("ROPE & SAIL", "6a2c22", "fbe6c0", SERIF), ("FISH SUPPER", "1c3c5c", "ffe2a0", HEAVY), ("THE BELL ROOMS", "3c3428", "f0d8a0", BOOK), ("MARLOW TEA CO", "5a4a1c", "f8ecd0", SERIF), ("PIANOS TUNED", "28323a", "f0ece0", BOOK))): s.at_place(f"quay{i}", board(a[0], 768, 72, a[1], a[2], a[3], None, "letters"), 790, 742 + i * 76)
    a = np.dstack([np.asarray(s.c), np.asarray(s.a)]); Image.fromarray(a).save("made/signs.png"); json.dump(s.at, open("made/signs.json", "w")); print("signs", s.y + s.row, "of", N)
def chalk(title, rows, foot, ground="22282a"):       # a board written on with chalk
    def p(d, g, W, H):
        f, b = fit(title, HEAVY, W * .84, H * .10); d.text(((W - b[2]) / 2, H * .055), title, font=f, fill=(246, 232, 190)); d.line([(W * .08, H * .185), (W * .92, H * .185)], fill=(214, 206, 180), width=5); f = ImageFont.truetype(THIN, int(H * .062))
        for i, (a, c) in enumerate(rows): y = H * (.23 + i * .115); d.text((W * .08, y), a, font=f, fill=(236, 236, 226)); b = f.getbbox(c); d.text((W * .92 - b[2], y), c, font=f, fill=(240, 196, 110))
        f, b = fit(foot, BOOK, W * .8, H * .06); d.text(((W - b[2]) / 2, H * .87), foot, font=f, fill=(206, 214, 206))
        rng = np.random.default_rng(len(title)); [d.line([(x, y), (x + rng.uniform(20, 90), y + rng.uniform(-6, 6))], fill=(58, 64, 66), width=3) for x, y in zip(rng.random(26) * W * .85, H * (.2 + rng.random(26) * .7))]
    return plain(312, 468, ground, p)
def turned(t, w, h, ground, ink):
    def p(d, g, W, H):
        k = H / (len(t) + .6); f = ImageFont.truetype(HEAVY, int(k * .95))
        d.rectangle([W * .06, W * .06, W * .94, H - W * .06], outline=tint(ink), width=6); g.rectangle([W * .06, W * .06, W * .94, H - W * .06], outline=255, width=6)
        for i, c in enumerate(t): b = f.getbbox(c); q = ((W - b[2]) / 2, i * k + k * .1); d.text(q, c, font=f, fill=tint(ink)); g.text(q, c, font=f, fill=255)
    return plain(w, h, ground, p)
def menu():
    def p(d, g, W, H):
        r = np.random.default_rng(3); f = ImageFont.truetype(THIN, H // 11); d.text((W * .2, H * .05), "TODAY", font=f, fill=(244, 240, 226))
        for i in range(9): y = H * (.2 + i * .08); d.line([(W * .1, y), (W * (.4 + r.random() * .25), y)], fill=(214, 210, 196), width=4); d.line([(W * .78, y), (W * .9, y)], fill=(230, 190, 110), width=4)
    return plain(160, 256, "20241f", p)
def noparking():
    def p(d, g, W, H):
        d.rectangle([W * .06, W * .06, W * .94, H - W * .06], outline=(170, 34, 26), width=6); d.ellipse([W * .2, H * .12, W * .8, H * .12 + W * .6], outline=(170, 34, 26), width=14); d.line([(W * .3, H * .17), (W * .7, H * .12 + W * .5)], fill=(170, 34, 26), width=14)
        for i, t in enumerate(["8 TO 6", "NO STOPPING"]): f, b = fit(t, HEAVY, W * .8, H * .13); d.text(((W - b[2]) / 2, H * (.62 + i * .16)), t, font=f, fill=(170, 34, 26))
    return plain(96, 160, "eeeade", p)
def plate(t):
    def p(d, g, W, H):
        d.rounded_rectangle([5, 5, W - 6, H - 6], 16, outline=(30, 48, 84), width=4); f, b = fit(t, SANS, W * .86, H * .52); d.text(((W - b[2]) / 2, H * .30), t, font=f, fill=(30, 48, 84)); d.rectangle([W * .1, H * .10, W * .9, H * .22], fill=(178, 84, 40))
        for x in (.16, .84): d.ellipse([W * x - 6, H * .13, W * x + 6, H * .13 + 12], fill=(90, 90, 90))
    return plain(192, 96, "e6e2d2", p)
def hand(go):
    def p(d, g, W, H):
        c = (240, 244, 255) if go else (255, 96, 30)
        for q in (d, g):
            k = c if q is d else 255
            if go: q.ellipse([W * .46, H * .10, W * .62, H * .26], fill=k); q.line([(W * .53, H * .3), (W * .5, H * .58)], fill=k, width=20); q.line([(W * .5, H * .56), (W * .66, H * .88)], fill=k, width=15); q.line([(W * .5, H * .56), (W * .36, H * .88)], fill=k, width=15); q.line([(W * .53, H * .34), (W * .74, H * .52)], fill=k, width=12); q.line([(W * .53, H * .34), (W * .34, H * .54)], fill=k, width=12)
            else:
                q.rounded_rectangle([W * .32, H * .44, W * .68, H * .86], 18, fill=k)
                for i in range(4): q.rounded_rectangle([W * (.32 + i * .095), H * (.16 + abs(i - 1.4) * .04), W * (.32 + i * .095 + .07), H * .56], 8, fill=k)
                q.line([(W * .70, H * .66), (W * .84, H * .44)], fill=k, width=17)
    return plain(96, 96, "0a0a0a", p)
def sea():
    W, H = 1024, 384; y, x = np.mgrid[0:H, 0:W]; t = y / H; sky = np.array([246, 196, 120]) * (1 - t)[..., None] + np.array([236, 120, 84]) * t[..., None]; a = np.where((t > .62)[..., None], np.array([28, 84, 112]) * (1.2 - .6 * (t - .62) / .38)[..., None], sky)
    r = np.hypot(x - 770, (y - 236)); a = np.where(((r < 96) & (t <= .62))[..., None], np.array([255, 236, 190]), a); gl = (np.abs(x - 770) < 70 + 40 * np.sin(y * .9)) & (t > .62) & ((y // 6) % 2 == 0); a = np.where(gl[..., None], np.array([250, 196, 130]), a); im = Image.fromarray(a.clip(0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    d.polygon([(560, 236), (640, 236), (628, 256), (576, 256)], fill=(240, 236, 220)); d.polygon([(598, 232), (598, 130), (650, 226)], fill=(250, 246, 236)); f = ImageFont.truetype(HEAVY, 92); d.text((44, 34), "GO SEE", font=f, fill=(32, 40, 66)); d.text((44, 124), "THE SEA", font=f, fill=(32, 40, 66)); d.rectangle([0, 320, W, H], fill=(28, 40, 66)); d.text((44, 330), "Line 7, every ten minutes", font=ImageFont.truetype(THIN, 40), fill=(250, 226, 170)); g = Image.new("L", (W, H), 90)
    return im, g
def poster(i):
    r = np.random.default_rng(40 + i); pal = [("e8d8b0", "a83a24", "22303c"), ("1f3a4a", "e8b040", "f0e8d8"), ("d0502c", "f6ead0", "281c18"), ("f0ece0", "2c6450", "201c18"), ("d8a83c", "2a2030", "f4ecdc"), ("3a2440", "e88060", "f6ecd8")][i]; words = [("MARKET", "EVERY SUNDAY"), ("NIGHT SWIM", "OLD HARBOR BATHS"), ("BRASS!", "NINE PLAYERS, ONE ROOM"), ("PLANT A TREE", "WE BRING THE SPADE"), ("LOST: GREY CAT", "ANSWERS TO BUTTON"), ("TWO SUNS", "A FILM")][i]
    def p(d, g, W, H):
        for k in range(5): x, y, q = r.random() * W, H * (.25 + r.random() * .4), W * (.12 + r.random() * .28); (d.ellipse if (k + i) % 2 else d.rectangle)([x - q, y - q, x + q, y + q], fill=tint(pal[1 + k % 2]) if k < 4 else tint(pal[0]))
        d.rectangle([0, H * .72, W, H], fill=tint(pal[0])); f, b = fit(words[0], HEAVY, W * .86, H * .14); d.text((W * .07, H * .75), words[0], font=f, fill=tint(pal[1])); f, b = fit(words[1], THIN, W * .86, H * .06); d.text((W * .07, H * .90), words[1], font=f, fill=tint(pal[2]) if i not in (1, 5) else tint(pal[2]))
    im, g = plain(168, 256, pal[0], p); return grain(im, .05, i), g
def importer():
    """Alpha holds what shines at night, so Godot must not "mend" its border: that made every letter fat and broken."""
    open("made/signs.png.import", "w").write('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[deps]\nsource_file="res://made/signs.png"\n[params]\ncompress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\nprocess/fix_alpha_border=false\n')
if __name__ == "__main__": main(); importer()
