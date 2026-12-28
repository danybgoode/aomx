/* Glorieta runtime. The screen is one Uint8 of palette indices; mood, water, night and club colours
   are all palette work, which is exactly how the Godot shader will do it. */
async function Glorieta(cv, D, atlasURL, groundURL) {
  const W=640,H=360,CX=D.cx,CY=D.cy,reduce=matchMedia('(prefers-reduced-motion: reduce)').matches;
  const load=u=>new Promise((r,j)=>{const i=new Image;i.onload=()=>{const c=document.createElement('canvas');c.width=i.width;c.height=i.height;const x=c.getContext('2d',{willReadFrequently:true});x.drawImage(i,0,0);const d=x.getImageData(0,0,i.width,i.height).data,o=new Uint8Array(i.width*i.height);for(let k=0;k<o.length;k++)o[k]=d[k*4];r({d:o,w:i.width,h:i.height})};i.onerror=j;i.src=u});
  const [A,G]=await Promise.all([load(atlasURL),load(groundURL)]);
  const N=D.names.length, ix={}; D.names.forEach((n,i)=>ix[n]=i);
  const base=D.pal.map(h=>[0,2,4].map(k=>parseInt(h.substr(k,2),16)));
  const ramp=n=>D.names[n].replace(/\d+$/,''), lev=n=>+D.names[n].slice(-1);
  // ---- moods: every colour is regraded once, never per pixel
  const lum=c=>(c[0]*.3+c[1]*.59+c[2]*.11)/255, mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
  const grade=(c,{mul,shadow,sat=1,k=0})=>{const l=lum(c)*255;let o=c.map(v=>l+(v-l)*sat).map((v,i)=>v*mul[i]);return mix(o,shadow,k*(1-l/255)).map(v=>Math.max(0,Math.min(255,v)))};
  const MOOD={
    dia:{mul:[1,1,1],shadow:[60,40,90],k:0},
    dorada:{mul:[1.1,.9,.72],shadow:[96,30,96],k:.34,sat:1.06},
    lluvia:{mul:[.66,.76,.92],shadow:[34,40,84],k:.25,sat:.62},
    noche:{mul:[.36,.38,.74],shadow:[20,14,58],k:.5,sat:.8}};
  const GLOW=[[178,84,42],[236,146,52],[255,196,92],[255,238,170]], dark={noche:1,dorada:.55,lluvia:.8,dia:0};
  function table(m){const g=MOOD[m],amb=[],lit=[];for(let i=0;i<N;i++){let c=base[i]||[0,0,0];if(!i){amb.push(c);lit.push(c);continue}
    const r=ramp(i),l=lev(i);let a=grade(c,g);
    if(r=='glow'&&dark[m])a=mix(a,GLOW[l],dark[m]);
    if((r=='lamp'||r=='neon')&&m!='dia')a=mix(c,l?[255,246,200]:c,r=='lamp'?.5:0);
    amb.push(a);lit.push(m=='noche'||m=='lluvia'?mix(a,[Math.min(255,c[0]*1.05+14),c[1]*.86+6,c[2]*.62],m=='noche'?.82:.4):a)}return{amb,lit}}
  let mood='dorada',from=table(mood),to=from,mt=1; const L0=new Uint32Array(256),L1=new Uint32Array(256);
  const rgb=c=>(255<<24|c[2]<<16|c[1]<<8|c[0])>>>0; let club=null;
  function luts(t){const e=Math.round(mt*8)/8,cyc=Math.floor(t/130)%6,fl=(Math.floor(t/90)*7919%53)<2;
    for(let i=0;i<N;i++){let s=i,r=i?ramp(i):'';if(r=='wave')s=ix['wave'+((lev(i)+6-cyc)%6)];if(r=='neon'&&fl)s=ix.jaca0;
      L0[i]=rgb(mix(from.amb[s],to.amb[s],e));L1[i]=rgb(mix(from.lit[s],to.lit[s],e))}}
  // ---- framebuffer
  const F=new Uint8Array(W*H),M=new Uint8Array(W*H),SH=D.shade,S=D.sprites;
  const B4=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5];
  function put(n,f,x,y,flip,clubMap,block){const s=S[n].f[f%S[n].f.length],[sx,sy,w,h,ox,oy]=s;x=Math.round(x)-(flip?w-1-ox:ox);y=Math.round(y)-oy;
    for(let j=Math.max(0,-y);j<h&&y+j<H;j++){const q=(sy+j)*A.w+sx,p=(y+j)*W+x;for(let i=Math.max(0,-x);i<w&&x+i<W;i++){let c=A.d[q+(flip?w-1-i:i)];if(c){if(clubMap)c=clubMap[c]||c;F[p+i]=c;if(block)M[p+i]=0}}}}
  const px=(x,y,c)=>{x|=0;y|=0;if(x>=0&&y>=0&&x<W&&y<H)F[y*W+x]=c};
  const shadow=(x,y,rx,ry)=>{for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++)if((i/rx)**2+(j/ry)**2<=1){const X=Math.round(x)+i,Y=Math.round(y)+j;if(X>=0&&Y>=0&&X<W&&Y<H){const k=Y*W+X;F[k]=SH[F[k]]}}};
  const pool=(x,y,rx,ry,p=16)=>{x|=0;y|=0;for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++){const X=x+i,Y=y+j;if(X<0||Y<0||X>=W||Y>=H)continue;const d=(i/rx)**2+(j/ry)**2;if(d<1&&(1-d)*p*2.2>B4[(Y&3)*4+(X&3)])M[Y*W+X]=1}};
  const wx=(a,b)=>[CX+a-b,CY+(a+b)/2], iw=(x,y)=>[(y-CY)+(x-CX)/2,(y-CY)-(x-CX)/2];
  const CL={azul:null,rosa:'pink',verde:'teal',dorado:'gold'}; const clubMaps={};
  for(const k in CL)if(CL[k]){const m={};for(let l=0;l<4;l++)m[ix['club'+l]]=ix[CL[k]+l];clubMaps[k]=m}
  // ---- traffic: right-hand drive, counter-clockwise round Cibeles
  const RR=95,IN={A:[-1,0],B:[0,-1],a:[1,0],b:[0,1]};
  function route(i,o,far=420){const p=[],q=Math.sqrt(RR*RR-121),st={A:[-1,0,0,11],B:[0,-1,-11,0],a:[1,0,0,-11],b:[0,1,11,0]},ex={A:[-1,0,0,-11],B:[0,-1,11,0],a:[1,0,0,11],b:[0,1,-11,0]};
    const s=st[i],e=ex[o];for(let d=far;d>q+6;d-=4)p.push([s[0]*d+s[2],s[1]*d+s[3]]);
    let a0=Math.atan2(s[1]*q+s[3],s[0]*q+s[2]),a1=Math.atan2(e[1]*q+e[3],e[0]*q+e[2]);while(a1>=a0-.35)a1-=Math.PI*2;
    for(let a=a0;a>a1;a-=.04)p.push([Math.cos(a)*RR,Math.sin(a)*RR]);for(let d=q+6;d<far;d+=4)p.push([e[0]*d+e[2],e[1]*d+e[3]]);
    const out=[wx(...p[0])];let acc=0;for(let k=1;k<p.length;k++){const n=wx(...p[k]),l=out[out.length-1],dx=n[0]-l[0],dy=n[1]-l[1],dd=Math.hypot(dx,dy);if(dd>=2){const m=Math.floor(dd/2);for(let z=1;z<=m;z++)out.push([l[0]+dx*z/m,l[1]+dy*z/m])}}return out}
  const TR=[['taxi','A','b'],['pesero','B','a'],['vocho','b','B'],['taxi','a','A'],['moto','A','a'],['auto','B','b'],['taxi','b','b'],['moto','a','B']].map(([k,i,o],n)=>({k,p:route(i,o),s:0,wait:n*1900,stuck:0,v:k=='moto'?46:k=='pesero'?27:34}));
  for(const[k,i,o]of[['gas','a','b'],['fierro','b','a'],['basura','b','A']])TR.push({k,p:route(i,o),s:0,wait:Infinity,stuck:0,v:31,call:1});
  const BIG={pesero:1,gas:1,fierro:1,basura:1};
  const DIR=(dx,dy)=>{const a=Math.atan2(dy*1.35,dx)*180/Math.PI;return a>-22&&a<=22?'x1':a>22&&a<=66?'a1':a>66&&a<=114?'y1':a>114&&a<=158?'b1':a>158||a<=-158?'x-1':a>-158&&a<=-114?'a-1':a>-114&&a<=-66?'y-1':'b-1'};
  function drive(c,dt){if(c.wait>0){c.wait-=dt;return}const at=c.p[Math.min(c.p.length-1,c.s|0)],nx=c.p[Math.min(c.p.length-1,(c.s|0)+6)],pv=c.p[Math.max(0,(c.s|0)-5)];c.dx=nx[0]-pv[0];c.dy=nx[1]-pv[1];
    const l=Math.hypot(c.dx,c.dy)||1,ux=c.dx/l,uy=c.dy/l;let stop=false;
    for(const o of TR)if(o!==c&&o.x!=null&&o.wait<=0){const rx=o.x-at[0],ry=(o.y-at[1])*1.4,f=rx*ux+ry*uy,s=Math.abs(rx*uy-ry*ux);if(f>4&&f<(BIG[c.k]||BIG[o.k]?70:50)&&s<17)stop=true}
    for(const h of U){const rx=h.x-at[0],ry=(h.y-at[1])*1.4,f=rx*ux+ry*uy,s=Math.abs(rx*uy-ry*ux);if(f>6&&f<44&&s<14)stop=true}
    c.stuck=stop?c.stuck+dt:Math.max(0,c.stuck-dt*2);if(!stop||c.stuck>3200)c.s+=c.v*dt/2000;c.stop=stop;[c.x,c.y]=at;if(c.s>=c.p.length-8){c.s=0;c.wait=c.call?Infinity:1500+Math.random()*5000;c.x=null}}
  // ---- people: walkable grid + breadth-first search
  const GW=80,GH=60,cw=W/GW,ch=H/GH,blocked=new Uint8Array(GW*GH);
  for(let j=0;j<GH;j++)for(let i=0;i<GW;i++){const[a,b]=iw((i+.5)*cw,(j+.5)*ch);if(Math.hypot(a,b)<74||j<1||i<1||i>=GW-1||j>=GH-1||D.blocks.some(k=>a>k[0]&&a<k[1]&&b>k[2]&&b<k[3]))blocked[j*GW+i]=1}
  const cell=(x,y)=>Math.max(0,Math.min(GH-1,y/ch|0))*GW+Math.max(0,Math.min(GW-1,x/cw|0));
  const road=(x,y)=>{const[a,b]=iw(x,y);return Math.hypot(a,b)<118||Math.abs(a)<24||Math.abs(b)<24};
  function free(x,y){let c=cell(x,y);if(!blocked[c])return c;let best=-1,bd=1e9;for(let k=0;k<GW*GH;k++)if(!blocked[k]){const d=Math.hypot((k%GW+.5)*cw-x,((k/GW|0)+.5)*ch-y);if(d<bd){bd=d;best=k}}return best}
  function clear(x0,y0,x1,y1){const n=Math.ceil(Math.hypot(x1-x0,y1-y0)/3);for(let i=0;i<=n;i++)if(blocked[cell(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n)])return false;return true}
  function path(x0,y0,x1,y1){const s=free(x0,y0),g=free(x1,y1),prev=new Int32Array(GW*GH).fill(-1),q=[s];prev[s]=s;for(let h=0;h<q.length&&prev[g]<0;h++){const c=q[h],i=c%GW,j=c/GW|0;for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]){const n=(j+dy)*GW+i+dx;if(i+dx<0||i+dx>=GW||j+dy<0||j+dy>=GH||blocked[n]||prev[n]>=0)continue;if(dx&&dy&&(blocked[j*GW+i+dx]||blocked[(j+dy)*GW+i]))continue;prev[n]=c;q.push(n)}}
    if(prev[g]<0)return[];let p=[];for(let c=g;c!=s;c=prev[c])p.unshift([(c%GW+.5)*cw,((c/GW|0)+.5)*ch]);if(!blocked[cell(x1,y1)]&&p.length)p[p.length-1]=[x1,y1];
    const o=[];let cx=x0,cy=y0,i=0;while(i<p.length){let k=Math.min(p.length-1,i+30);while(k>i&&!clear(cx,cy,p[k][0],p[k][1]))k--;o.push(p[k]);[cx,cy]=p[k];i=k+1}return o}
  const U=[['taquero',356,328,1,[]],['godin',268,322,1,[[268,322],[284,324]]],['asamblea',196,166,1,[[196,166],[132,148]]],['barista',420,140,1,[[420,140],[352,126],[470,112]]],['mirrey',500,268,-1,[[500,268],[470,254]]],['influencer',456,346,-1,[]],['influencero',500,346,1,[]],['godin',150,250,1,[[150,250],[112,248]]],['barista',398,352,-1,[]],['campanero',34,300,1,[]]]
    .map(([n,x,y,f,loop],i)=>({n,x,y,flip:f<0,a:'idle',t:i*333,loop,li:0,next:2500+i*1700,p:[],club:i==7?'rosa':i==8?'verde':null}));
  let sel=U[0],order=null;
  const dur=(n,a)=>S[n+'_'+a].ms.reduce((q,v)=>q+v,0), fr=(n,t)=>{const m=S[n].ms;let q=t%m.reduce((a,b)=>a+b,0),i=0;while(q>=m[i]){q-=m[i];i++}return i};
  function live(u,dt){u.t+=dt;if(u.p.length){const[tx,ty]=u.p[0],dx=tx-u.x,dy=ty-u.y,d=Math.hypot(dx,dy*1.5),v=31*dt/1000;if(d<=v){u.x=tx;u.y=ty;u.p.shift();if(!u.p.length){u.a='idle';u.t=0;u.next=3500+Math.random()*4000}}else{u.x+=dx/d*v;u.y+=dy/d*v;if(Math.abs(dx)>1)u.flip=dx<0;const w=dy<-2&&Math.abs(dy)>Math.abs(dx)*.28?'back':'walk';if(u.a!=w){u.a=w}}}
    else if(u.a=='act'){if(u.t>=dur(u.n,'act')){u.a='idle';u.t=0}}
    else{u.next-=dt;if(u.next<0){u.next=4500+Math.random()*5000;if(Math.random()<.6||!u.loop.length||u===sel){u.a='act';u.t=0}else{u.li=(u.li+1)%u.loop.length;u.p=path(u.x,u.y,...u.loop[u.li])}}}}
  // ---- small life
  const PG=[...Array(9)].map((_,i)=>({x:275+i*13+(i%3)*4,y:308+(i*7%17),hx:275+i*13+(i%3)*4,hy:308+(i*7%17),t:i*210,f:0,vx:0,vy:0,flip:i%2}));
  const PET=[...Array(34)].map((_,i)=>({x:Math.random()*W,y:Math.random()*H,s:Math.random()*6,v:7+Math.random()*9}));
  const RN=[...Array(230)].map(()=>[Math.random()*W,Math.random()*H,Math.random()]);
  const dog={x:110,y:300,t:0,p:[],next:1500,flip:false};
  const w4=ix.white4,b4=ix.blue4,w3=ix.white3;
  function jets(t){for(let k=0;k<11;k++){const th=(.06+.88*k/10)*Math.PI,ox=CX+Math.cos(th)*58,oy=CY-13+Math.sin(th)*28,ex=CX+Math.cos(th)*35,ey=CY-24+Math.sin(th)*15;
      for(let i=0;i<26;i++){const u=i/25,x=ox+(ex-ox)*u,y=oy+(ey-oy)*u-4*17*u*(1-u);const q=(i-Math.floor(t/45)+k*3)%7;const c=(q+70)%7;if(c<5)px(x,y,c<2?w4:b4);if(c==1&&u>.5)px(x,y+1,b4)}
      const r=Math.floor(t/90+k)%4;for(let i=-r;i<=r;i++)if((i+r)%2==0)px(ex+i,ey-(r>1?0:1),w4)}
    for(const k of[-15,0,14]){const y0=CY-26+13*Math.sqrt(1-(k/26.4)**2)+2;for(let i=0;i<9;i++)px(CX+k+(i>4?1:0),y0+i,(i-Math.floor(t/60)+90)%4<3?w4:b4)}}
  function steam(x,y,t,n=3){for(let k=0;k<n;k++)for(let j=0;j<16;j++){const p=(t/70+k*11)%26,q=j;if(q>p||(q+k+(t/140|0))%4==0||j>10&&(j+(t/90|0))%2)continue;px(x+k*4+Math.sin((q+t/160)*.55+k)*2.2,y-q*1.5,q<5?w4:q<10?w3:ix.white2)}}
  function diamond(x,y,r,t,c1,c2){for(let i=0;i<=r;i++){for(const s of[-1,1])for(const q of[-1,1])if((i+(t/110|0))%5<4||r<9){px(x+s*i,y+q*Math.round((r-i)/2),c1);px(x+s*i,y+q*Math.round((r-i)/2)+1,c2)}}}
  let wet=0,cry=null;
  function draw(t,dt){
    F.set(G.d);M.fill(0);wet+=((mood=='lluvia'?1:0)-wet)*Math.min(1,dt/900);
    if(wet>.4)for(const[a,b,rx,ry]of[[-60,86,20,6],[92,-30,24,7],[180,6,26,7],[-6,-170,18,5],[-180,-4,24,6]]){const[x,y]=wx(a,b);for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++){const e=(i/rx)**2+(j/ry)**2+Math.sin(i*.5+a)*.09;if(e<wet){const X=x+i|0,Y=y+j|0,sr=(Y-2*j-14)*W+X;px(X,Y,e>wet-.12?ix.road4:(sr>0&&F[sr]!=F[Y*W+X]?ix.blue1:ix.road3))}}}
    const Q=[];for(const i of D.items){Q.push([i.d,()=>{put(i.s,i.n?Math.floor(t/190+i.x)%i.n:S[i.s].ms?fr(i.s,t):0,i.x,i.y,false,null,i.s!='lamp');if(i.s=='fountain')jets(t);
      if(i.s=='quesas')steam(i.x+8,i.y-22,t,2);if(i.s=='tortas')steam(i.x+16,i.y-30,t,2);
      if(i.s=='puesto'){put('trompo',fr('trompo',t),i.x-12,i.y-20);steam(i.x+6,i.y-24,t);if(mood!='dia'){px(i.x+2,i.y-34,ix.lamp1);px(i.x+3,i.y-34,ix.lamp1);px(i.x+2,i.y-33,ix.lamp1);px(i.x+3,i.y-33,ix.lamp1)}}}])}
    for(const c of TR)if(c.x!=null&&c.wait<=0){const d=DIR(c.dx,c.dy);Q.push([c.y+(c.k=='moto'?1:4),()=>{const bob=!c.stop&&Math.floor(t/170+c.v)%4==0?1:0;
      if(c.k=='moto'){shadow(c.x+2,c.y,17,3);put('repartidor_'+(c.stop?'idle':'walk'),fr('repartidor_'+(c.stop?'idle':'walk'),t),c.x,c.y+1,c.dx<0);if(mood=='noche')pool(c.x+(c.dx<0?-34:34),c.y,24,8)}
      else{shadow(c.x+5,c.y+1,BIG[c.k]?34:26,BIG[c.k]?15:11);put(c.k+'_'+d,0,c.x,c.y-bob+(d[0]=='x'||d[0]=='y'?6:0));const l=Math.hypot(c.dx,c.dy)||1;if(mood=='noche'||mood=='lluvia')pool(c.x+c.dx/l*46,c.y+c.dy/l*34,26,11)}}])}
    for(const u of U){Q.push([u.y,()=>{if(u===sel)diamond(Math.round(u.x),Math.round(u.y)-1,13,t,ix.blue3,ix.blue1);shadow(u.x+2,u.y-1,8,3);put(u.n+'_'+u.a,fr(u.n+'_'+u.a,u.t),u.x,u.y,u.flip,clubMaps[u===sel&&club?club:u.club])}])}
    Q.push([dog.y,()=>{shadow(dog.x+1,dog.y,8,2);const n=dog.p.length?'dogwalk':'dog';put(n,fr(n,t),dog.x,dog.y,dog.flip)}]);
    for(const[n,x,y]of[['dogsleep',470,324],['dogscratch',146,336],['dogsleep',250,336]])Q.push([y,()=>{shadow(x+1,y,9,2);const k=n=='dogscratch'&&t%5200>1500?'dog':n;put(k,fr(k,t+x*9),x,y,x>300)}]);
    for(const p of PG)if(!p.f)Q.push([p.y,()=>{shadow(p.x,p.y,4,1);put('pigeon',fr('pigeon',t+p.t*9),p.x,p.y,p.flip)}]);
    if(order&&t-order.t<700)Q.push([order.y-1,()=>diamond(order.x,order.y,Math.round(16-(t-order.t)/70),t,ix.blue4,ix.blue2)]);
    Q.sort((a,b)=>a[0]-b[0]);for(const q of Q)q[1]();
    put('laundry',fr('laundry',t),46,128);
    put('picado',fr('picado',t),194,230);put('picado',fr('picado',t+500),300,254);
    for(const p of PG)if(p.f)put('pigeonfly',fr('pigeonfly',t+p.t),p.x,p.y,p.vx<0);
    if(cry&&t-cry.t<4200){const o=cry.o,e=t-cry.t;if(o.x!=null){const X=Math.round(o.x),Y=Math.round(o.y)-(cry.up||46);for(let k=0;k<3;k++){const r=6+((e/60+k*7)%21);for(let a=-1;a<=1;a+=.9/r)for(const s of[-1,1]){const x=X+s*Math.cos(a*.8)*r,y=Y+Math.sin(a*.8)*r;px(x,y,ix.lamp1);px(x+s,y,ix.gold3)}}}}
    if(mood!='lluvia')for(const p of PET){px(p.x+Math.sin(t/700+p.s)*7,p.y,ix.jaca4);if((t/160+p.s|0)%3)px(p.x+Math.sin(t/700+p.s)*7+1,p.y+((t/200+p.s|0)%2),ix.jaca3)}
    if(wet>.05){const n=RN.length*wet|0;for(let k=0;k<n;k++){const r=RN[k],y=(r[1]+t*(.33+r[2]*.1))%(H+20)-10,x=((r[0]-t*.07-y*.18)%W+W)%W;for(let i=0;i<7;i++)px(x-i*.22|0,y+i,i<5?ix.blue3:b4)}
      for(let k=0;k<70*wet;k++){const s=(t/70+k*3.7),g=Math.floor(s/6),x=(g*197+k*89)%W,y=(g*131+k*53)%H,f=s%6|0;if(f<1)px(x,y,w4);else if(f<4){px(x-f,y-(f==1),b4);px(x+f,y-(f==1),b4)}}}
    if(mood!='dia'){for(const[x,y]of D.lamps){pool(x,y,52,25,mood=='dorada'?0:15);if(mood!='dorada')pool(x,y-42,15,15,14)}pool(CX+6,CY+96,60,32,16);if(mood=='noche'){pool(546,290,44,24,15);pool(552,262,26,24,13);pool(88,290,46,24,15);pool(94,258,34,24,12);pool(556,205,26,46,9);pool(CX,CY-6,80,42,13);pool(CX-2,CY-62,48,38,14);pool(290,82,46,28,13);pool(412,108,50,26,13)}}
    luts(t);const o=out;for(let k=0;k<o.length;k++)o[k]=M[k]?L1[F[k]]:L0[F[k]];
    bx.putImageData(img,0,0);
    ctx.imageSmoothingEnabled=false;ctx.drawImage(buf,cam,0,vw,H,0,0,cv.width,cv.height)}
  // ---- screen: whole-number scale only. Narrow screens crop and pan instead of shrinking.
  const buf=document.createElement('canvas');buf.width=W;buf.height=H;const bx=buf.getContext('2d'),img=bx.createImageData(W,H),out=new Uint32Array(img.data.buffer),ctx=cv.getContext('2d');let K=1,vw=W,cam=0;
  function fit(){const dpr=devicePixelRatio||1,w=Math.floor(cv.parentElement.clientWidth*dpr);K=Math.max(1,Math.floor(w/W));if(w<W*2&&w/dpr<620)K=Math.max(2,Math.round(dpr*1.15));vw=Math.min(W,Math.floor(w/K));cam=Math.max(0,Math.min(W-vw,cam||Math.round(CX+18-vw/2)));cv.width=vw*K;cv.height=H*K;cv.style.width=vw*K/dpr+'px';cv.style.height=H*K/dpr+'px';if(paused)draw(last,0)}
  let paused=false,last=0,prev=0,clock=0;const ro=new ResizeObserver(fit);
  function step(dt){clock+=dt;mt=Math.min(1,mt+dt/900);for(const c of TR)drive(c,dt);for(const u of U)live(u,dt);
    dog.next-=dt;if(dog.p.length){const[tx,ty]=dog.p[0],dx=tx-dog.x,dy=ty-dog.y,d=Math.hypot(dx,dy*1.5),v=38*dt/1000;if(d<=v)dog.p.shift();else{dog.x+=dx/d*v;dog.y+=dy/d*v;if(Math.abs(dx)>1)dog.flip=dx<0}}else if(dog.next<0){dog.next=4000+Math.random()*4000;const z=[[110,300],[200,344],[312,336],[250,330],[128,262]][Math.random()*5|0];dog.p=path(dog.x,dog.y,...z)}
    for(const p of PG){if(!p.f){const near=[...U.filter(u=>u.p.length),dog.p.length?dog:{x:-99,y:0}].some(o=>Math.hypot(o.x-p.x,(o.y-p.y)*1.6)<20);if(near){p.f=1;p.vx=(Math.random()-.5)*60;p.vy=-34-Math.random()*22;p.tt=0}}
      else{p.tt+=dt;const s=dt/1000;if(p.tt>1700){p.vx=(p.hx-p.x)*1.4;p.vy=(p.hy-p.y)*1.4;if(Math.hypot(p.hx-p.x,p.hy-p.y)<2.5){p.f=0;p.x=p.hx;p.y=p.hy}}p.x+=p.vx*s;p.y+=p.vy*s}}
    for(const p of PET){p.y+=p.v*dt/1000;p.x+=dt/260;if(p.y>H||p.x>W){p.y=-4;p.x=Math.random()*W}}}
  function loop(n){const dt=Math.min(60,n-prev||16);prev=n;if(!paused&&vis){step(dt);last=clock;draw(clock,dt)}requestAnimationFrame(loop)}
  let vis=true;new IntersectionObserver(e=>vis=e[0].isIntersecting).observe(cv);
  let drag=null;const pos=e=>{const r=cv.getBoundingClientRect();return[(e.clientX-r.left)/r.width*vw+cam,(e.clientY-r.top)/r.height*H]};
  const call=k=>{ // someone in the street makes themselves heard
    const c=TR.find(o=>o.k==k),bell=U.find(u=>u.n=='campanero');
    if(k=='campana'){const b=TR.find(o=>o.k=='basura');if(b.wait>0){b.s=58;b.wait=1200;b.stuck=0}bell.p=[];bell.a='act';bell.t=0;cry={o:bell,t:clock,up:22};U.filter(u=>u.n=='godin').forEach((u,i)=>{if(u!==sel){u.p=path(u.x,u.y,62+i*22,322-i*4);u.next=9000}});view(120)}
    else if(k=='quesas'){cry={o:{x:560,y:270},t:clock,up:26};view(500)}else if(k=='tortas'){cry={o:{x:104,y:262},t:clock,up:26};view(120)}
    else if(c){if(c.wait>0){c.s=c.call?62:60;c.wait=0;c.stuck=0;drive(c,40)}cry={o:c,t:clock};view(c.x)}
    if(paused)draw(last,0)},view=x=>{cam=Math.max(0,Math.min(W-vw,Math.round(x-vw/2)))};
  const API={call,say:()=>{},setMood(m){from={amb:from.amb.map((c,i)=>mix(c,to.amb[i],mt)),lit:from.lit.map((c,i)=>mix(c,to.lit[i],mt))};to=table(m);mood=m;mt=0;if(paused||reduce){mt=1;wet=m=='lluvia'?1:0;draw(last,0)}},setClub(c){club=c;if(paused)draw(last,0)},pause(p){paused=p},get paused(){return paused},act(){if(sel&&!sel.p.length){sel.a='act';sel.t=0}},put,ix,base,S,A,L0,W,H,TR,U,run(ms){for(let i=0;i<ms/40;i++)step(40);last=clock;draw(clock,40)}};
  cv.addEventListener('pointerdown',e=>{drag={x:e.clientX,c:cam,m:0}});
  cv.addEventListener('pointermove',e=>{if(drag&&vw<W){const d=e.clientX-drag.x;if(Math.abs(d)>6)drag.m=1;if(drag.m){cam=Math.max(0,Math.min(W-vw,Math.round(drag.c-d/cv.getBoundingClientRect().width*vw)));if(paused)draw(last,0)}}});
  addEventListener('pointerup',()=>setTimeout(()=>drag=null));
  cv.addEventListener('click',e=>{if(drag&&drag.m)return;const[x,y]=pos(e);let hit=null;for(const u of U)if(Math.abs(u.x-x)<13&&y<u.y+5&&y>u.y-36&&(!hit||u.y>hit.y))hit=u;
    if(hit){if(hit===sel&&!hit.p.length){hit.a='act';hit.t=0}sel=hit;API.say(hit.n)}else if(sel){sel.p=path(sel.x,sel.y,x,y);sel.next=6000;const k=sel.p[sel.p.length-1];if(k)order={x:Math.round(k[0]),y:Math.round(k[1]),t:clock}}});
  ro.observe(cv.parentElement);fit();for(let i=0;i<260;i++)step(50);last=clock;
  if(reduce)paused=true;draw(clock,40);requestAnimationFrame(loop);return API}
