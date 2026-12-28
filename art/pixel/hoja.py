"""Packs a character into one indexed sheet: python hoja.py OUT/ -> taquero.png (grey level = palette slot) + taquero.json.
json: pal, names, sprites[action][side] = [[x, y, w, h, origin x, origin y, ms], ...]. W, SW and NW are mirrors of E, SE and NE."""
import sys,json
from multiprocessing import Pool
from PIL import Image
import taquero
from px import *
def job(a): return a,taquero.frames(*a)
if __name__=='__main__':
    out=sys.argv[1]; jobs=[(a,s) for a in taquero.ACTS for s in taquero.SIDES]
    with Pool(4) as pool: R=dict(pool.map(job,jobs))
    seen={}; cells=[]; sp={}
    for (a,s),fr in R.items():
        L=sp.setdefault(a,{}).setdefault(s,[])
        for cv,ms in fr:
            c=cv.crop(); k=(c.p.shape,c.p.tobytes())
            if k not in seen: seen[k]=len(cells); cells.append(c.p)
            L.append((seen[k],c.w,c.h,c.ox,c.oy,ms))
    pos={}; W=1024; x=y=h=0
    for i in sorted(range(len(cells)),key=lambda i:-cells[i].shape[0]):
        H_,W_=cells[i].shape
        if x+W_>W: x=0; y+=h; h=0
        pos[i]=(x,y); x+=W_; h=max(h,H_)
    img=np.zeros((y+h,W),np.uint8)
    for i,c in enumerate(cells): X,Y=pos[i]; img[Y:Y+c.shape[0],X:X+c.shape[1]]=c
    Image.fromarray(np.dstack([img]*3)).save(out+'taquero.png',optimize=True)
    json.dump(dict(pal=['%02x%02x%02x'%c for c in PAL],names=[('%s%d'%n) if n else '' for n in NAMES],shade=SHADE.tolist(),sprites={a:{s:[[int(v) for v in (*pos[i],w,h_,ox,oy,ms)] for i,w,h_,ox,oy,ms in L] for s,L in d.items()} for a,d in sp.items()}),open(out+'taquero.json','w'),separators=(',',':'))
    print(len(cells),'drawings',sum(len(L) for d in sp.values() for L in d.values()),'frames',img.shape,'colours',len(np.unique(img))-1)
