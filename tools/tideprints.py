"""Print the four voyage stamps and the wave wash used by the in-game log and HUD."""
from math import cos, pi, sin

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from fieldplates import OUT, blade, grain, mix, noise, rand, u


night = (6, 30, 47)
foam = (255, 246, 209)
gold = (255, 187, 74)
ice = (150, 246, 220)
size = (500, 612)


def curve(start, *arcs):
    line = [start]
    for x1, y1, x2, y2, x3, y3 in arcs:
        x, y = line[-1]
        for t in np.linspace(0, 1, 40)[1:]:
            a = 1 - t
            line.append((x*a**3 + 3*x1*t*a*a + 3*x2*t*t*a + x3*t**3,
                         y*a**3 + 3*y1*t*a*a + 3*y2*t*t*a + y3*t**3))
    return line


def star(d, x, y, r, color=foam):
    d.polygon([(x + cos(i*pi/4)*r*(.21 if i%2 else .64), y + sin(i*pi/4)*r*(.21 if i%2 else 1))
               for i in range(8)], color)


def disc(d, x, y, r, color):
    d.ellipse((x-r, y-r, x+r, y+r), color)


def sky(colors, cx, cy):
    w, h = size
    y, x = np.ogrid[:h, :w]
    gradient = np.hypot((x-cx)*.72, y-cy)/h + .033*noise(size, 63) + .022*noise(size, 18)
    channels = [np.interp(gradient, [0, .24, .61, 1], values) for values in zip(*colors)]
    return Image.fromarray(np.stack(channels, 2).astype('uint8'))


def cape(lamp):
    palette = ([(234, 143, 145), (106, 91, 166), (29, 72, 132), night] if lamp else
               [(255, 243, 163), (253, 148, 80), (195, 56, 55), (104, 35, 66)])
    x, y = (312, 187) if lamp else (179, 198)
    art = sky(palette, x, y)
    d = ImageDraw.Draw(art)
    for r in (128, 136, 183, 239):
        d.arc((x-r, y-r, x+r, y+r), 199, 391, gold, 1)
    disc(d, x, y, 114, foam)
    for i in range(83):
        a, b = u(0, 500), u(0, 320)
        if (a-x)**2+(b-y)**2 > 138**2:
            star(d, a, b, u(1, 8) if lamp else u(1, 4))
    for i in range(32):
        a, b = u(-150, 400), u(191, 310)
        d.line((a, b, a+u(50, 270), b), palette[0] if i%3 else foam, rand.randint(1, 5))
    # Successive cuts of the cliff face, with the far shore visible through the gap.
    for j, col in enumerate([(124, 78, 109), (63, 82, 110), (13, 76, 91), night]):
        shift = 28*j
        slope = np.interp(range(500), np.linspace(0, 499, 23), [u(-28, 28) for _ in range(23)])
        for i in range(500):
            z = 306 + shift - .54*abs(i-242) + slope[i] + u(-5, 4)
            if z < 343:
                d.line((i, z, i, 346), col)
                if i%7 < 2:
                    d.line((i, z, i, z+u(4, 30)), mix(col, palette[0], .19))
    for row in range(343, 612):
        d.line((0, row, 500, row), mix((47, 166, 168), night, min(1, (row-343)/192)))
    for _ in range(1130):
        xx, yy = u(-48, 500), u(342, 563)
        col = foam if abs(xx-x)<u(14, 122) else ice
        d.line((xx, yy, xx+u(6, 88), yy), mix(night, col, u(.08, 1)), rand.randint(1, 3))
    if lamp:
        light = Image.new('RGBA', size)
        ImageDraw.Draw(light).polygon([(192, 128), (508, 28), (508, 172)], (255, 232, 147, 135))
        art.paste(light, mask=light)
        d.polygon([(119, 367), (153, 161), (215, 161), (256, 367)], foam)
        for a, b in [(135, 273), (148, 199)]:
            d.polygon([(a, b), (366-a, b-21), (374-a, b+13), (a-6, b+38)], '#ed5143')
        d.polygon([(186, 164), (216, 159), (259, 361), (208, 361)], '#276776')
        for yy in (183, 248, 316):
            d.rectangle((165, yy, 176, yy+19), night)
        d.polygon([(109, 149), (255, 149), (219, 171), (150, 171)], night)
        d.rectangle((147, 105, 218, 148), night)
        d.rectangle((155, 109, 210, 141), gold)
        for xx in (164, 201):
            d.line((xx, 104, xx, 146), night, 4)
        d.polygon([(127, 104), (184, 71), (238, 104)], night)
        d.line((184, 41, 184, 81), night, 5)
        disc(d, 184, 42, 6, gold)
        star(d, 183, 123, 40)
        d.polygon([(-10, 340), (164, 322), (292, 345), (325, 391), (426, 441), (0, 515)], night)
        for j in range(4):
            d.line((0, 340+j*14, 163, 322+j*17, 282-j*4, 344+j*19), '#924c54', 4)
    else:
        # Twin red sails with the harbour pilot's band.
        d.line((258, 86, 258, 427), night, 7)
        d.polygon([(254, 88), (179, 109), (219, 111), (253, 104)], '#ad3035')
        d.polygon([(75, 393), (440, 368), (387, 419), (153, 433), (99, 416)], night)
        d.line((93, 399, 413, 377), foam, 4)
        for right, h, tip in [(False, 137, 66), (True, 93, 420)]:
            start = 270 if right else 246
            a = curve((start, h), (start-18, 213, tip+75, 331, tip, 365))
            d.polygon(a+[(start, 372)], '#a92235')
            edge = curve((start, h), (tip if right else 217, h+48, tip, 285, tip, 365))
            d.polygon(edge+[(start, 351)], '#f84b2b')
            d.polygon([edge[23], (start, h+(351-h)*.57), (start, h+(351-h)*.68), edge[28]], foam)
            for j in (8, 17, 23, 28, 34, 39):
                d.line((edge[j], (start, edge[j][1]-14)), '#a52b29', 2)
            d.line(edge, gold, 4)
        for i in range(51):
            xx, yy = u(92, 394), u(424, 495)
            d.line((xx, yy, xx+u(8, 49), yy), rand.choice(['#ea563d', night, gold]), 3)
    for j in range(7):
        a, b, s = u(295, 475), u(64, 164), u(6, 22)
        d.polygon([(a-s, b), (a, b+s*.3), (a+s, b-s*.38), (a, b+s*.6)], night)
    for side in (0, 500):
        for _ in range(36):
            a = side+u(-133, 133)
            blade(d, (a, 625), (a+u(-55, 86), u(370, 586)), u(6, 26), u(-29, 29),
                  rand.choice([night, (16, 96, 104), (213, 65, 43)]), gold, 3)
    return art


def puffer(d):
    d.polygon([(337, 273), (469, 211), (445, 282), (463, 342), (347, 322)], '#ff9b26')
    for k in range(7):
        d.line((364, 303, 447, 238+k*14), '#b15126', 4)
    disc(d, 325, 288, 66, night)
    for i, color in enumerate([gold, night, ice]):
        d.arc((325-i*12, 217, 390-i*12, 353), -92, 100, color, 7)
    d.ellipse((62, 137, 359, 437), night)
    d.ellipse((66, 143, 355, 426), '#f67720')
    d.ellipse((69, 151, 317, 405), '#ffc238')
    d.pieslice((76, 202, 331, 423), 0, 185, foam)
    for k in range(3):
        d.arc((81+k*9, 168, 312+k*11, 383), 24+k*10, 69+k*8, '#e8ab54', 4)
    for j in range(6):
        angle = pi+j*.54
        x, y = 213+146*cos(angle), 282+139*sin(angle)
        disc(d, x, y, 12, '#c7542b')
        d.polygon([(x-9, y+3), (x+32*cos(angle), y+28*sin(angle)), (x+9, y+3)], gold)
    d.arc((109, 144, 344, 421), -75, 62, night, 27)
    d.arc((109, 144, 344, 421), -75, 62, '#408898', 8)
    d.arc((68, 146, 311, 432), 206, 292, foam, 5)
    for x, y, r in [(129, 250, 54), (235, 212, 12), (197, 180, 8), (276, 248, 9), (244, 290, 8)]:
        disc(d, x, y, r+5, '#d76526')
        disc(d, x, y, r, night)
    disc(d, 129, 250, 42, '#088894')
    disc(d, 123, 244, 34, night)
    disc(d, 115, 233, 15, foam)
    disc(d, 142, 258, 7, ice)
    d.arc((161, 281, 224, 317), 21, 163, '#ec7047', 10)
    d.ellipse((39, 286, 91, 328), '#ef6532', foam, 4)
    d.ellipse((42, 294, 65, 318), night)
    d.polygon(curve((253, 326), (413, 271, 407, 444, 253, 326)), '#f58919', foam, 5)
    for j in range(4):
        d.line((254, 326, 348, 317+j*11), gold, 4)
    disc(d, 256, 322, 22, night)
    disc(d, 256, 322, 11, ice)


def manta(d):
    d.line(curve((250, 260), (255, 429, 71, 417, 76, 536)), gold, 7)
    d.line(curve((229, 288), (217, 398, 113, 373, 67, 481)), ice, 3)
    # Two separate wing lobes let the light shaft show through the tail.
    for side in (-1, 1):
        def wing(line):
            return [(250+side*x, y+.24*side*x) for x, y in line]
        outer = curve((0, 194), (69, 182, 178, 97, 235, 55), (217, 214, 130, 288, 86, 314),
                      (49, 334, 43, 390, 0, 372))
        d.polygon(wing(outer), night)
        d.line(wing(outer[:49]), ice, 8)
        inner = curve((17, 200), (67, 195, 175, 127, 218, 84), (178, 205, 102, 219, 45, 305))
        d.polygon(wing(inner), '#205798')
        for j in range(5):
            x = 165-j*21
            line = curve((x, 149+j*13), (x-12, 183+j*21, x-36, 206+j*17, x-52, 218+j*17))
            d.line(wing(line), '#38c6c1' if j != 2 else foam, 10-j)
        for _ in range(46):
            a = u(68, 194)
            b = 230-.65*a+u(0, 1)*(211-a)*.82
            px, py = wing([(a, b)])[0]
            disc(d, px, py, u(1, 4), ice)
        d.polygon(wing(curve((8, 240), (10, 176, 103, 186, 64, 100), (150, 182, 41, 213, 42, 270))), night)
        d.line(wing(curve((29, 219), (46, 182, 107, 168, 68, 110))), gold, 7)
    d.polygon(curve((250, 387), (147, 257, 202, 150, 250, 163), (298, 150, 353, 257, 250, 387)), night)
    for i in (-1, 1):
        d.arc((192, 171, 308, 343), 293 if i==1 else 135, 402 if i==1 else 243, '#5181a1', 5)
        disc(d, 250+i*44, 205, 11, gold)
        disc(d, 250+i*44, 202, 5, foam)
    disc(d, 250, 250, 31, '#0b797f')
    disc(d, 250, 250, 19, ice)
    star(d, 250, 250, 41)


def sound(ray):
    art = sky([foam, (59, 223, 208), (6, 107, 146), night], 312, 25)
    d = ImageDraw.Draw(art, 'RGBA')
    for _ in range(18):
        x = u(40, 550)
        d.polygon([(x, 0), (x+u(7, 72), 0), (x-237, 500), (x-348, 500)], (255, 255, 205, 23))
    for j in range(7):
        r = 296-j*11
        d.arc((249-r, 484-r, 249+r, 484+r), 179, 358, (0, 55, 87, 94), 9 if j%2==0 else 2)
    for i in range(125):
        a, b, r = u(0, 500), u(4, 553), u(1, 9)
        d.ellipse((a-r, b-r, a+r, b+r), outline=(249, 255, 203, 148), width=2)
    for i in range(20):
        a, b, r = u(0, 500), u(353, 501), u(3, 19)
        col = rand.choice([gold, foam, ice, night])
        d.polygon([(a-r, b), (a-.1*r, b-r*.31), (a+r, b+r*.4), (a+r, b-r*.51), (a, b+r*.34)], col)
    if ray:
        manta(d)
    else:
        puffer(d)
    for side in (-1, 1):
        for i in range(40):
            x = 250+side*u(67, 275)
            tip = 617 - (abs(x-250)+25)*u(.14, 1.29)
            blade(d, (x, 620), (x+u(-46, 62), tip), u(8, 25), u(-42, 42),
                  rand.choice([night, (16, 86, 102), (16, 121, 123)]), ice, 3)
        for j in range(8):
            x, y = 250+side*u(10, 237), u(435, 570)
            color = rand.choice(['#ff674d', '#ff9353', '#e93847', '#ffba42'])
            for k in range(8):
                yy = y+(618-y)*k/9
                xx = x+u(-35, 35)
                d.line((x, 620, x, yy, xx, yy-20, xx, yy-47), color, 8, joint='curve')
                disc(d, xx, yy-47, 5, color)
    for x, y in ((53, 96), (372, 67), (403, 382), (107, 428)):
        star(d, x, y, 15)
    return art


def stamps():
    sheet = Image.new('RGBA', (1120, 1344))
    for i, art in enumerate((cape(False), sound(False), sound(True), cape(True))):
        tile = Image.new('RGB', (560, 672), foam)
        tile.paste(art, (30, 30))
        d = ImageDraw.Draw(tile)
        d.rectangle((24, 24, 535, 647), outline=night, width=2)
        d.rectangle((39, 39, 520, 632), outline=foam, width=2)
        for xx in (39, 520):
            for yy in (39, 632):
                star(d, xx, yy, 13)
        paper = Image.new('L', tile.size, 255)
        rim = ImageDraw.Draw(paper)
        for x in range(0, 561, 28):
            for y in (0, 672):
                disc(rim, x, y, 9, 0)
        for y in range(0, 673, 28):
            for x in (0, 560):
                disc(rim, x, y, 9, 0)
        tile = grain(tile)
        tile.putalpha(paper.filter(ImageFilter.GaussianBlur(.51)))
        sheet.paste(tile, (560*(i%2), 672*(i//2)))
    sheet.save(OUT/'Passage.png', optimize=True)
    # At marker size the full plate's perforations and hatching shimmer in motion.
    sheet.resize((180, 216), Image.Resampling.LANCZOS).save(OUT/'PassageSmall.png', optimize=True)


def wash():
    # The brush trails off over the scene; leave the left two thirds quiet for type.
    w, h = dims = 1152, 384
    y, x = np.mgrid[0:h, 0:w]
    k = x/w
    cloud = noise(dims, 58)*.065 + noise(dims, 15)*.02
    a = np.clip(k**2 + cloud + .18*np.sin(y/89), 0, 1)
    rgb = np.array((5, 23, 39)) + np.array((4, 75, 72))*a[:, :, None]
    art = Image.fromarray(rgb.clip(0, 255).astype('uint8'))
    d = ImageDraw.Draw(art)
    for radius in range(110, 317, 19):
        d.arc((881-radius, 25-radius, 881+radius, 25+radius), 13, 174, '#296065')
    for _ in range(130):
        star(d, u(186, w), u(3, 314), u(1, 6), mix((16, 78, 97), gold, u(0, .65)))
    for j, color in enumerate([(19, 107, 130), (30, 147, 148), (10, 82, 101), (18, 109, 128), night]):
        xx, yy = 892+j*29, 75+j*48
        path = curve((-8, 347+j*14), (641, 289+j*23, 727, 321+j*36, xx, yy),
                     (xx+70, yy-73, xx+116, yy-50, xx+123, yy-4),
                     (xx+102, yy-13, xx+78, yy-15, xx+77, yy+10),
                     (xx+55, yy+75, xx+136, yy+66, 1180, yy-10))
        d.polygon(path+[(w+40, 420), (-8, 420)], color)
        d.line(path, ice if j%2 else gold, 4)
        for off in [8, 14, 27, 33]:
            d.line([(px, py+off) for px, py in path[:58]], mix(color, ice, .5), 2)
        for px, py in path[31:75]:
            if u(0, 1)<.81:
                disc(d, px+u(-6, 6), py-u(1, 9), u(2, 10), foam if j==1 else ice)
                disc(d, px+u(-12, 19), py-u(4, 48), u(1, 4), foam)
    strands = np.interp(np.arange(h), np.arange(0, h, 3), [u(-1, 1) for _ in range(0, h, 3)])[:, None]
    torn = 3*noise(dims, 3) + 6*noise(dims, 18) + 2*noise(dims, 1)
    edges = np.minimum(y-24+torn+k*16, 355-y-54*k**2+torn)
    mask = np.clip(edges/26, 0, 1)*np.clip((w-42-x+3*torn+42*strands)/248, 0, 1)
    art = grain(art)
    art.putalpha(Image.fromarray((mask*(240-60*k**2)).astype('uint8')))
    art.resize((756, 252), Image.Resampling.LANCZOS).save(OUT/'Breakers.png', optimize=True)


if __name__ == '__main__':
    stamps()
    wash()
