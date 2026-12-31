"""Packs the crew for the game: python hoja.py ../../game writes, for each character, one coloured sheet per club
(a one pixel gap so scaling never bleeds), a still for icons and picking, and their part of pixel-pack.json.
python hoja.py --page OUT/ who writes the indexed sheet the review pages play: grey level = palette slot.
acts[action][side] = [[x, y, w, h, origin x, origin y, ms], ...]. W, SW and NW are mirrors of E, SE and NE."""
import sys,json,os,hashlib
from multiprocessing import Pool
from PIL import Image
import taquero,elenco,alebrije,trajinera
import fiestas                  # match day and the school visit add their own people to the passers-by
from px import *
SHOTS=('avion','aviso','molcajete','nota')
CREW=['taquero','alebrije','trajinera']+elenco.CREW
STREET=list(elenco.STREET)     # passers-by belong to no club: one sheet each
def cast(w): return (taquero.ACTS,385) if w=='taquero' else (alebrije.acts_alebrije(),alebrije.HIT) if w=='alebrije' else (trajinera.acts_trajinera(),trajinera.HIT) if w=='trajinera' else ({'idle':0},0) if w in SHOTS else elenco.acts(w)
def job(a):
    w,act,side=a
    return a,taquero.frames(act,side) if w=='taquero' else alebrije.frames_alebrije(act,side) if w=='alebrije' else trajinera.frames_trajinera(act,side) if w=='trajinera' else [(alebrije.stone(side,k) if w=='molcajete' else trajinera.nota(side,k) if w=='nota' else elenco.shot(w,side,k),90) for k in range(4)] if w in SHOTS else elenco.frames(w,act,side)
def pack(w,R,gap):
    seen={}; cells=[]; sp={}; W=1024
    for (who,a,s),fr in R.items():
        if who!=w: continue
        L=sp.setdefault(a,{}).setdefault(s,[])
        for cv,ms in fr:
            c=cv.crop(); k=(c.p.shape,c.p.tobytes())
            if k not in seen: seen[k]=len(cells); cells.append(c.p)
            L.append((seen[k],c.w,c.h,c.ox,c.oy,ms))
    pos={}; x=y=h=0
    for i in sorted(range(len(cells)),key=lambda i:-cells[i].shape[0]):
        H_,W_=cells[i].shape
        if x+W_+gap>W: x=0; y+=h+gap; h=0
        pos[i]=(x,y); x+=W_+gap; h=max(h,H_)
    img=np.zeros((y+h,W if w not in SHOTS else 512),np.uint8)
    for i,c in enumerate(cells): X,Y=pos[i]; img[Y:Y+c.shape[0],X:X+c.shape[1]]=c
    return img,{a:{s:[[int(v) for v in(*pos[i],cw,ch,ox,oy,ms)] for i,cw,ch,ox,oy,ms in L] for s,L in d.items()} for a,d in sp.items()}
def draw(ws):
    with Pool(4) as pool: return dict(pool.map(job,[(w,a,s) for w in ws for a in cast(w)[0] for s in taquero.SIDES],chunksize=4))
if __name__=='__main__':
    if sys.argv[1]=='--page':
        out,ws=sys.argv[2],sys.argv[3:]; R=draw(ws)
        for w in ws:
            img,acts=pack(w,R,0); Image.fromarray(img).save(out+w+'.png',optimize=True)
            json.dump(dict(pal=['%02x%02x%02x'%c for c in PAL],names=[('%s%d'%n) if n else '' for n in NAMES],shade=SHADE.tolist(),sprites=acts),open(out+w+'.json','w'),separators=(',',':'))
        sys.exit()
    G=sys.argv[1]+'/assets/'; os.makedirs(G+'render/pixel',exist_ok=True); R=draw([*CREW,*SHOTS,*STREET]); SLOT={n:i for i,n in enumerate(NAMES) if n}; assets=[]; actors={}
    for w in [*CREW,*SHOTS,*STREET]:
        sheet,acts=pack(w,R,1); actors[w]=dict(hit=cast(w)[1],acts=acts); files=[('',sheet)]
        if w in CREW:
            still=R[(w,'idle','SE')][0][0]; ox,oy,sw,sh=dict(bicitaxista=(27,44,58,56),alebrije=(27,58,56,62),trajinera=(29,58,62,64)).get(w,(20,35,48,41))
            files.append(('_still',still.p[still.oy-oy:still.oy-oy+sh,still.ox-ox:still.ox-ox+sw]))
        for side,ramp in((('street','club'),) if w in STREET else (('blue','club'),('red','red'))):
            lut=np.zeros((256,4),np.uint8)
            for i,n in enumerate(NAMES):
                if n: lut[i]=(*PAL[SLOT[(ramp,min(3,n[1]))] if n[0] in('club','tela') else i],255)
            lut[0]=0
            for tail,p in files: Image.fromarray(np.dstack([lut[p][...,:3],tag(p,True)]),'RGBA').save(G+'render/pixel/%s_%s%s.png'%(w,side,tail),optimize=True)
            if w in CREW:
                path='render/pixel/%s_%s_still.png'%(w,side)
                assets.append(dict(id='px_unit_%s_%s'%(w,side),category='unit',path='res://assets/'+path,canvas=[sw,sh],pivot=[ox,oy],rights='project-original-procedural',runtime_use='match',export_sha256=hashlib.sha256(open(G+path,'rb').read()).hexdigest(),export_recipe='art/pixel/hoja.py'))
        print(w,sheet.shape,sum(len(L) for d in acts.values() for L in d.values()),'frames',os.path.getsize(G+'render/pixel/%s_%s.png'%(w,'street' if w in STREET else 'blue'))//1024,'KB')
    # hit: when the blow lands, so the game can line it up with the damage.
    old=json.load(open(G+'pixel-pack.json'))['assets'] if os.path.exists(G+'pixel-pack.json') else []
    json.dump(dict(schema_version=1,pack='la-roma-pixel-art-v1',tile_ground_size=[48,24],assets=assets+[a for a in old if a['export_recipe']!='art/pixel/hoja.py'],actors=actors),open(G+'pixel-pack.json','w'),separators=(',',':'))
