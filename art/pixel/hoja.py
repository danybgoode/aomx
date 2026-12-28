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
    # The game's copy: one coloured sheet per side, a one pixel gap so scaling never bleeds, and a still for icons and picking.
    if len(sys.argv)>2:
        import os,hashlib
        G=sys.argv[2]+'/assets/'; os.makedirs(G+'render/pixel',exist_ok=True); W=1024; x=y=h=0; gp={}
        for i in sorted(range(len(cells)),key=lambda i:-cells[i].shape[0]):
            H_,W_=cells[i].shape
            if x+W_+1>W: x=0; y+=h+1; h=0
            gp[i]=(x,y); x+=W_+1; h=max(h,H_)
        sheet=np.zeros((y+h,W),np.uint8)
        for i,c in enumerate(cells): X,Y=gp[i]; sheet[Y:Y+c.shape[0],X:X+c.shape[1]]=c
        still=taquero.frames('idle','SE')[0][0]; ox,oy=20,35; sw,sh=48,41; box=still.p[still.oy-oy:still.oy-oy+sh,still.ox-ox:still.ox-ox+sw]
        SLOT={n:i for i,n in enumerate(NAMES) if n}; assets=[]
        for side,ramp in(('blue','club'),('red','red')):
            lut=np.zeros((256,4),np.uint8)
            for i,n in enumerate(NAMES):
                if not n: continue
                q=SLOT[(ramp,min(3,n[1]))] if n[0] in('club','tela') else i; lut[i]=(*PAL[q],255)
            lut[0]=0
            for name,p in(('taquero_%s'%side,sheet),('taquero_%s_still'%side,box)): Image.fromarray(lut[p],'RGBA').save(G+'render/pixel/%s.png'%name,optimize=True)
            path='render/pixel/taquero_%s_still.png'%side
            assets.append(dict(id='px_unit_taquero_%s'%side,category='unit',path='res://assets/'+path,canvas=[sw,sh],pivot=[ox,oy],rights='project-original-procedural',runtime_use='match',export_sha256=hashlib.sha256(open(G+path,'rb').read()).hexdigest(),export_recipe='art/pixel/hoja.py'))
        # hit: when the blade lands, so the game can line it up with the damage.
        old=json.load(open(G+'pixel-pack.json'))['assets'] if os.path.exists(G+'pixel-pack.json') else []
        json.dump(dict(schema_version=1,pack='la-roma-pixel-art-v1',tile_ground_size=[48,24],assets=assets+[a for a in old if a['export_recipe']!='art/pixel/hoja.py'],actors=dict(taquero=dict(hit=385,acts={a:{s:[[int(v) for v in(*gp[i],w,h_,ox,oy,ms)] for i,w,h_,ox,oy,ms in L] for s,L in d.items()} for a,d in sp.items()}))),open(G+'pixel-pack.json','w'),separators=(',',':'))
