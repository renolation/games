"""Đổi biểu tượng SVG vẽ trên canvas (tool/icons.json) thành dữ liệu Dart.

Chạy: python3 tool/build_icons.py && dart format lib/core/drawing/game_icon_data.dart
Kết quả chỉ còn lệnh tọa độ tuyệt đối M L Q C Z để lớp đọc bên Dart đơn giản.
"""
import json, math, re

INK, WIDTH = '#1C1712', 2.2
num = lambda v: re.sub(r'\.?0+$', '', f'{v:.2f}') if '.' in f'{v:.2f}' else str(v)

def absolute(d):
    t = re.findall(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)', d)
    out, i, cmd = [], 0, ''
    x = y = sx = sy = cx = cy = 0.0
    def take(n):
        nonlocal i
        v = [float(a) for a in t[i:i + n]]; i += n
        return v
    def put(c, *p): out.append(c + ' '.join(num(v) for v in p))
    while i < len(t):
        if t[i].isalpha(): cmd = t[i]; i += 1
        low, rel = cmd.lower(), cmd.islower()
        ox, oy = (x, y) if rel else (0, 0)
        if low == 'z': put('Z'); x, y = sx, sy; continue
        if low == 'm':
            a, b = take(2); x, y = a + ox, b + oy; sx, sy = x, y; put('M', x, y); cmd = 'l' if rel else 'L'
        elif low == 'l': a, b = take(2); x, y = a + ox, b + oy; put('L', x, y)
        elif low == 'h': x = take(1)[0] + ox; put('L', x, y)
        elif low == 'v': y = take(1)[0] + oy; put('L', x, y)
        elif low in 'qt':
            if low == 'q': a, b = take(2); cx, cy = a + ox, b + oy
            else: cx, cy = (2 * x - cx, 2 * y - cy) if out[-1][0] == 'Q' else (x, y)
            a, b = take(2); x, y = a + ox, b + oy; put('Q', cx, cy, x, y)
        elif low == 'c':
            p = take(6); q = [v + (ox if k % 2 == 0 else oy) for k, v in enumerate(p)]; x, y = q[4:]; put('C', *q)
        else: raise ValueError(cmd)
    return ''.join(out)

def oval(cx, cy, rx, ry):
    k = 0.5522848
    seg = lambda *p: 'C' + ' '.join(num(v) for v in p)
    return (f'M{num(cx + rx)} {num(cy)}' + seg(cx + rx, cy + k * ry, cx + k * rx, cy + ry, cx, cy + ry)
        + seg(cx - k * rx, cy + ry, cx - rx, cy + k * ry, cx - rx, cy) + seg(cx - rx, cy - k * ry, cx - k * rx, cy - ry, cx, cy - ry)
        + seg(cx + k * rx, cy - ry, cx + rx, cy - k * ry, cx + rx, cy) + 'Z')

def layer(tag, a):
    if tag == 'path': d = absolute(a['d'])
    elif tag == 'circle': d = oval(*(float(a[k]) for k in ('cx', 'cy', 'r', 'r')))
    else: d = oval(*(float(a[k]) for k in ('cx', 'cy', 'rx', 'ry')))
    hexa = lambda c: 'null' if c in (None, 'none') else '0xFF' + c[1:].upper()
    fill = a.get('fill', '#000000'); w = float(a.get('stroke-width', 1))
    return f"IconLayer('{d}', fill: {hexa(fill)}, stroke: {hexa(a.get('stroke'))}, strokeWidth: {num(w)})"

icons = json.load(open('tool/icons.json', encoding='utf-8'))
o = ["// TỆP SINH TỰ ĐỘNG bởi tool/build_icons.py. Không sửa tay.\n\npart of 'game_icon.dart';\n\nconst _iconLayers = <GameIcon, List<IconLayer>>{"]
for name, svg in icons.items():
    o.append(f'  GameIcon.{name}: [')
    for tag, attrs in re.findall(r'<(path|circle|ellipse) ([^>]*?)/?>', svg):
        o.append('    ' + layer(tag, dict(re.findall(r'([\w-]+)="([^"]*)"', attrs))) + ',')
    o.append('  ],')
o.append('};')
open('lib/core/drawing/game_icon_data.dart', 'w', encoding='utf-8').write('\n'.join(o) + '\n')
print(len(icons), 'biểu tượng')
