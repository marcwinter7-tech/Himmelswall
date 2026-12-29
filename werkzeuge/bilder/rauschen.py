"""Baut assets/bilder/rauschen.png, die Körnung für Stein, Wiese und Wolken. Aufruf: python3 werkzeuge/bilder/rauschen.py assets/bilder/rauschen.png"""
import numpy as np, sys
from PIL import Image
N=256; r=np.random.default_rng(5)
fx=np.fft.fftfreq(N)*N; X,Y=np.meshgrid(fx,fx); K=np.hypot(X,Y)
def fbm(lo,hi,p):
    f=np.fft.fft2(r.normal(size=(N,N))); m=np.where((K>=lo)&(K<=hi),1/np.maximum(K,1)**p,0); a=np.real(np.fft.ifft2(f*m))
    o=np.argsort(np.argsort(a.ravel())).reshape(N,N)/(N*N-1); s=(a-a.mean())/a.std(); return np.clip(.5+s*.17,0,1)*.5+o*.5
def worley(n):
    p=[]; g=N/n
    for i in range(n):
        for j in range(n): p.append(((i+r.uniform(.12,.88))*g,(j+r.uniform(.12,.88))*g))
    p=np.array(p); yy,xx=np.mgrid[0:N,0:N]; d1=np.full((N,N),1e9); d2=d1.copy(); 
    for x,y in p:
        dx=np.abs(xx-x); dx=np.minimum(dx,N-dx); dy=np.abs(yy-y); dy=np.minimum(dy,N-dy); d=np.hypot(dx,dy)
        d2=np.where(d<d1,d1,np.minimum(d2,d)); d1=np.minimum(d1,d)
    return np.clip((d2-d1)/g*1.2,0,1)
im=np.stack([fbm(2,40,1.6),fbm(10,90,1.1),worley(9)],-1)
Image.fromarray((im*255).astype('uint8')).save(sys.argv[1])
