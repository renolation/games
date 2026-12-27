"""Writes the launcher icon of the Android app, the same drawing as the store icon in gen.py.

Run from anywhere: python3 store/gen_app_icon.py
Needs rsvg-convert. Android 8 and later use the two vector layers; the app needs Android 10,
so the PNGs are only for tools and launchers that ask for a plain bitmap.
"""
import math
import subprocess
from pathlib import Path

from gen import ICON, K, W, Y

RES = Path(__file__).resolve().parent.parent / 'android/app/src/main/res'
DENSITIES = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}

# Layers are 108 dp and a launcher may cut off all but the middle circle of 66 dp.
SAFE = 33
S = 40.0
O = S * .13; R = S * .17; G = S * .045
X = (108 - S - 2 * O) / 2
TOP = X + 2 * O

def n(v): return f'{v:.3f}'.rstrip('0').rstrip('.')

def rounded(x, y, w, h, r):
    return (f'M{n(x+r)},{n(y)}H{n(x+w-r)}A{n(r)},{n(r)} 0 0 1 {n(x+w)},{n(y+r)}V{n(y+h-r)}A{n(r)},{n(r)} 0 0 1 {n(x+w-r)},{n(y+h)}'
            f'H{n(x+r)}A{n(r)},{n(r)} 0 0 1 {n(x)},{n(y+h-r)}V{n(y+r)}A{n(r)},{n(r)} 0 0 1 {n(x+r)},{n(y)}Z')

def path(d, fill, indent='    ', rule=''):
    return f'{indent}<path android:fillColor="{fill}"{rule} android:pathData="{d}"/>\n'

def clip(d, body, indent='    '):
    return f'{indent}<group>\n{indent}    <clip-path android:pathData="{d}"/>\n{body}{indent}</group>\n'

def circle(cx, cy, r): return f'M{n(cx-r)},{n(cy)}A{n(r)},{n(r)} 0 1 0 {n(cx+r)},{n(cy)}A{n(r)},{n(r)} 0 1 0 {n(cx-r)},{n(cy)}Z'

def at(fx, fy): return f'{n(X+S*fx)},{n(TOP+S*fy)}'

SUN = circle(X + S * .70, TOP + S * .28, S * .10)
HILLS = f'M{at(-.05,.92)}L{at(.34,.42)}L{at(.56,.70)}L{at(.70,.54)}L{at(1.05,.92)}L{at(1.05,1.05)}L{at(-.05,1.05)}Z'
SPLIT = f'M{at(.62,0)}L{at(1,0)}L{at(1,1)}L{at(.38,1)}Z'
LEFT = f'M{at(0,0)}L{at(.62,0)}L{at(.38,1)}L{at(0,1)}Z'
TILE = rounded(X, TOP, S, S, R)

def behind(i): return rounded(X + O * i, TOP - O * i, S, S, R)
def gap(i): return rounded(X + O * (i - 1) - G, TOP - O * (i - 1) - G, S + 2 * G, S + 2 * G, R + G)

def vector(body):
    return ('<?xml version="1.0" encoding="utf-8"?>\n<!-- Written by store/gen_app_icon.py. -->\n'
            '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n    android:width="108dp"\n    android:height="108dp"\n'
            f'    android:viewportWidth="108"\n    android:viewportHeight="108">\n{body}</vector>\n')

def foreground():
    i3, i4 = ' ' * 8, ' ' * 12
    body = ''.join(path(behind(i), K) + path(gap(i), Y) for i in (2, 1))
    right = path(TILE, W, i4) + path(SUN, K, i4) + path(HILLS, K, i4)
    return vector(body + clip(TILE, path(TILE, K, i3) + path(HILLS, W, i3) + clip(SPLIT, right, i3)))

def monochrome():
    # A themed icon has one colour, so the white parts and the gaps are holes.
    even = ' android:fillType="evenOdd"'
    ink = '#FFFFFFFF'
    i3 = ' ' * 8
    body = ''
    for i in (2, 1):
        # clip-path cannot count on a fill type. The outer square turns against
        # the gap instead, which makes the gap a hole.
        body += clip('M0,0V108H108V0Z' + gap(i), path(behind(i), ink, i3))
    left = clip(LEFT, path('M0,0H108V108H0Z' + HILLS, ink, i3 + '    ', even), i3)
    right = clip(SPLIT, path(SUN, ink, i3 + '    ') + path(HILLS, ink, i3 + '    '), i3)
    return vector(body + clip(TILE, left + right))

def check_safe():
    # Outermost points of the drawing: rounded corners of the front and of the last photo.
    corners = [(X + R, TOP + S - R), (X + R, TOP + R), (X + 2*O + S - R, TOP - 2*O + R), (X + S - R, TOP + S - R), (X + 2*O + R, TOP - 2*O + R), (X + 2*O + S - R, TOP - 2*O + S - R)]
    reach = max(math.dist(c, (54, 54)) + R for c in corners)
    assert reach <= SAFE, f'{reach:.1f} dp from the middle, more than {SAFE}'
    return reach

if __name__ == '__main__':
    print(f'reach {check_safe():.1f} of {SAFE} dp')
    files = {
        'drawable/ic_launcher_foreground.xml': foreground(),
        'drawable/ic_launcher_monochrome.xml': monochrome(),
        'values/ic_launcher_background.xml': f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">{Y}</color>\n</resources>\n',
        'mipmap-anydpi-v26/ic_launcher.xml': '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@color/ic_launcher_background"/>\n    <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n</adaptive-icon>\n',
    }
    for name, text in files.items():
        (RES / name).parent.mkdir(exist_ok=True)
        (RES / name).write_text(text, encoding='utf-8')
    for density, size in DENSITIES.items():
        subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size), '-o', str(RES / f'mipmap-{density}/ic_launcher.png')], input=ICON.encode(), check=True)
