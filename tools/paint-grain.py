"""Rebuild the seamless paper, block and impasto lookup maps for Godot.
Run Python 3 with numpy, scipy and Pillow. Data textures, never color-managed.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
dest=Path(__file__).resolve().parents[1]/'godot/assets'
N=768
r=np.random.default_rng(47512)
def noise(x,y=None):
    z=gaussian_filter(r.standard_normal((N,N)),(x,y if y else x),mode='wrap')
    return z/z.std()
def pack(name,*channels):
    data=np.stack(channels,-1)
    Image.fromarray(np.uint8(np.clip(data*255+.5,0,255))).save(dest/(name+'.png'))
# Cold press: coarse damp islands, papermaking wire, fibres and tooth.
sizing=.52*noise(23)+.43*noise(6)+.23*noise(2.1)+.15*noise(.8)
wool=.29*noise(.51,4)+.25*noise(4,.7)+.38*noise(.84)+.27*noise(.2)
fibre=.23*noise(2,12)+.19*noise(.4,4)+.08*noise(1)
pack('rag',.5+.236*sizing,.5+.285*wool,.5+.216*(.66*noise(3)+.25*noise(1)+.28*noise(11)),.5+fibre)
# Curled filbert strokes. Pack offset to the pickup point and a directional
# light/shadow pair across each raised rim. Keep bristle tracks on the stroke.
yy,xx=np.mgrid[:N,:N]
angle=.85*noise(67)+.38*noise(21)-.45
offset=np.zeros((2,N,N))
relief=.12*noise(.6)
tint=.5+.13*noise(2)
for j in range(10700):
    x,y=r.integers(0,N,2)
    theta=angle[y,x]+r.normal(0,.33)
    c,s=np.cos(theta),np.sin(theta)
    length=r.uniform(5.2,16.2)
    width=length*r.uniform(.18,.54)
    bend=r.uniform(-.44,.44)
    k=int(length+width+2)
    v,u=np.mgrid[-k:k+1,-k:k+1]
    a=(u*c+v*s)/length
    b=(-s*u+c*v)/width+bend*(a*a-.38)
    tooth=np.sin(b*width*3.7+.36*a)*.37+np.sin(b*width*1.84+a*.66)*.54
    d=np.sqrt((abs(a)+tooth*.108)**2+(b*(1.+a*.19))**2)
    hit=d<1.
    px,py=u[hit],v[hit]
    gx,gy=(x+px)%N,(y+py)%N
    offset[:,gy,gx]=np.array([-px,-py])*.026
    ridge=np.exp(-((d[hit]-.81)*7)**2)
    relief[gy,gx]=(ridge+.21*tooth[hit])*(.31-.68*(s-c)*b[hit]-.52*(s+c)*a[hit])+.104*tooth[hit]
    tint[gy,gx]=r.uniform(.1,.9)+.075*tooth[hit]
pack('filbert',.5+offset[0],.5+offset[1],.5+relief*.42,tint)
