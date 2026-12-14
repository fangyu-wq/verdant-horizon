"""Periodic celestial maps: cirrus, nebula, lunar marbling, and weighted point lights."""
from pathlib import Path
from PIL import Image
from scipy.ndimage import gaussian_filter
import numpy as np
from Coast import noise, sat, rng
ROOT=Path(__file__).resolve().parents[2]
n=1024
p=ROOT/'assets/Textures/Sky'
p.mkdir(exist_ok=True,parents=True)
b,m,g,r,d,f,t=(noise(x,n) for x in (275,126,66,29,12,5,2))
turb=.23*b+.17*m+.13*g+.08*r+.035*d+.021*f+.01*t
veil=sat(.44+turb+np.abs(m+g*r*.1)*.1)
neb=sat(.4+.19*g+.18*r+.08*d+.04*f+.022*t-.3*np.abs(m-.2))
luna=sat(.63+.093*m+.06*r+.07*d+.041*t-.14*(b>.05)+.025*f)
stars=np.zeros_like(t)
for count,size,value in ((15800,.4,.65),(1800,.7,1.55),(42,1.1,3.2)):
    q=np.zeros_like(stars)
    ids=rng.integers(n,size=(2,count))
    q[ids[0],ids[1]]=rng.uniform(.03,1.,count)
    stars+=gaussian_filter(q,size,mode='wrap')*size*size*5.5*value
Image.fromarray(np.uint8(255*sat(np.dstack([veil,neb,luna,stars])))).save(p/'Starlace.png',compress_level=5)
