"""The Last Seed. A six-second kinetic plate for the submerged greenhouse.
All paths and line samples are periodic. Decode a portable 15 Hz fallback from the MP4.
"""
from functools import lru_cache
from math import sin,cos,pi,tau
from pathlib import Path
import subprocess as sp
from PIL import Image, ImageFont, ImageDraw, ImageFilter, ImageChops
import numpy as np

W,H=1280,720
dest=Path(__file__).resolve().parents[2]/"assets/Transmission"
rng=np.random.default_rng(7312)
particles=rng.random((728,4))
aqua=(79,242,229)
gold=(255,164,71)
paper=(222,254,231)
ink=(26,109,134)
muted=(84,178,184)
@lru_cache(maxsize=None)
def face(px,title=False):
    return ImageFont.truetype("C:/Windows/Fonts/"+("bahnschrift.ttf" if title else "consola.ttf"),px)

def label(draw,x,y,msg,px=15,tint=muted,title=False,anchor="ls"):
    draw.text((x,y),msg,font=face(px,title),fill=tint,anchor=anchor)

def surround(d,x,y,r,col,width=1,angles=None):
    box=(x-r,y-r,x+r,y+r)
    if angles is None: d.ellipse(box,outline=col,width=width)
    else: d.arc(box,angles[0],angles[1],fill=col,width=width)

def background():
    yy,xx=np.mgrid[0:H,0:W]
    s=np.exp(-((xx-615)**2+(yy-331)**2)/(302**2))
    im=Image.fromarray(np.stack((s*6+1,s*44+10,s*43+25),axis=-1).astype("uint8"))
    d=ImageDraw.Draw(im)
    for x in range(32,W,32):
        for y in range(24,H,32):
            d.rectangle((x,y,x+1,y+1),(7,64,82))
    for i in range(74):
        x=57+i*16
        d.line((x,41,x,51 if i%5==0 else 45),fill=ink)
        d.line((x,H-41,x,H-51 if i%5==0 else H-45),fill=ink)
    for x,y,k,h in [(48,40,1,1),(1232,40,-1,1),(48,680,1,-1),(1232,680,-1,-1)]:
        d.line([(x+k*32,y),(x,y),(x,y+h*32)],aqua,3)
        d.rectangle((min(x,x+6*k),min(y,y+h*6),max(x,x+6*k),max(y,y+h*6)),fill=paper)
    label(d,72,86,"A  R  K     /     0  7",20,paper,True)
    label(d,72,116,"BIOSPHERE  •  SEDIMENT  BAY",16)
    label(d,1200,96,"V A U L T    |    024-B",19,gold,True,"rs")
    label(d,72,630,"24.16° N    158.08° E",17)
    label(d,1198,630,"VII    :    STORAGE",17,muted,False,"rs")
    label(d,73,245,"REGISTRY     0007",18,gold)
    label(d,69,333,"SEED",98,paper,True)
    label(d,71,387,"B  A  N  K",51,aqua,True)
    d.line((74,410,289,410),ink,2)
    label(d,74,446,"GENOME ARCHIVE",18)
    label(d,74,474,"PRESERVE  /  RETURN",16)
    for y in (244,388,529):
        d.line((1000,y,1201,y),ink,2)
    label(d,1001,286,"GERMINATION",17)
    label(d,999,337,"R  E  A  D  Y",28,paper,True)
    label(d,1001,435,"DIVERSITY",17)
    label(d,999,497,"39 018",58,gold,True)
    for i in range(5): d.polygon([(1198-i*18,110),(1184-i*18,110),(1179-i*18,117),(1193-i*18,117)],fill=gold)
    return im

back=background()
def plate(k):
    phase=tau*k/180
    im=back.copy()
    d=ImageDraw.Draw(im)
    cx,cy=648,345
    for x,y,z,h in particles:
        r=49+288*z
        t=tau*(x+k/180*(1 if z>.48 else -1))
        x=cx+r*cos(t)
        y=cy+.798*r*sin(t)+h*19
        g=(.5+.5*cos(t+h*tau))
        d.ellipse((x,y,x+1.8,y+1.8),fill=(int(29*g),int(g*142+28),int(g*163+46)))
    for j,r in enumerate((219,238,257,261,275)):
        for i in range(6):
            a=i*60+j*132+phase*(57.2958 if j%2 else -57.2958)
            surround(d,cx,cy,r,gold if j==1 and i<2 else aqua if j==2 else ink,3 if j in (1,2) else 1,(a,a+42+j*3))
    for i in range(120):
        a=tau*i/120
        r=249 if i%10==0 else 244
        d.line((cx+241*cos(a),cy+241*sin(a),cx+r*cos(a),cy+r*sin(a)),aqua if i%5==0 else ink,2)
    # Optical section of the embryo, drawn from curved latitude and longitude lines.
    for j in range(19):
        y=(j/18.-.5)*pi*.935
        arc=[]
        for i in range(89):
            a=tau*i/88+phase
            r=cos(y)*(182-44*sin(y))
            arc.append((cx+r*cos(a),cy+sin(y)*198+sin(a)*r*.211))
        d.line(arc,(12,109,125),1)
    for j in range(16):
        arc=[]
        for i in range(53):
            y=(i/52.-.5)*pi
            a=tau*j/16+phase+.7*y
            r=cos(y)*(182-44*sin(y))
            arc.append((cx+r*cos(a),cy+sin(y)*198+sin(a)*r*.211))
        d.line(arc,(36,156,166),2)
    for j in range(3):
        pts=[]
        a=phase+tau*j/3
        for i in range(103):
            t=tau*i/102
            x,y=theta(t)
            pts.append((cx+x*cos(a)-y*sin(a),cy+x*sin(a)+y*cos(a)))
        d.line(pts,muted,1)
        x,y=pts[(17+j*10)]
        d.ellipse((x-4,y-4,x+4,y+4),fill=paper)
    # A helical crown of leaves, side veins tracing back to the rachis.
    for leaf in range(9):
        t=phase+leaf*2.39996
        z=sin(t)
        sign=cos(t)
        origin=cy+148-leaf*26
        length=149-4*leaf
        for vein in range(-7,8):
            path=[]
            for i in range(54):
                u=i/53
                a=sin(pi*u)**.89*vein/7
                x=length*u*sign+24*a*z
                y=-88*u**2-38*u-30*a*abs(sign)
                path.append((cx+x+12*sin((origin+y)/92+phase),origin+y))
            tint=gold if vein==0 else ((34,239,196) if z>.083 else (32,152,167))
            d.line(path,tint,4 if vein==0 else 2)
    d.line([(cx+12*sin(y/92+phase),y) for y in range(cy-121,cy+151)],paper,4)
    surround(d,cx,cy+149,12,gold,3)
    label(d,cx,667,"E   X      S   I   T   U       /       0   7",20,paper,True,"ms")
    for j in range(29):
        v=sin(phase*3+j*.406)
        d.line((1003+j*7,365,1003+j*7,358-14*v),gold,4)
    band=cy+sin(phase)*202
    d.line((363,band,935,band),aqua,1)
    for x in (359,939): d.ellipse((x-4,band-4,x+4,band+4),fill=paper)
    bloom=im.resize((640,360)).filter(ImageFilter.GaussianBlur(3.01)).resize((W,H))
    return ImageChops.add(im,bloom,1.23)

def theta(t):
    return 296*cos(t),107*sin(t)

def make():
    dest.mkdir(parents=True,exist_ok=True)
    ff=["ffmpeg","-v","error","-y"]
    video=dest/"Seedbank.mp4"
    proc=sp.Popen([*ff,"-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-framerate","30","-i","-",
                   "-an","-c:v","libx264","-threads","4","-pix_fmt","yuv420p","-crf","12",
                   # Random access after pausing outside the display volume. At most
                   # eleven pictures to reconstruct on a return to the screen.
                   "-g","12","-keyint_min","12","-sc_threshold","0","-bf","2",
                   "-movflags","+faststart",str(video)],stdin=sp.PIPE)
    try:
        for n in range(180):
            proc.stdin.write(plate(n).tobytes())
    finally:
        proc.stdin.close()
        if proc.wait(): raise RuntimeError("Seedbank film encode failed")
    sp.run([*ff,"-i",str(video),"-vf","fps=15,scale=640:360:flags=lanczos,tile=5x6",
            "-frames:v","3","-start_number","1",str(dest/"Seedbank%d.png")],check=True)
    for i in range(1,4):
        with Image.open(dest/f"Seedbank{i}.png") as im: assert im.size==(3200,2160)
        (dest/f"Seedbank{i}.xml").write_bytes(b'<texture><mipmap enable="false"/><srgb enable="true"/><filter mode="bilinear"/></texture>\n')

if __name__=="__main__": make()
