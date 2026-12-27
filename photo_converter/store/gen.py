"""Draws the Google Play pictures: icon, feature graphic and phone screenshots.

Run from anywhere: python3 store/gen.py [output folder]
Needs Google Chrome and ImageMagick. The font is the one packed in the app.
"""
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

STORE = Path(__file__).resolve().parent
APP = STORE.parent
OUT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else APP / 'android/fastlane/metadata/android'
FONT = APP / 'assets/fonts/Archivo.ttf'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

Y='#FFD21F';K='#17181A';W='#FFFFFF'

def svg(attrs, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" {attrs}>{body}</svg>'

def tile(x,y,s):
    r=s*.17
    def sc(c): return f'<circle cx="{x+s*.70}" cy="{y+s*.28}" r="{s*.10}" fill="{c}"/><path d="M{x-s*.05} {y+s*.92}L{x+s*.34} {y+s*.42}L{x+s*.56} {y+s*.70}L{x+s*.70} {y+s*.54}L{x+s*1.05} {y+s*.92}V{y+s*1.05}H{x-s*.05}Z" fill="{c}"/>'
    return f'<defs><clipPath id="r"><rect x="{x}" y="{y}" width="{s}" height="{s}" rx="{r}"/></clipPath><clipPath id="d"><path d="M{x+s*.62} {y}H{x+s}V{y+s}H{x+s*.38}Z"/></clipPath></defs><g clip-path="url(#r)"><rect x="{x}" y="{y}" width="{s}" height="{s}" fill="{K}"/>{sc(W)}<g clip-path="url(#d)"><rect x="{x}" y="{y}" width="{s}" height="{s}" fill="{W}"/>{sc(K)}</g></g>'
def stack(x,y,s):
    o=s*.13;r=s*.17;g=s*.045;b=''
    for i in (2,1): b+=f'<rect x="{x+o*i}" y="{y-o*i}" width="{s}" height="{s}" rx="{r}" fill="{K}"/><rect x="{x+o*(i-1)-g}" y="{y-o*(i-1)-g}" width="{s+2*g}" height="{s+2*g}" rx="{r+g}" fill="{Y}"/>'
    return b+tile(x,y,s)
s=296;x=(512-s*1.26)/2;y=x+s*.26
ICON=svg('width="512" height="512"', f'<rect width="512" height="512" fill="{Y}"/>{stack(x,y,s)}')

S=[('#A9D3E8','#F6E3B4','#3F7A5B','#28523F'),('#F3B48A','#FCE3A6','#7A4B66','#43304F'),('#C9DDF2','#FFFFFF','#8FA6BC','#5B748C'),('#8CC7C1','#F7F2D8','#D9B77E','#B58B4F'),('#5E7FB5','#F2C5B0','#2D3F68','#1B2743'),('#DDE8C9','#F7D774','#8FAE5D','#5C7F3B')]
def th(i,t):
    a,b,c,d=S[(i*5+i//3)%6];x=16+(i*23)%68;y=20+(i*7)%16;h=52+(i*11)%16
    return svg(f'width="{t}" height="{t}" viewBox="0 0 100 100" style="display:block"', f'<rect width="100" height="100" fill="{a}"/><circle cx="{x}" cy="{y}" r="{8+i%4*2}" fill="{b}"/><path d="M0 {h}L{25+i%5*6} {h-20}L{58+i%4*5} {h+4}L100 {h-12}V100H0z" fill="{c}"/><path d="M0 {h+20}Q40 {h+6} 100 {h+24}V100H0z" fill="{d}"/>')
P=[0,8,1,3,16,2,11,5,7,15,4,13,18,9,20,6,12,17,10,19]
def feature(l1,l2):
    t=116;g=12;q=''
    for r in range(5):
        for c in range(4):
            i=r*4+c
            ck=svg('style="position:absolute;right:9px;bottom:9px" width="38" height="38"', f'<circle cx="19" cy="19" r="19" fill="{K}"/><path d="M11 19.5l5.5 5.5L27 14" fill="none" stroke="{Y}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>') if i<11 else ''
            q+=f'<div style="position:absolute;left:{c*(t+g)}px;top:{r*(t+g)}px;width:{t}px;height:{t}px;border-radius:20px;overflow:hidden">{th(P[i],t)}{ck}</div>'
    chips=''.join(f'<span style="border:3px solid {K};border-radius:12px;padding:6px 14px">{v}</span>' for v in('HEIC','TIFF','PSD'))
    arrow=svg(f'width="44" height="28" fill="none" stroke="{K}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"','<path d="M4 14h34M27 4l11 10-11 10"/>')
    return f'<div style="position:relative;width:1024px;height:500px;overflow:hidden;background:{Y};color:{K}"><div style="position:absolute;left:72px;top:136px;font-weight:800;font-size:68px;line-height:.98;letter-spacing:-.035em;white-space:nowrap">{l1}<br>{l2}</div><div style="position:absolute;left:72px;top:312px;display:flex;gap:12px;align-items:center;font-weight:700;font-size:28px">{chips}{arrow}<span style="background:{K};color:{Y};border-radius:12px;padding:9px 17px">JPG</span></div><div style="position:absolute;left:640px;top:-64px">{q}</div></div>'

def screenshot(raw,l1,l2):
    title=f'<div style="position:absolute;left:0;top:0;width:1080px;height:330px;display:flex;align-items:center;justify-content:center;text-align:center;font-weight:800;font-size:82px;line-height:1.02;letter-spacing:-.03em;white-space:nowrap">{l1}<br>{l2}</div>'
    photo=f'<img src="{(STORE/"raw"/raw).as_uri()}" style="position:absolute;left:108px;top:330px;width:864px;height:1536px;border-radius:44px">'
    return f'<div style="position:relative;width:1080px;height:1920px;overflow:hidden;background:{Y};color:{K}">{title}{photo}</div>'

FEATURE={'en-US':('Convert a whole','batch of photos'),'vi':('Đổi cả loạt ảnh','trong một lần')}
SHOTS=[
    ('01-picker.png',{'en-US':('Convert hundreds','of photos at once'),'vi':('Đổi hàng trăm ảnh','trong một lần')}),
    ('02-formats.png',{'en-US':('Nine formats','to save in'),'vi':('Lưu thành','chín định dạng')}),
    ('03-options.png',{'en-US':('Pick the quality','you need'),'vi':('Chọn chất lượng','bạn cần')}),
    ('04-converting.png',{'en-US':('Keeps going in','the background'),'vi':('Tiếp tục đổi','khi chạy nền')}),
    ('05-done.png',{'en-US':('Your originals','stay untouched'),'vi':('Ảnh gốc','giữ nguyên vẹn')}),
]

def render(job):
    body,width,height,target,alpha=job
    target.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        page=Path(tmp)/'page.html';shot=Path(tmp)/'shot.png'
        page.write_text(f'<!DOCTYPE html><meta charset="utf-8"><style>@font-face{{font-family:Archivo;src:url("{FONT.as_uri()}");font-weight:100 900}}html,body{{margin:0;overflow:hidden}}body{{font-family:Archivo}}body>svg{{display:block}}</style>{body}',encoding='utf-8')
        # A window lower than this is not possible, so the picture is cut out below.
        subprocess.run([CHROME,'--headless=new','--disable-gpu','--hide-scrollbars','--no-first-run','--allow-file-access-from-files','--force-device-scale-factor=1','--virtual-time-budget=3000',f'--user-data-dir={tmp}/profile',f'--window-size={max(width,600)},{height+200}',f'--screenshot={shot}',page.as_uri()],check=True,capture_output=True,timeout=60)
        kind='PNG32' if alpha else 'PNG24'
        subprocess.run(['magick',str(shot),'-crop',f'{width}x{height}+0+0','+repage','-alpha','on' if alpha else 'off','-strip',f'{kind}:{target}'],check=True)
    return target

def jobs():
    for language,lines in FEATURE.items():
        images=OUT/language/'images'
        yield ICON,512,512,images/'icon.png',True
        yield feature(*lines),1024,500,images/'featureGraphic.png',False
        for raw,titles in SHOTS:
            yield screenshot(raw,*titles[language]),1080,1920,images/'phoneScreenshots'/raw,False

if __name__=='__main__':
    if not shutil.which('magick'): sys.exit('ImageMagick is missing')
    with ThreadPoolExecutor(3) as pool:
        for target in pool.map(render,list(jobs())): print(target)
