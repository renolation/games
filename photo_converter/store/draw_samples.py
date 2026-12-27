# Draws 48 different pictures as SVG: landscapes, city, sea, objects. No outside images.
import random, math, sys, os
out=sys.argv[1]; W,H=1600,1200
def grad(i,stops,x2=0,y2=1):
    return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in stops)+'</linearGradient>'
def ridge(r,base,amp,n,fill,w,h):
    pts=[(0,h)]; y=base
    ph=[r.uniform(0,6.28) for _ in range(5)]
    for k in range(n+1):
        x=w*k/n
        y=base-amp*(.55*math.sin(x/w*5+ph[0])+.3*math.sin(x/w*11+ph[1])+.12*math.sin(x/w*27+ph[2])+.06*math.sin(x/w*61+ph[3]))
        pts.append((x,y))
    pts.append((w,h)); return '<polygon fill="%s" points="%s"/>'%(fill,' '.join(f'{a:.0f},{b:.0f}' for a,b in pts))
def peaks(r,base,amp,k,fill,snow,w,h):
    s='';
    for i in range(k):
        cx=w*(i+.5)/k+r.uniform(-60,60); hh=amp*r.uniform(.6,1); hw=w/k*r.uniform(.8,1.15)
        top=base-hh
        s+=f'<polygon fill="{fill}" points="{cx-hw:.0f},{h} {cx-hw*.55:.0f},{base-hh*.42:.0f} {cx:.0f},{top:.0f} {cx+hw*.5:.0f},{base-hh*.5:.0f} {cx+hw:.0f},{h}"/>'
        s+=f'<polygon fill="#000" opacity=".16" points="{cx:.0f},{top:.0f} {cx+hw*.5:.0f},{base-hh*.5:.0f} {cx+hw:.0f},{h} {cx+hw*.1:.0f},{h}"/>'
        if snow:
            a=.3; s+=f'<polygon fill="{snow}" points="{cx:.0f},{top:.0f} {cx-hw*.55*a*1.05:.0f},{top+hh*.42*a*1.35:.0f} {cx-hw*.07:.0f},{top+hh*.13:.0f} {cx+hw*.02:.0f},{top+hh*.2:.0f} {cx+hw*.08:.0f},{top+hh*.12:.0f} {cx+hw*.5*a:.0f},{top+hh*.5*a:.0f}"/>'
    return s
def pine(x,y,s,c):
    return ''.join(f'<polygon fill="{c}" points="{x-s*(.22+.1*i):.0f},{y-s*(.75-.27*i):.0f} {x:.0f},{y-s*(1.15-.27*i):.0f} {x+s*(.22+.1*i):.0f},{y-s*(.75-.27*i):.0f}"/>' for i in range(3))+f'<rect x="{x-s*.04:.0f}" y="{y-s*.25:.0f}" width="{s*.08:.0f}" height="{s*.27:.0f}" fill="#3a2a22"/>'
def sun(x,y,r,c,glow=.35):
    return f'<circle cx="{x}" cy="{y}" r="{r*2.6}" fill="{c}" opacity="{glow*.35}"/><circle cx="{x}" cy="{y}" r="{r*1.7}" fill="{c}" opacity="{glow*.6}"/><circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def cloud(x,y,s,c='#fff',o=.85):
    return f'<g fill="{c}" opacity="{o}"><ellipse cx="{x}" cy="{y}" rx="{s}" ry="{s*.28}"/><circle cx="{x-s*.35}" cy="{y-s*.15}" r="{s*.3}"/><circle cx="{x+s*.12}" cy="{y-s*.28}" r="{s*.4}"/><circle cx="{x+s*.5}" cy="{y-s*.1}" r="{s*.24}"/></g>'
skies=[[(0,'#2b6cb8'),(1,'#d6ecf7')],[(0,'#3a2a6b'),(.55,'#e8667a'),(1,'#ffd28a')],[(0,'#0f1c44'),(1,'#4b5f9e')],[(0,'#ff9a56'),(1,'#ffe3a8')],[(0,'#57b8c9'),(1,'#f3f7d9')],[(0,'#7a5bb0'),(1,'#ffc3c9')]]
def mountains(r,w,h,v):
    sky=skies[v%6]; far=['#8fb1cf','#a4536f','#33427a','#d9825a','#7fb7b0','#8e6fb0'][v%6]; mid=['#4d7ea6','#6f3560','#222d5c','#a8573c','#3d8a85','#624a8c'][v%6]; near=['#22503f','#321c40','#111a38','#5e2e25','#1f5a50','#33285a'][v%6]
    s='<rect width="100%" height="100%" fill="url(#s)"/>'+sun(w*r.uniform(.2,.8),h*r.uniform(.2,.38),h*.06,['#fff6cf','#ffe2a0','#eef2ff','#fff3c4','#ffffff','#ffe9e0'][v%6])
    if v%6==0: s+=cloud(w*.25,h*.2,w*.09)+cloud(w*.75,h*.28,w*.07)
    s+=peaks(r,h*.72,h*.42,3,far,'#ffffff' if v%6 in(0,2,4,5) else '#ffe1c4',w,h)+ridge(r,h*.72,h*.07,60,mid,w,h)+ridge(r,h*.84,h*.05,60,near,w,h)
    for _ in range(16): s+=pine(r.uniform(0,w),h*r.uniform(.88,1.02),h*r.uniform(.1,.2),near)
    return grad('s',sky),s
def lake(r,w,h,v):
    d,s=mountains(r,w,h,v); y=h*.62
    d+=f'<clipPath id="t"><rect width="{w}" height="{y}"/></clipPath>'
    m='<rect width="100%" height="100%" fill="url(#s)"/>'+sun(w*.68,h*.24,h*.055,'#fff4cf')+peaks(r,y,h*.4,3,['#5f8fb8','#a4536f','#33427a','#c2714e','#4f9a94','#8e6fb0'][v%6],'#fff',w,y)+ridge(r,y-h*.03,h*.03,60,['#2b5d49','#4a2850','#18244c','#74382b','#23665b','#42336f'][v%6],w,y)
    s=f'<g clip-path="url(#t)">{m}</g><g transform="translate(0 {2*y}) scale(1 -1)" opacity=".62"><g clip-path="url(#t)">{m}</g></g>'
    s+=f'<rect y="{y}" width="{w}" height="{h-y}" fill="#0f3f63" opacity=".25"/>'
    for _ in range(26):
        x=r.uniform(0,w);yy=r.uniform(y+10,h); s+=f'<rect x="{x:.0f}" y="{yy:.0f}" width="{r.uniform(60,240):.0f}" height="4" rx="2" fill="#fff" opacity=".22"/>'
    return d,f'<rect width="100%" height="100%" fill="#1d4d70"/>'+s
def sea(r,w,h,v):
    sky=[[(0,'#2fa6d9'),(1,'#dff5fb')],[(0,'#43296b'),(.6,'#f0716a'),(1,'#ffcf7d')],[(0,'#ff8a5c'),(1,'#ffe9b0')]][v%3]; wa=[[(0,'#2aa7b8'),(1,'#0c5f86')],[(0,'#d9796a'),(1,'#33265c')],[(0,'#e79a6a'),(1,'#6a4a78')]][v%3]
    y=h*.52; s='<rect width="100%" height="100%" fill="url(#s)"/>'+sun(w*(.5 if v%3 else .78),h*(.4 if v%3 else .18),h*.08,'#fff3c9',.5)
    if v%3==0: s+=cloud(w*.3,h*.2,w*.1)+cloud(w*.58,h*.3,w*.06)
    s+=f'<rect y="{y}" width="{w}" height="{h-y}" fill="url(#w)"/>'
    for i in range(40):
        yy=y+(h-y)*(i/40)**1.4; s+=f'<rect x="{r.uniform(0,w*.8):.0f}" y="{yy:.0f}" width="{r.uniform(80,300):.0f}" height="{3+i*.12:.0f}" rx="2" fill="#fff" opacity=".2"/>'
    if v%2==0:
        bx=w*.42;by=h*.6;b=h*.2
        s+=f'<polygon fill="#fff" points="{bx},{by-b*1.3} {bx},{by-b*.1} {bx+b*.75},{by-b*.1}"/><polygon fill="#ff5e4d" points="{bx-b*.06},{by-b*1.1} {bx-b*.06},{by-b*.1} {bx-b*.5},{by-b*.1}"/><path fill="#22324d" d="M{bx-b*.7} {by} h{b*1.55} l{-b*.25} {b*.24} h{-b*1.05}z"/>'
    else:
        s+=f'<path fill="#f0d6a0" d="M0 {h} V{h*.86} Q{w*.4} {h*.76} {w} {h*.93} V{h}z"/>'
        px=w*.16; s+=f'<path d="M{px} {h*.9} q{w*.02} {-h*.3} {w*.09} {-h*.52}" stroke="#4a2f2a" stroke-width="{w*.016}" fill="none"/>'
        for a in range(0,360,45): s+=f'<path fill="#1d4a3c" transform="translate({px+w*.09} {h*.38}) rotate({a})" d="M0 0 Q{w*.07} {-h*.07} {w*.15} {h*.02} Q{w*.07} {-h*.015} 0 0z"/>'
    return grad('s',sky)+grad('w',wa),s
def city(r,w,h,v):
    night=v%2==0; sky=[(0,'#0d1138'),(.7,'#5b3a86'),(1,'#ff8f7a')] if night else [(0,'#6fb9e8'),(1,'#ffe9cf')]
    s='<rect width="100%" height="100%" fill="url(#s)"/>'
    if night:
        for _ in range(60): s+=f'<circle cx="{r.uniform(0,w):.0f}" cy="{r.uniform(0,h*.45):.0f}" r="{r.uniform(1.5,3.5):.1f}" fill="#fff" opacity=".8"/>'
        s+=sun(w*.76,h*.2,h*.06,'#fff3d6',.3)
    for layer,(c,lo,hi) in enumerate([('#4a3d86' if night else '#a9c4dc',.35,.6),('#221f55' if night else '#5f87ab',.2,.48)]):
        x=-20
        while x<w:
            bw=r.uniform(.05,.1)*w; bh=h*r.uniform(lo,hi); s+=f'<rect x="{x:.0f}" y="{h-bh:.0f}" width="{bw:.0f}" height="{bh:.0f}" fill="{c}"/>'
            if layer:
                yy=h-bh+24
                while yy<h-20:
                    xx=x+14
                    while xx<x+bw-24:
                        if r.random()<.55: s+=f'<rect x="{xx:.0f}" y="{yy:.0f}" width="14" height="20" fill="{"#ffd873" if night else "#eaf4fb"}" opacity="{r.uniform(.5,1):.2f}"/>'
                        xx+=28
                    yy+=40
            x+=bw+(4 if layer else 0)
    return grad('s',sky),s
def balloons(r,w,h,v):
    d,s=mountains(r,w,h,[0,3,5][v%3])
    for k in range(5):
        x=w*(.14+.18*k)+r.uniform(-30,30);y=h*r.uniform(.15,.5);R=h*r.uniform(.055,.12); c=r.choice(['#ff5e4d','#ffc52e','#21a3a3','#7a5bd0','#ff8fb1'])
        s+=f'<path fill="{c}" d="M{x-R} {y} a{R} {R} 0 0 1 {2*R} 0 q0 {R*.8} {-R*.75} {R*1.35} h{-R*.5} q{-R*.75} {-R*.55} {-R*.75} {-R*1.35}z"/><ellipse cx="{x}" cy="{y+R*.1}" rx="{R*.4}" ry="{R*1.05}" fill="#fff" opacity=".5"/><rect x="{x-R*.18}" y="{y+R*1.5}" width="{R*.36}" height="{R*.28}" rx="4" fill="#5a3a26"/>'
    return d,s
def flowers(r,w,h,v):
    bg=[('#dff2e1','#8cc79a'),('#fff1d6','#ffc887'),('#e6e4fb','#a99ce6'),('#ffe3e8','#f79fb2')][v%4]; s='<rect width="100%" height="100%" fill="url(#s)"/>'
    for k in range(9):
        x=w*(.06+.11*k)+r.uniform(-30,30);y=h*r.uniform(.22,.6);R=h*r.uniform(.07,.13);c=r.choice(['#ff5e6c','#ffb62e','#fff','#a45fd6','#ff8fb1'])
        s+=f'<path d="M{x} {y} Q{x+r.uniform(-60,60)} {(y+h)/2} {x+r.uniform(-40,40)} {h}" stroke="#2f7a4c" stroke-width="12" fill="none"/><ellipse cx="{x+30}" cy="{y+h*.24}" rx="60" ry="20" fill="#3d9660" transform="rotate(-30 {x+30} {y+h*.24})"/>'
        for a in range(0,360,45): s+=f'<ellipse cx="{x}" cy="{y-R*.62}" rx="{R*.3}" ry="{R*.52}" fill="{c}" transform="rotate({a} {x} {y})"/>'
        s+=f'<circle cx="{x}" cy="{y}" r="{R*.3}" fill="#ffd23f"/>'
    return grad('s',[(0,bg[0]),(1,bg[1])]),s
def coffee(r,w,h,v):
    t=['#d9a679','#7fb7b0','#f0c9b0','#9a7b9f'][v%4]; cup=['#fff','#ffd23f','#2f5d62','#fff'][v%4]; cx,cy=w*.5,h*.52;R=h*.27
    s=f'<rect width="100%" height="100%" fill="{t}"/>'
    for k in range(6): s+=f'<rect y="{h*k/6:.0f}" width="{w}" height="6" fill="#000" opacity=".08"/>'
    s+=f'<circle cx="{cx+18}" cy="{cy+26}" r="{R*1.45}" fill="#000" opacity=".15"/><circle cx="{cx}" cy="{cy}" r="{R*1.42}" fill="{cup}"/><circle cx="{cx}" cy="{cy}" r="{R*1.1}" fill="#000" opacity=".07"/><rect x="{cx+R*.8}" y="{cy-R*.14}" width="{R*.62}" height="{R*.28}" rx="{R*.14}" fill="{cup}" stroke="#000" stroke-opacity=".12" stroke-width="5"/><circle cx="{cx}" cy="{cy}" r="{R}" fill="{cup}" stroke="#000" stroke-opacity=".12" stroke-width="6"/><circle cx="{cx}" cy="{cy}" r="{R*.86}" fill="#6f4227"/><circle cx="{cx}" cy="{cy}" r="{R*.8}" fill="#8f5a34"/><path fill="#f6e3c5" d="M{cx} {cy+R*.5} C{cx-R*.9} {cy-R*.05} {cx-R*.4} {cy-R*.65} {cx} {cy-R*.22} C{cx+R*.4} {cy-R*.65} {cx+R*.9} {cy-R*.05} {cx} {cy+R*.5}z"/>'
    return '',s
def fruit(r,w,h,v):
    bg=['#ffd9c7','#ffe9a6','#cfeedd','#f9cfe0'][v%4]; s=f'<rect width="100%" height="100%" fill="{bg}"/>'
    for i in range(4):
        for j in range(3):
            x=w*(.14+.24*i)+(w*.06 if j%2 else 0);y=h*(.2+.3*j);R=h*.115; c=['#ff8a1f','#e8364f','#8bc53f','#ffcf24'][(v+i+j)%4 if v%2 else v%4]
            s+=f'<circle cx="{x+10}" cy="{y+14}" r="{R}" fill="#000" opacity=".12"/><circle cx="{x}" cy="{y}" r="{R}" fill="{c}"/><circle cx="{x}" cy="{y}" r="{R*.86}" fill="#fff" opacity=".85"/>'
            for a in range(0,360,45): s+=f'<path fill="{c}" transform="translate({x:.0f} {y:.0f}) rotate({a})" d="M0 {-R*.1} L{R*.24} {-R*.72} Q0 {-R*.86} {-R*.24} {-R*.72}z"/>'
    return '',s
def desert(r,w,h,v):
    s='<rect width="100%" height="100%" fill="url(#s)"/>'+sun(w*.7,h*.3,h*.09,'#fff1c2',.5)+ridge(r,h*.58,h*.05,50,'#e8a05c',w,h)+ridge(r,h*.7,h*.08,50,'#d9803f',w,h)+ridge(r,h*.86,h*.06,50,'#b45e30',w,h)
    for x,k in((.2,.3),(.82,.2)):
        X=w*x;Y=h*.9;S=h*k; s+=f'<g stroke="#2f6b4a" stroke-width="{S*.16}" stroke-linecap="round" fill="none"><path d="M{X} {Y} V{Y-S}"/><path d="M{X} {Y-S*.35} h{S*.3} v{-S*.32}"/><path d="M{X} {Y-S*.5} h{-S*.28} v{-S*.25}"/></g>'
    return grad('s',[[(0,'#49a7cf'),(1,'#ffe9c4')],[(0,'#e0566a'),(1,'#ffd08a')]][v%2]),s
def aurora(r,w,h,v):
    s='<rect width="100%" height="100%" fill="url(#s)"/>'
    for _ in range(90): s+=f'<circle cx="{r.uniform(0,w):.0f}" cy="{r.uniform(0,h*.7):.0f}" r="{r.uniform(1.5,3.5):.1f}" fill="#fff" opacity=".8"/>'
    for k,c in enumerate(['#3dffb0','#4ad8ff','#a66bff']):
        y=h*(.2+.1*k); s+=f'<path fill="{c}" opacity=".3" d="M0 {y} Q{w*.25} {y-h*.2} {w*.5} {y} T{w} {y-h*.05} V{y+h*.22} Q{w*.75} {y+h*.36} {w*.5} {y+h*.2} T0 {y+h*.24}z"/>'
    s+=peaks(r,h*.86,h*.3,4,'#22335f','#dfeaff',w,h)+ridge(r,h*.9,h*.03,50,'#0d1734',w,h)
    for _ in range(14): s+=pine(r.uniform(0,w),h*1.01,h*r.uniform(.1,.2),'#081026')
    return grad('s',[(0,'#071033'),(1,'#1f4a6e')]),s
kinds=[lake,sea,flowers,city,mountains,coffee,balloons,fruit,desert,aurora,sea,mountains]
for n in range(48):
    r=random.Random(100+n); f=kinds[n%12]; v=n//12+(n%12==10)+(2 if n%12==11 else 0)
    w,h=(H,W) if f in(city,aurora) and n//12%2 else (W,H)
    d,s=f(r,w,h,v)
    open(f'{out}/IMG_{2041+n}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{d}</defs>{s}</svg>')
