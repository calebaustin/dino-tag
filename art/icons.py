"""Draws the menu icons:  python3 art/icons.py   (every one is a fat dark outline with bright shapes on top)"""
import math, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
W, Y, O, G, R, B, I = '#fffbea', '#ffd640', '#ff8a24', '#7edb4a', '#ff5a48', '#58c8ff', '#17251c'
def p(d, f=W): return f'<path d="{d}" fill="{f}"/>'
def c(x, y, r, f=W): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}"/>'
def e(x, y, a, b, f=W, t=0): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{f}" transform="rotate({t} {x} {y})"/>'
def q(x, y, w, h, r=6, f=W): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}"/>'
def ring(x, y, r, w, f=W): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{f}" stroke-width="{w}"/>'
def ln(d, w, f=W): return f'<path d="{d}" fill="none" stroke="{f}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
HEAD = 'M20 58C20 34 46 20 74 22C100 24 112 44 110 68L108 108L72 108L70 92L36 92C26 92 20 86 22 78L58 76L24 70C20 68 20 64 20 58Z'
FOOT = 'M64 58C78 58 90 74 86 92C82 108 46 108 42 92C38 74 50 58 64 58Z'
def foot(f, s=1, x=0, y=0): return f'<g transform="translate({x} {y}) scale({s})">' + p(FOOT, f) + e(34, 48, 11, 21, f, -26) + e(64, 34, 12, 23, f) + e(94, 48, 11, 21, f, 26) + '</g>'
gear = ' '.join(f'{"M" if i == 0 else "L"}{64+r*math.cos(a):.1f} {64+r*math.sin(a):.1f}' for i, (r, a) in enumerate((r, (k*45+o)*math.pi/180) for k in range(8) for r, o in ((38, -17), (54, -11), (54, 11), (38, 17)))) + 'Z'
star = ' '.join(f'{"M" if i == 0 else "L"}{64+(54 if i%2==0 else 25)*math.sin(i*math.pi/5):.1f} {68-(54 if i%2==0 else 25)*math.cos(i*math.pi/5):.1f}' for i in range(10)) + 'Z'
LEAF = 'M14 100C10 46 50 12 114 14C118 74 78 112 30 106Z'
EGG = 'M64 12C90 12 104 52 104 76A40 40 0 0 1 24 76C24 52 38 12 64 12Z'
# name: (shapes with an outline, details drawn on top without one)
ICONS = {
 'host': (q(28, 14, 11, 100, 5) + p('M39 20C62 8 80 34 112 20L112 72C82 86 62 60 39 72Z', O), p('M62 34L68 58L74 36L80 60L86 38L92 62L96 40L62 30Z', Y)),
 'join': (foot(G, .62, 0, 44) + foot(Y, .62, 46, 4), ''),
 'solo': (p(HEAD, G), c(78, 46, 9, W) + c(75, 46, 5, I) + p('M34 76L40 86L46 76L52 86L58 76Z', W)),
 'trials': (q(54, 6, 20, 16, 4, O) + c(64, 70, 46, O) + c(64, 70, 35), ln('M64 70L64 46M64 70L80 78', 8, I)),
 'online': (c(64, 64, 50, B), p('M34 30C52 22 66 32 58 46C50 58 40 50 28 62C18 52 24 38 34 30ZM76 58C92 50 110 60 106 78C98 98 84 104 78 88C76 76 66 70 76 58ZM40 84C54 80 58 94 52 106C42 102 36 94 40 84Z', G)),
 'skins': (p(EGG, W), c(48, 58, 10, G) + c(80, 48, 8, O) + c(76, 84, 12, B) + c(44, 90, 7, Y)),
 'rules': (c(64, 64, 52, B), ln('M46 50C46 26 84 28 82 50C80 64 64 64 64 78', 12) + c(64, 97, 7.5)),
 'options': (p(gear, Y), c(64, 64, 17, I)),
 'leave': (q(22, 14, 56, 100, 8, O) + ln('M66 64L112 64M94 44L114 64L94 84', 14), c(62, 66, 5, I)),
 'back': (p('M60 18L12 64L60 110L60 84L114 84L114 44L60 44Z', W), ''),
 'play': (p('M34 16C30 14 26 18 26 24L26 104C26 110 30 114 36 110L106 70C112 66 112 62 106 58Z', W), ''),
 'hide': (p(LEAF, G), ln('M24 100L88 38', 6, '#3f9a2c') + e(52, 58, 11, 13) + e(84, 58, 11, 13) + c(54, 60, 5.5, I) + c(82, 60, 5.5, I)),
 'seek': (p('M8 64C30 24 98 24 120 64C98 104 30 104 8 64Z', W), c(64, 64, 25, R) + e(64, 64, 7, 21, I)),
 'maps': (p('M12 108L46 40L56 50L66 38L78 50L84 42L118 108Z', '#a8643c') + p('M54 34C44 20 60 18 62 8C74 14 84 22 74 34Z', O), p('M46 40L56 50L66 38L78 50L84 42L92 58L82 70L74 58L64 78L54 60L42 66L37 58Z', R)),
 'explore': (c(64, 64, 52, O) + c(64, 64, 40), p('M90 38L72 74L56 56Z', R) + p('M38 90L56 56L72 74Z', B)),
 'code': (q(16, 16, 96, 96, 18, B), ''.join(c(38 + i*26, 38 + k*26, 9) for i in range(3) for k in range(3))),
 'refresh': (ln('M100 48A42 42 0 1 0 106 74', 16, G) + p('M112 14L112 58L70 50Z', G), ''),
 'cpu': (q(58, 6, 12, 22, 5, Y) + q(18, 26, 92, 76, 18, B), q(32, 44, 64, 28, 12, I) + c(48, 58, 8, Y) + c(80, 58, 8, Y) + q(42, 82, 44, 8, 4, W)),
 'voice': (q(46, 10, 36, 62, 18, O) + ln('M28 58C28 100 100 100 100 58M64 92L64 114M44 116L84 116', 11), ln('M56 30L72 30M56 44L72 44', 5, I)),
 'name': (p('M20 108L28 78L88 18L110 40L50 100Z', Y) + p('M88 18L96 10C102 6 122 26 118 32L110 40Z', R), p('M20 108L25 90L38 103Z', I)),
 'game': (ln('M30 20L22 104', 17, Y) + ln('M66 16L60 110', 17, O) + ln('M104 20L98 104', 17, R), ''),
 'race': (q(24, 12, 11, 104, 5) + p('M35 18L112 18L112 74L35 74Z', W), ''.join(q(35 + i*19.2, 18 + k*18.6, 19.4, 18.8, 0, I) for i in range(4) for k in range(3) if (i + k) % 2 == 0)),
 'update': (p('M46 12L82 12L82 54L108 54L64 98L20 54L46 54Z', G) + q(20, 104, 88, 14, 6, G), ''),
 'surprise': (q(16, 16, 96, 96, 20, R), c(42, 42, 9) + c(86, 42, 9) + c(64, 64, 9) + c(42, 86, 9) + c(86, 86, 9)),
 'star': (p(star, Y), ''),
 'lock': (ln('M42 58L42 40C42 14 86 14 86 40L86 58', 13) + q(24, 54, 80, 60, 14, Y), c(64, 78, 9, I) + q(60, 80, 8, 20, 4, I)),
 'check': (c(64, 64, 52, G), ln('M38 66L56 84L92 44', 14)),
 'wear': (p('M22 88L34 26L56 54L64 18L72 54L94 26L106 88Z', Y) + q(20, 88, 88, 20, 8, O), c(64, 98, 6, R)),
 'theme': (p('M64 14C100 12 122 40 116 72C110 98 86 80 82 98C80 118 56 118 34 102C-2 74 16 18 64 14Z', W), c(44, 46, 10, R) + c(74, 36, 10, Y) + c(96, 60, 10, G) + c(36, 78, 10, B)),
 'call': (p('M10 48L34 48L64 20L64 108L34 80L10 80Z', Y) + ln('M82 46Q94 64 82 82M100 30Q124 64 100 98', 11, O), ''),
 'claw': (p('M22 16C40 40 44 76 28 114C62 88 62 44 22 16Z', R) + p('M54 10C74 38 78 78 62 118C98 88 96 40 54 10Z', R) + p('M90 16C106 42 108 74 96 108C126 82 124 42 90 16Z', R), ''),
 'bolt': (p('M74 6L22 72L56 72L44 122L106 50L70 50Z', Y), ''),
 'wall': (q(12, 24, 104, 84, 8, '#a8643c'), ln('M12 52L116 52M12 80L116 80M64 24L64 52M38 52L38 80M90 52L90 80M64 80L64 108', 6, I)),
 'wing': (p('M10 92C20 40 60 14 118 18C112 34 104 40 96 44C102 54 92 64 80 62C84 74 70 84 58 78C56 96 30 106 10 92Z', O), ln('M28 84C44 56 66 40 92 30', 6, W)),
 'medal': (p('M34 8L58 8L70 50L52 58Z', R) + p('M94 8L70 8L58 50L76 58Z', B) + c(64, 82, 36, Y), c(64, 82, 24, O) + ln('M54 82L62 90L76 74', 8, W)),
 'quests': (q(20, 18, 88, 100, 12, W) + q(44, 8, 40, 24, 8, O), ln('M34 52L42 60L54 44M34 82L42 90L54 74', 8, '#3fae2c') + ln('M66 54L94 54M66 84L94 84', 8, I)),
 'road': (q(16, 50, 96, 66, 8, R) + q(8, 34, 112, 26, 8, R) + p('M64 34C40 34 28 8 46 8C58 8 64 24 64 34C64 24 70 8 82 8C100 8 88 34 64 34Z', Y), q(54, 34, 20, 82, 0, Y)),
 'shoes': (p('M12 34C12 28 40 28 42 34C44 54 62 60 92 64C112 68 118 80 116 92L12 92Z', R) + q(8, 88, 112, 18, 9, W), ln('M50 56L60 44M64 62L74 50M78 65L86 54', 6, W) + c(100, 78, 5, W)),
 'pack': (ln('M48 22C48 4 80 4 80 22', 11, O) + q(24, 18, 80, 98, 24, B) + q(36, 66, 56, 40, 10, Y), ln('M26 50L102 50', 7, I) + q(58, 42, 12, 18, 4, W) + ln('M48 80L80 80', 6, I)),
 'charm': (ln('M64 8L64 38', 9, W) + ring(64, 16, 9, 7, O) + p('M64 32C90 32 92 66 94 78C96 88 106 90 106 98L22 98C22 90 32 88 34 78C36 66 38 32 64 32Z', Y) + c(64, 106, 11, O), ln('M50 50C46 58 46 66 45 74', 6, W)),
 'ticket': (p('M8 36L120 36L120 54A12 12 0 0 0 120 78L120 96L8 96L8 78A12 12 0 0 0 8 54Z', Y), ln('M88 42L88 48M88 58L88 64M88 74L88 80M88 88L88 91', 5, O) + '<g transform="translate(22 40) scale(.40)">' + foot(R) + '</g>'),
 'box': (p('M14 52L64 34L114 52L114 100L64 120L14 100Z', O) + p('M14 52L64 70L64 120L14 100Z', R) + p('M10 40L64 20L118 40L118 56L64 78L10 56Z', Y), ln('M64 76L64 118', 7, W) + '<g transform="translate(44 27) scale(.32 .24)">' + foot(R) + '</g>' + '<g transform="translate(74 76) scale(.26)">' + foot(W) + '</g>'),
 'head': (p(HEAD, W), c(78, 46, 8, I)),
 'foot': (foot(W), ''),
}
for n, (back, front) in ICONS.items():
    s = f'<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="-4 -4 136 136"><g stroke="{I}" stroke-width="15" stroke-linejoin="round">'
    # the outline: every shape again, dark and fatter
    dark = back
    for col in (W, Y, O, G, R, B, '#a8643c'): dark = dark.replace(f'fill="{col}"', f'fill="{I}"').replace(f'stroke="{col}"', f'stroke="{I}"')
    import re
    dark = re.sub(r'stroke-width="(\d+)" stroke-linecap', lambda m: f'stroke-width="{int(m[1])+15}" stroke-linecap', dark)
    open(os.path.join(OUT, f'ui_{n}.svg'), 'w').write(s + dark + '</g>' + back + front + '</svg>')
print(len(ICONS), 'icons')
