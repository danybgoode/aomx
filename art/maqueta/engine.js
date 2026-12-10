// Battle for La Roma · Maqueta art engine (owner-approved 2026-12-09).
// The procedural source of every Maqueta sprite: an isometric box renderer, the character rig,
// the 12 archetypes with three tiers, the rotating recorder (turnaround views) and the critters.
// Approved designs: artifacts hub laroma/2026-12-09-art-direction-iteration-1 and
// laroma/2026-12-09-character-turnarounds. Rendered to PNG by scripts/render-maqueta-art.mjs.
// Never edit exported PNGs by hand: change this file and re-render.
"use strict";
var MQ={walk:false,attack:false};
const TW=40,TH=20,ZH=22;
const FAC={regios:'#3d7bff',poblanos:'#ff4f45',oaxaquenos:'#9b4dff',veracruzanos:'#12b5a5'};
const FACN={regios:'Regios',poblanos:'Poblanos',oaxaquenos:'Oaxaqueños',veracruzanos:'Veracruzanos'};
function h2r(h){h=h.replace('#','');if(h.length===3)h=h.split('').map(c=>c+c).join('');const n=parseInt(h,16);return [(n>>16)&255,(n>>8)&255,n&255];}
function r2h(r){return '#'+r.map(v=>{v=Math.max(0,Math.min(255,Math.round(v)));return (v<16?'0':'')+v.toString(16);}).join('');}
function mix(a,b,t){const A=h2r(a),B=h2r(b);return r2h([A[0]+(B[0]-A[0])*t,A[1]+(B[1]-A[1])*t,A[2]+(B[2]-A[2])*t]);}
function rng(seed){return function(){seed|=0;seed=seed+0x6D2B79F5|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)/4294967296;};}

const BASE={grass:'#86c66b',plaza:'#efd8a8',street:'#5a6079',sidewalk:'#d9cbb5',board:'#2b2147',stone:'#e9dcc8',water:'#4cc9f0',
 cantera:'#ec9a8a',ochre:'#f0b44c',glass:'#7fd6d8',terracotta:'#dd6a3d',jacaranda:'#b991e8',trunk:'#6e4b3a',leaf:'#5fae5a',
 skin1:'#f2c9a1',skin2:'#c98e63',skin3:'#8e5b3c',pants:'#2f3553',white:'#fbf6ee',tarp:'#ff4fa3',taxi:'#ff5fa8',dark:'#1d1530',
 gold:'#ffc83a',tinaco:'#2c2c36',pool:'#38d0ff',bronze:'#5fa38a',window:'#33466e',lit:'#ffd479',metal:'#9aa3b5',moto:'#b8322d',
 trompo:'#d9532b',pineapple:'#ffd23f',hair:'#2a1d1a',brown:'#8a5a3b',neon:'#ff3fd0',plant:'#3f9e4f',cream:'#fff3dc',screen:'#cfe8ff',
 shoe:'#26202e',tire:'#22202a',rim:'#c9ced8',mouth:'#7a2e3a',blush:'#ff9db0',lens:'#bfe6ff',navy:'#24305e',lycra:'#1f2233',denim:'#3b5b9a',
 khaki:'#c9b48a',lona:'#2f7bff',brick:'#b5523b',wood:'#a8743f',cyan:'#4ff0ff',paper:'#fffdf4',blond:'#f0d27a',ginger:'#b5562b',grey:'#8d8f99'};

const STYLES={
 maqueta:{bg:['#211741','#3a2458'],outline:null,lw:0,bevel:true,shadow:true,slab:0.5,diecut:false,pal:{},shade:{top:['#fff4dc',0.2],right:['#3b2466',0.36]}},
 rotulo:{bg:['#fff3dc','#ffe6bf'],outline:'#1d1530',lw:1.1,bevel:false,shadow:true,slab:0.28,diecut:true,
   pal:{grass:'#74d16b',plaza:'#ffe2a6',street:'#4a5070',board:'#1d1530',cantera:'#ff8f7d',ochre:'#ffbb3a',glass:'#6fe0e2',terracotta:'#f0653a',jacaranda:'#c39cff',water:'#3fd3ff'},
   shade:{top:['#ffffff',0.14],right:['#2a1a4a',0.2]}}
};

function makeR(ctx,st,ox,oy,s0){
  const S=s0||1;
  const P=(x,y,z)=>[ox+(x-y)*TW/2, oy+(x+y)*TH/2-z*ZH];
  const R={P,st,ctx,sil:false,silColor:'#fff',silW:4,flash:0,rim:false,k:1};
  R.col=m=>{let c=m.charAt(0)==='#'?m:(st.pal[m]||BASE[m]||m);if(R.flash>0)c=mix(c,'#ffffff',Math.min(1,R.flash)*0.8);return c;};
  R.path=pts=>{ctx.beginPath();pts.forEach((p,i)=>{const s=P(p[0],p[1],p[2]);i?ctx.lineTo(s[0],s[1]):ctx.moveTo(s[0],s[1]);});ctx.closePath();};
  R.poly=(pts,fill,stroke)=>{
    R.path(pts);
    if(R.sil){ctx.fillStyle=R.silColor;ctx.fill();ctx.strokeStyle=R.silColor;ctx.lineWidth=R.silW*R.k;ctx.lineJoin='round';ctx.stroke();return;}
    ctx.fillStyle=fill;ctx.fill();
    if(typeof stroke==='string'){ctx.strokeStyle=stroke;ctx.lineWidth=0.6*R.k;ctx.stroke();}
    else if(st.outline&&stroke!==false){ctx.strokeStyle=st.outline;ctx.lineWidth=st.lw*R.k;ctx.lineJoin='round';ctx.stroke();}
    else{ctx.strokeStyle=fill;ctx.lineWidth=0.5;ctx.stroke();}
  };
  R.shades=m=>{const c=R.col(m);return {left:c,top:mix(c,st.shade.top[0],st.shade.top[1]),right:mix(c,st.shade.right[0],st.shade.right[1])};};
  R.box=(x,y,z,w,d,h,m,o)=>{
    o=o||{};const s=R.shades(m);
    R.poly([[x,y+d,z],[x+w,y+d,z],[x+w,y+d,z+h],[x,y+d,z+h]],s.left);
    R.poly([[x+w,y,z],[x+w,y+d,z],[x+w,y+d,z+h],[x+w,y,z+h]],s.right);
    R.poly([[x,y,z+h],[x+w,y,z+h],[x+w,y+d,z+h],[x,y+d,z+h]],o.top?R.shades(o.top).top:s.top);
    if(!R.sil&&st.bevel&&h>0.03&&w>0.08){const a=P(x,y+d,z+h),b=P(x+w,y+d,z+h),c=P(x+w,y,z+h);ctx.strokeStyle='rgba(255,250,235,.55)';ctx.lineWidth=0.6*R.k;ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(b[0],b[1]);ctx.lineTo(c[0],c[1]);ctx.stroke();
      if(R.rim){const e=P(x+w,y+d,z),f=P(x+w,y+d,z+h);ctx.strokeStyle='rgba(255,214,160,.55)';ctx.beginPath();ctx.moveTo(e[0],e[1]);ctx.lineTo(f[0],f[1]);ctx.stroke();}}
    return {x,y,z,w,d,h};
  };
  R.face=(b,f,u0,v0,u1,v1,m,dim)=>{
    if(R.sil)return;let c=R.col(m),pts;
    if(f==='y')pts=[[b.x+u0*b.w,b.y+b.d,b.z+v0*b.h],[b.x+u1*b.w,b.y+b.d,b.z+v0*b.h],[b.x+u1*b.w,b.y+b.d,b.z+v1*b.h],[b.x+u0*b.w,b.y+b.d,b.z+v1*b.h]];
    else if(f==='x'){pts=[[b.x+b.w,b.y+u0*b.d,b.z+v0*b.h],[b.x+b.w,b.y+u1*b.d,b.z+v0*b.h],[b.x+b.w,b.y+u1*b.d,b.z+v1*b.h],[b.x+b.w,b.y+u0*b.d,b.z+v1*b.h]];c=mix(c,st.shade.right[0],st.shade.right[1]*0.6);}
    else pts=[[b.x+u0*b.w,b.y+v0*b.d,b.z+b.h],[b.x+u1*b.w,b.y+v0*b.d,b.z+b.h],[b.x+u1*b.w,b.y+v1*b.d,b.z+b.h],[b.x+u0*b.w,b.y+v1*b.d,b.z+b.h]];
    if(dim)c=mix(c,'#000000',dim);
    R.poly(pts,c,false);
  };
  R.both=(b,u0,v0,u1,v1,m)=>{R.face(b,'y',u0,v0,u1,v1,m);R.face(b,'x',u0,v0,u1,v1,m);};
  R.text=(b,f,txt,u,v,px,color)=>{if(R.sil)return;const p=f==='y'?P(b.x+u*b.w,b.y+b.d,b.z+v*b.h):P(b.x+b.w,b.y+u*b.d,b.z+v*b.h);ctx.save();ctx.translate(p[0],p[1]);ctx.transform(1,f==='y'?0.5:-0.5,0,1,0,0);ctx.font='900 '+px+'px "Arial Black",Impact,sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillStyle=R.col(color||'dark');ctx.fillText(txt,0,0);ctx.restore();};
  R.shadow=(x,y,rx,a)=>{if(R.sil||!st.shadow)return;const s=P(x,y,0);ctx.fillStyle='rgba(25,12,45,'+(a||0.28)+')';ctx.beginPath();ctx.ellipse(s[0],s[1],rx*TW/2,rx*TH/2,0,0,7);ctx.fill();};
  R.ring=(x,y,r,color,lw)=>{if(R.sil)return;const s=P(x,y,0.01);ctx.strokeStyle=color;ctx.lineWidth=lw||1.6;ctx.beginPath();ctx.ellipse(s[0],s[1],r*TW/2,r*TH/2,0,0,7);ctx.stroke();};
  R.glow=(x,y,z,r,color)=>{if(R.sil)return;const s=P(x,y,z);const g=ctx.createRadialGradient(s[0],s[1],0,s[0],s[1],r);g.addColorStop(0,color);g.addColorStop(1,'rgba(0,0,0,0)');ctx.fillStyle=g;ctx.fillRect(s[0]-r,s[1]-r,2*r,2*r);};
  R.line=(a,b,color,w)=>{if(R.sil)return;const p=P(a[0],a[1],a[2]),q=P(b[0],b[1],b[2]);ctx.strokeStyle=R.col(color);ctx.lineWidth=w||1;ctx.beginPath();ctx.moveTo(p[0],p[1]);ctx.lineTo(q[0],q[1]);ctx.stroke();};
  R.dot=(x,y,z,r,color)=>{if(R.sil)return;const s=P(x,y,z);ctx.fillStyle=R.col(color);ctx.beginPath();ctx.arc(s[0],s[1],r,0,7);ctx.fill();};
  return R;
}

/* ================= PERSON RIG ================= */
function person(R,cx,cy,z0,team,o,t){
  o=o||{};t=t||0;const s=o.s||1,ph=o.phase||0;
  const bob=o.still?0:Math.sin((t+ph)*6)*0.012;
  const blink=((t+ph*1.7)%3.4)<0.13;
  const bx=(x,y,z,w,d,h,m)=>R.box(cx+x*s,cy+y*s,z0+z*s,w*s,d*s,h*s,m);
  if(MQ.suit){o=Object.assign({},o,{trim:'gold',collar:'white',pants:'#1d1b26'});}
  const shirt=o.shirt||team,pants=o.pants||'pants',skin=o.skin||'skin1',hc=o.hairc||'hair',armc=o.sleeve||shirt;
  const lh=o.noLegs?0:(o.seated?0.14:0.3);
  if(!o.noLegs){
    if(o.seated){bx(-0.12,-0.12,0,0.24,0.24,lh,pants);bx(0.1,-0.11,0,0.1,0.09,0.06,'shoe');bx(-0.11,0.1,0,0.09,0.1,0.06,'shoe');}
    else{const st=(o.walk||MQ.walk)?Math.sin((t+ph)*11)*0.035:0;
      bx(0.0,-0.11,Math.max(0,st),0.1,0.1,0.06,'shoe');bx(0.0,-0.11,0.06+Math.max(0,st),0.1,0.1,lh-0.06,pants);
      bx(-0.11,0.0,Math.max(0,-st),0.1,0.1,0.06,'shoe');bx(-0.11,0.0,0.06+Math.max(0,-st),0.1,0.1,lh-0.06,pants);}
  }
  const tz=lh+bob;
  if(o.back)o.back({tz:z0+tz*s,s});
  const torso=bx(-0.13,-0.13,tz,0.26,0.26,0.33,shirt);
  if(o.vest){R.face(torso,'y',0,0,0.62,1,o.vest);R.face(torso,'x',0,0,0.62,1,o.vest);}
  if(o.apron){R.both(torso,0.12,0,0.96,0.78,o.apron);R.both(torso,0.12,0.74,0.96,0.8,'dark');}
  if(o.stripe){R.both(torso,0,0.42,1,0.56,o.stripe);}
  if(o.trim){R.both(torso,0,0,1,0.12,o.trim);R.both(torso,0,0.88,1,1,o.trim);}
  if(o.collar){R.both(torso,0.55,0.86,1,1,o.collar);}
  if(o.tie){R.both(torso,0.84,0.12,1,0.95,o.tie);}
  if(o.chain){R.both(torso,0.45,0.72,1,0.8,'gold');R.face(torso,'y',0.88,0.58,1,0.74,'gold');}
  if(o.lanyard){R.face(torso,'y',0.72,0.5,0.77,1,o.lanyard);R.face(torso,'y',0.6,0.32,0.9,0.52,'white');R.face(torso,'y',0.64,0.36,0.74,0.46,o.lanyard);}
  if(o.logo){R.face(torso,'y',0.3,0.5,0.6,0.75,o.logo);}
  if(o.towel){bx(-0.14,-0.14,tz+0.27,0.12,0.28,0.09,'white');}
  // arms
  let HL,HR;const pl=o.armL||'down',pr=(MQ.attack&&(o.armR||'down')==='down')?'fwd':(o.armR||'down');
  const tat=o.tattoo;
  if(pl==='down'){const a=bx(-0.05,0.13,tz+0.07,0.1,0.07,0.24,armc);if(tat)R.face(a,'y',0.15,0.1,0.85,0.9,tat);bx(-0.04,0.135,tz,0.08,0.06,0.07,skin);HL=[cx,cy+0.2*s,z0+(tz+0.03)*s];}
  else if(pl==='fwd'){bx(-0.05,0.13,tz+0.21,0.1,0.15,0.09,armc);bx(-0.04,0.28,tz+0.21,0.08,0.07,0.08,skin);HL=[cx,cy+0.33*s,z0+(tz+0.25)*s];}
  else{bx(-0.05,0.13,tz+0.3,0.1,0.07,0.24,armc);bx(-0.04,0.135,tz+0.54,0.08,0.06,0.07,skin);HL=[cx,cy+0.17*s,z0+(tz+0.6)*s];}
  // head
  const hz=tz+0.33;
  const hb=(x,y,z,w,d,h)=>bx(x,y,hz+z,w,d,h,hc);
  const hs=o.hair||'short';
  if(hs!=='none'&&hs!=='buzz'){const bh=hs==='hipony'?0.12:0.22,bz=hs==='hipony'?0.2:0.1;hb(-0.175,-0.175,bz,0.07,0.35,bh);hb(-0.175,-0.175,bz,0.35,0.07,bh);}
  if(hs==='long'){hb(-0.18,-0.18,-0.16,0.08,0.36,0.3);hb(-0.18,-0.18,-0.16,0.36,0.08,0.3);}
  if(hs==='ponytail'){hb(-0.27,-0.05,0.02,0.09,0.1,0.26);}
  if(hs==='bun'){hb(-0.27,-0.07,0.26,0.12,0.14,0.14);}
  if(hs==='hipony'){hb(-0.26,-0.06,0.22,0.11,0.12,0.16);hb(-0.33,-0.06,0.04,0.09,0.11,0.22);bx(-0.335,-0.065,hz+0.0,0.1,0.12,0.07,o.tips||hc);}
  const head=bx(-0.16,-0.16,hz,0.32,0.32,0.3,skin);
  // face
  if(o.tired){R.both(head,0.47,0.33,0.68,0.39,mix(R.col(skin),'#5a3a6a',0.4));}
  if(o.blush){R.both(head,0.22,0.3,0.4,0.4,'blush');}
  if(o.shades){R.both(head,0.32,0.42,1,0.66,'dark');R.both(head,0.5,0.56,0.6,0.62,'#9fd8ff');}
  else{
    if(o.glasses){R.both(head,0.42,0.36,0.74,0.66,'dark');R.both(head,0.45,0.39,0.71,0.63,'lens');}
    const ev=blink?[0.49,0.53]:[0.42,0.6];
    R.both(head,0.5,ev[0],0.66,ev[1],'dark');
    if(!blink)R.both(head,0.5,ev[1]-0.06,0.56,ev[1],'white');
  }
  R.both(head,0.46,0.69,0.7,0.74,o.brow||hc);
  if(o.beard){R.both(head,0.2,0,1,0.3,hc);}
  if(o.mustache){R.both(head,0.66,0.28,1,0.37,hc);}
  else R.both(head,0.82,0.2,1,0.25,o.mouth||'mouth');
  // hair top
  if(hs==='short'||hs==='long'||hs==='ponytail'||hs==='bun'||hs==='hipony'){hb(-0.175,-0.175,0.27,0.35,0.35,0.07);R.both(head,0.05,0.82,0.55,1,hc);}
  else if(hs==='slick'){hb(-0.175,-0.175,0.27,0.35,0.35,0.1);hb(0.02,-0.05,0.33,0.16,0.18,0.06);R.both(head,0.05,0.84,0.4,1,hc);}
  else if(hs==='curly'){hb(-0.18,-0.18,0.25,0.36,0.36,0.08);[[-0.17,-0.17],[0.02,-0.17],[-0.17,0.02],[0.02,0.02]].forEach((p,i)=>hb(p[0],p[1],0.33,0.15,0.15,0.06+(i%2)*0.03));R.both(head,0.05,0.8,0.7,1,hc);}
  else if(hs==='messy'){hb(-0.175,-0.175,0.27,0.35,0.35,0.07);hb(-0.1,-0.02,0.33,0.07,0.07,0.07);hb(0.04,-0.12,0.33,0.07,0.07,0.05);hb(-0.12,0.08,0.33,0.06,0.06,0.06);R.both(head,0.05,0.8,0.6,1,hc);}
  else if(hs==='buzz'){hb(-0.165,-0.165,0.27,0.33,0.33,0.04);}
  // hats
  const hat=o.hat,hcol=o.hatc||team;let hatBox=null;
  if(hat==='helmet'){hatBox=bx(-0.185,-0.185,hz+0.18,0.37,0.37,0.16,hcol);R.both(hatBox,0.55,0,1,0.4,'dark');R.both(hatBox,0.0,0.55,0.5,0.7,'white');if(o.mirror)bx(0.19,-0.2,hz+0.22,0.03,0.05,0.12,'rim');}
  else if(hat==='cap'){hatBox=bx(-0.175,-0.175,hz+0.25,0.35,0.35,0.09,hcol);if(o.capBack)bx(-0.3,-0.12,hz+0.25,0.13,0.24,0.03,hcol);else bx(0.17,-0.12,hz+0.25,0.14,0.24,0.03,hcol);}
  else if(hat==='beanie'){hatBox=bx(-0.18,-0.18,hz+0.22,0.36,0.36,0.14,hcol);R.both(hatBox,0,0,1,0.35,mix(R.col(hcol),'#ffffff',0.2));}
  else if(hat==='paper'){hatBox=bx(-0.15,-0.15,hz+0.27,0.3,0.3,0.12,'white');R.both(hatBox,0,0.45,1,0.55,'#d9d2c0');}
  else if(hat==='hard'){bx(-0.21,-0.21,hz+0.24,0.42,0.42,0.04,'gold');hatBox=bx(-0.16,-0.16,hz+0.27,0.32,0.32,0.1,'gold');}
  else if(hat==='bandana'){R.both(head,0,0.72,1,0.86,hcol);bx(-0.24,-0.04,hz+0.17,0.08,0.08,0.08,hcol);}
  else if(hat==='bucket'){bx(-0.22,-0.22,hz+0.25,0.44,0.44,0.03,hcol);hatBox=bx(-0.15,-0.15,hz+0.27,0.3,0.3,0.1,hcol);}
  if(o.headset){bx(-0.18,0.1,hz+0.1,0.06,0.08,0.12,'dark');bx(-0.02,0.16,hz+0.08,0.16,0.03,0.03,'dark');}
  // right arm last (front-right)
  if(pr==='down'){const a=bx(0.13,-0.05,tz+0.07,0.07,0.1,0.24,armc);if(tat)R.face(a,'x',0.1,0.1,0.9,0.9,tat);bx(0.135,-0.04,tz,0.06,0.08,0.07,skin);HR=[cx+0.2*s,cy,z0+(tz+0.03)*s];}
  else if(pr==='fwd'){bx(0.13,-0.05,tz+0.21,0.15,0.1,0.09,armc);bx(0.28,-0.04,tz+0.21,0.07,0.08,0.08,skin);HR=[cx+0.33*s,cy,z0+(tz+0.25)*s];}
  else{bx(0.13,-0.05,tz+0.3,0.07,0.1,0.24,armc);bx(0.135,-0.04,tz+0.54,0.06,0.08,0.07,skin);HR=[cx+0.17*s,cy,z0+(tz+0.6)*s];}
  return {torso,head,HL,HR,top:z0+(hz+0.32)*s,tz:z0+tz*s,hz:z0+hz*s,s};
}

/* ================= vehicles & props ================= */
function wheel(R,x,y,z,r,t){const b=R.box(x-r,y,z,2*r,0.05,2*r,'tire');const k=((t*9)|0)%2;if(k)R.face(b,'y',0.12,0.45,0.88,0.55,'rim');else R.face(b,'y',0.45,0.12,0.55,0.88,'rim');R.face(b,'y',0.4,0.4,0.6,0.6,'rim');return b;}
function bike(R,cx,cy,frame,t,o){o=o||{};
  wheel(R,cx-0.36,cy-0.02,0,0.15,t);
  R.box(cx-0.3,cy-0.015,0.17,0.52,0.03,0.035,frame);R.box(cx-0.22,cy-0.015,0.17,0.035,0.03,0.2,frame);R.box(cx+0.16,cy-0.015,0.17,0.035,0.03,0.24,frame);
  R.box(cx-0.26,cy-0.05,0.37,0.14,0.1,0.03,'dark');
  if(o.basket){const b=R.box(cx+0.26,cy-0.1,0.3,0.16,0.2,0.12,'wood');R.face(b,'y',0,0.4,1,0.5,'dark',0.2);}
  if(o.bottle)R.box(cx-0.04,cy+0.02,0.22,0.05,0.05,0.1,'cyan');
}
function bikeFront(R,cx,cy,t){wheel(R,cx+0.3,cy-0.02,0,0.15,t);R.box(cx+0.18,cy-0.15,0.42,0.03,0.3,0.03,'metal');}
function moto(R,cx,cy,team,t,o){o=o||{};
  wheel(R,cx-0.42,cy-0.03,0,0.13,t);
  const body=R.box(cx-0.34,cy-0.13,0.12,0.66,0.26,0.2,o.color||'moto');
  if(o.led){const on=((t*4)|0)%2;R.face(body,'y',0,0.05,1,0.2,on?'cyan':'neon');R.face(body,'x',0,0.05,1,0.2,on?'neon':'cyan');R.glow(cx,cy+0.1,0.05,16,on?'rgba(79,240,255,.35)':'rgba(255,63,208,.35)');}
  R.box(cx-0.22,cy-0.1,0.32,0.32,0.2,0.05,'dark');
  R.box(cx+0.3,cy-0.07,0.25,0.05,0.14,0.09,'lit');
}
function motoFront(R,cx,cy,t,phone){wheel(R,cx+0.3,cy-0.03,0,0.13,t);R.box(cx+0.26,cy-0.18,0.46,0.04,0.36,0.03,'metal');
  if(phone){R.box(cx+0.28,cy-0.05,0.5,0.02,0.1,0.15,'screen');const p=(t*1.2)%1.6;if(p<1&&!R.sil){const s=R.P(cx+0.3,cy,0.7);R.ctx.strokeStyle='rgba(79,240,255,'+(0.7*(1-p))+')';R.ctx.lineWidth=0.8;R.ctx.beginPath();R.ctx.arc(s[0]+4,s[1]-4,1.5+p*3.5,0,7);R.ctx.stroke();}}}
function cube(R,x,y,z,team,sz,stick){sz=sz||0.34;const b=R.box(x,y,z,sz,sz+0.04,sz,team);R.both(b,0.12,0.42,0.88,0.56,'white');if(stick){R.face(b,'y',0.12,0.68,0.3,0.86,'gold');R.face(b,'y',0.36,0.68,0.54,0.86,'tarp');R.face(b,'x',0.12,0.68,0.3,0.86,'cyan');R.face(b,'x',0.36,0.68,0.54,0.86,'plant');}return b;}
function ringLight(R,x,y,z,t){R.box(x-0.02,y-0.02,0,0.04,0.04,z,'metal');if(R.sil){const q=R.P(x,y,z+0.2);R.ctx.strokeStyle='#fff';R.ctx.lineWidth=7;R.ctx.beginPath();R.ctx.ellipse(q[0],q[1],7,8,0,0,7);R.ctx.stroke();return;}
  const p=R.P(x,y,z+0.2),c=R.ctx,pulse=0.7+0.3*Math.sin(t*5);c.save();c.shadowColor='rgba(255,240,180,'+pulse+')';c.shadowBlur=10;c.strokeStyle='#fff6c8';c.lineWidth=3.2;c.beginPath();c.ellipse(p[0],p[1],7,8,0,0,7);c.stroke();c.restore();}
function steam(R,x,y,z,t,n){if(R.sil)return;for(let i=0;i<(n||3);i++){const k=((t*0.8+i/(n||3))%1);const s=R.P(x,y,z+k*0.5);R.ctx.fillStyle='rgba(255,255,255,'+(0.55*(1-k))+')';R.ctx.beginPath();R.ctx.arc(s[0]+Math.sin(k*6+i)*2,s[1],1.5+k*2.5,0,7);R.ctx.fill();}}
function star2d(ctx,x,y,r,fill){ctx.beginPath();for(let i=0;i<10;i++){const a=-Math.PI/2+i*Math.PI/5,rr=i%2?r*0.45:r;ctx.lineTo(x+Math.cos(a)*rr,y+Math.sin(a)*rr);}ctx.closePath();ctx.fillStyle=fill;ctx.fill();ctx.strokeStyle='#1d1530';ctx.lineWidth=0.8;ctx.stroke();}

/* ================= ARCHETYPES ================= */
const A={};
A.repartidor={n:'Repartidor',f:'veracruzanos',prop:'The cube backpack',joke:'Four apps, one motorcycle, zero benefits.',
 quirks:['A cube backpack bigger than his torso','A phone on the handlebar that never stops pinging','He talks with the helmet visor up'],
 tiers:[['Bici y cubo','Pedalling, the cube wobbling on his back'],['Moto','A moto, a phone mount and the visor up'],['El de las 4 apps','Two stacked cubes covered in app stickers, LED trim, and he never brakes']],
 draw(R,tr,cx,cy,team,t){const o={hat:'helmet',skin:'skin2',seated:true,armR:'fwd',armL:'fwd',phase:0.2,trim:tr===3?'gold':tr===2?'white':null};
  if(tr===1){R.shadow(cx,cy,0.55);bike(R,cx,cy,'rim',t);o.back=b=>cube(R,cx-0.48,cy-0.18,b.tz+0.02,team,0.32);person(R,cx-0.05,cy,0.22,team,o,t);bikeFront(R,cx,cy,t);}
  else{R.shadow(cx,cy,0.62);moto(R,cx,cy,team,t,{led:tr===3});o.back=b=>{cube(R,cx-0.52,cy-0.19,b.tz+0.02,team,0.34,tr===3);if(tr===3)cube(R,cx-0.5,cy-0.17,b.tz+0.4,team,0.3,true);};person(R,cx,cy,0.3,team,o,t);motoFront(R,cx,cy,t,true);}}};
A.godin={n:'Godín de Excel',f:'poblanos',prop:'Lanyard and laptop',joke:'final_v7_FINAL_ok.pptx is a weapon. Ask anyone.',
 quirks:['Permanent eye bags','The lanyard badge is never taken off, even at the weekend','A navy tie, slightly crooked'],
 tiers:[['Becario','A tray of three coffees, none for him'],['Godín de Excel','An open laptop and a "per my last email" face'],['Gerente de área','He glides in on a rolling office chair with a headset and a #1 mug']],
 draw(R,tr,cx,cy,team,t){const o={hair:'short',hairc:'#4a3224',skin:'skin1',tired:true,lanyard:'navy',tie:'navy',phase:0.9,trim:tr===3?'gold':tr===2?'white':null};
  if(tr===1){R.shadow(cx,cy,0.42);o.armR='fwd';const p=person(R,cx,cy,0,team,o,t);const tray=R.box(p.HR[0]-0.05,cy-0.16,p.HR[2]+0.02,0.22,0.32,0.02,'wood');[[0,0],[0.1,0.1],[0,0.18]].forEach(c=>{R.box(tray.x+0.05+c[0],tray.y+0.04+c[1],tray.z+0.02,0.07,0.07,0.09,'white');});steam(R,p.HR[0]+0.02,cy,p.HR[2]+0.2,t,2);}
  else if(tr===2){R.shadow(cx,cy,0.42);o.armR='fwd';o.armL='fwd';const p=person(R,cx,cy,0,team,o,t);R.box(cx+0.15,cy-0.14,p.HR[2]-0.02,0.2,0.3,0.025,'metal');const sc=R.box(cx+0.15,cy-0.14,p.HR[2],0.03,0.3,0.2,'screen');R.face(sc,'x',0.15,0.55,0.85,0.65,'plant');R.face(sc,'x',0.15,0.3,0.6,0.4,'plant');R.glow(cx+0.2,cy,p.HR[2]+0.12,12,'rgba(160,210,255,.35)');}
  else{R.shadow(cx,cy,0.5);const g=Math.sin(t*1.5)*0.05;cx+=g;[[0.25,0],[-0.25,0],[0,0.25],[0,-0.25]].forEach(d=>R.box(cx+d[0]-0.04,cy+d[1]-0.04,0,0.08,0.08,0.05,'dark'));R.box(cx-0.03,cy-0.03,0.05,0.06,0.06,0.12,'metal');R.box(cx-0.2,cy-0.2,0.05,0.07,0.4,0.6,'dark');
   o.seated=true;o.headset=true;o.armR='fwd';o.s=1.08;const p=person(R,cx,cy,0.17,team,o,t);const m=R.box(p.HR[0]-0.02,cy-0.04,p.HR[2]-0.02,0.1,0.1,0.13,'white');R.text(m,'y','#1',0.5,0.5,3.6,'tie');steam(R,p.HR[0]+0.02,cy+0.02,p.HR[2]+0.15,t,2);}}};
A.mirrey={n:'Mirrey',f:'regios',prop:'Shades and a gold chain',joke:'Asked for valet parking. For his tank.',
 quirks:['Sunglasses indoors, at night','A popped collar and slicked-back hair','Spinning car keys on one finger'],
 tiers:[['Mirrey','A polo, shades and car keys on a spin'],['Mirrey de antro','Gold chain, a gold watch and a phone already filming'],['Mirrey con tanque','He arrives in a tank with chrome rims and asks for the valet']],
 draw(R,tr,cx,cy,team,t){const o={hair:'slick',hairc:'#5a3b22',skin:'skin1',shades:true,collar:'white',phase:0.5,s:1.12,trim:tr===3?'gold':tr===2?'white':null};
  if(tr<3){R.shadow(cx,cy,0.5);o.chain=tr===2;o.armR='fwd';const p=person(R,cx,cy,0,team,o,t);const a=t*8;const k=R.P(p.HR[0]+0.04,cy,p.HR[2]+0.02);if(!R.sil){R.ctx.strokeStyle=R.col('gold');R.ctx.lineWidth=1.4;R.ctx.beginPath();R.ctx.arc(k[0]+Math.cos(a)*2.5,k[1]+Math.sin(a)*2.5,2.4,0,7);R.ctx.stroke();}if(tr===2)R.box(p.HL[0]-0.04,p.HL[1]-0.04,p.HL[2]+0.06,0.09,0.05,0.04,'gold');}
  else{R.shadow(cx,cy,0.85);R.box(cx-0.55,cy-0.38,0,1.1,0.16,0.18,'tire');const hull=R.box(cx-0.5,cy-0.24,0.1,1.0,0.48,0.2,team);R.both(hull,0,0.6,1,0.75,'rim');
   R.box(cx-0.55,cy+0.22,0,1.1,0.16,0.18,'tire');[0,1,2,3].forEach(i=>R.face({x:cx-0.55,y:cy+0.22,z:0,w:1.1,d:0.16,h:0.18},'y',0.08+i*0.24,0.3,0.2+i*0.24,0.7,'gold'));
   R.box(cx-0.28,cy-0.18,0.3,0.46,0.36,0.17,team);R.box(cx+0.18,cy-0.03,0.38,0.48,0.07,0.07,'rim');
   o.noLegs=true;o.chain=true;o.s=1.0;o.armR='up';person(R,cx-0.06,cy,0.47,team,o,t);}}};
A.taquero={n:'Taquero',f:'poblanos',prop:'The trompo',joke:"Open when you leave the party. That's a public service.",
 quirks:['A thick mustache and a folded paper cap','A towel over the shoulder, always','Slices pineapple without looking'],
 tiers:[['Tacos de canasta','A basket of tacos wrapped in a checked cloth'],['Trompo','The spinning trompo with a pineapple crown'],['La taquería','A whole stand with a pink tarp, a smoking comal and string lights']],
 draw(R,tr,cx,cy,team,t){const o={hat:'paper',skin:'skin3',mustache:true,hairc:'#1e1512',apron:'white',towel:true,phase:1.3,trim:tr===3?'gold':tr===2?'white':null};
  const trompo=(x,y,z)=>{R.box(x+0.06,y+0.06,0,0.06,0.06,z,'metal');const k=((t*6)|0)%2;[[0.24,0.12],[0.2,0.12],[0.16,0.1]].forEach((d,i)=>{const b=R.box(x+(0.24-d[0])/2,y+(0.24-d[0])/2,z+i*0.12,d[0],d[0],d[1],'trompo');R.face(b,k?'y':'x',0.2,0.3,0.4,0.7,'#8a2a14');});R.box(x+0.07,y+0.07,z+0.34,0.1,0.1,0.09,'pineapple');R.box(x+0.09,y+0.09,z+0.43,0.06,0.06,0.07,'plant');};
  if(tr===1){R.shadow(cx,cy,0.45);o.armR='fwd';const p=person(R,cx,cy,0,team,o,t);const b=R.box(p.HR[0]-0.06,cy-0.16,p.HR[2]-0.12,0.24,0.32,0.18,'wood');R.both({x:b.x-0.01,y:b.y-0.01,z:b.z+0.16,w:b.w+0.02,d:b.d+0.02,h:0.05},0,0,1,1,'white');const cl=R.box(b.x-0.01,b.y-0.01,b.z+0.18,b.w+0.02,b.d+0.02,0.04,'white');R.face(cl,'top',0,0,0.5,0.5,'lona');R.face(cl,'top',0.5,0.5,1,1,'lona');steam(R,b.x+0.1,b.y+0.15,b.z+0.25,t,2);}
  else if(tr===2){R.shadow(cx,cy+0.1,0.5);trompo(cx-0.12,cy+0.2,0.48);o.armR='fwd';person(R,cx-0.05,cy-0.1,0,team,o,t);}
  else{R.shadow(cx,cy,0.9);[[-0.5,-0.55],[-0.5,0.5],[0.45,-0.55],[0.45,0.5]].forEach(p=>R.box(cx+p[0],cy+p[1],0,0.04,0.04,1.0,'metal'));trompo(cx-0.35,cy+0.18,0.4);o.armR='fwd';person(R,cx-0.1,cy-0.18,0,team,o,t);
   const c=R.box(cx+0.18,cy-0.5,0,0.3,1.0,0.42,'white');R.face(c,'x',0,0.55,1,0.75,'tarp');R.text(c,'x','TACOS',0.5,0.3,5,'tarp');R.box(cx+0.2,cy-0.3,0.42,0.24,0.34,0.03,'dark');steam(R,cx+0.32,cy-0.13,0.5,t,3);
   R.box(cx-0.56,cy-0.62,1.0,1.08,1.18,0.06,'tarp');if(!R.sil)for(let i=0;i<8;i++){const on=((t*3+i)|0)%2;R.dot(cx+0.5,cy-0.55+i*0.15,0.97,1.4,on?'gold':'neon');}}}};
A.influencer={n:'Influencer',f:'regios',prop:'The ring light',joke:'The ring light has its own room. The room is yours.',
 quirks:['A high blond ponytail with pink tips and constant blush','A selfie stick with its own little ring light','Sparkles appear whenever she’s filming'],
 tiers:[['Selfie','A selfie stick with a pocket ring light, angles found'],['Ring light','A tripod ring light that follows her around'],['En vivo','Ring light, a hovering drone and a LIVE badge']],
 draw(R,tr,cx,cy,team,t){const o={hair:'hipony',hairc:'blond',tips:'tarp',skin:'skin2',blush:true,phase:1.7,trim:tr===3?'gold':tr===2?'white':null,armR:'up'};
  R.shadow(cx,cy,0.45);if(tr>=2)ringLight(R,cx-0.34,cy+0.24,1.1,t);
  const p=person(R,cx,cy,0,team,o,t);
  R.box(p.HL[0]-0.06,p.HL[1]-0.02,p.HL[2]+0.04,0.12,0.07,0.12,'tarp');
  // the selfie stick: phone and a pocket ring light up high, readable from any side
  const top=p.HR[2]+0.24;R.box(p.HR[0]-0.015,cy-0.015,p.HR[2],0.03,0.03,0.24,'metal');R.box(p.HR[0]-0.02,cy-0.07,top,0.04,0.14,0.2,'dark');
  if(!R.sil){const q=R.P(p.HR[0],cy,top+0.1),c=R.ctx,pulse=0.7+0.3*Math.sin(t*5);c.save();c.shadowColor='rgba(255,240,180,'+pulse+')';c.shadowBlur=8;c.strokeStyle='#fff6c8';c.lineWidth=2.4;c.beginPath();c.ellipse(q[0],q[1],5.5,6.5,0,0,7);c.stroke();c.restore();}
  if(!R.sil)for(let i=0;i<3;i++){const k=(t*1.3+i/3)%1;const s=R.P(cx+0.25,cy-0.1,0.9+k*0.6);R.ctx.save();R.ctx.globalAlpha=1-k;star2d(R.ctx,s[0]+i*5-5,s[1],2.6,'#fff6c8');R.ctx.restore();}
  if(tr===3){const dz=1.65+Math.sin(t*3)*0.06;R.box(cx+0.05,cy-0.4,dz,0.16,0.16,0.05,'dark');if(!R.sil){[[0,0],[0.16,0],[0,0.16],[0.16,0.16]].forEach(d=>{const s=R.P(cx+0.05+d[0],cy-0.4+d[1],dz+0.06);R.ctx.fillStyle='rgba(200,210,230,.6)';R.ctx.beginPath();R.ctx.ellipse(s[0],s[1],4,1.6,0,0,7);R.ctx.fill();});
   if(((t*2)|0)%2)R.dot(cx+0.13,cy-0.32,dz-0.02,1.4,'#ff3b3b');const L=R.P(cx-0.1,cy+0.1,1.55);R.ctx.fillStyle='#ff3b3b';R.ctx.fillRect(L[0]-11,L[1]-5,22,10);R.ctx.fillStyle='#fff';R.ctx.font='900 7px Arial Black,sans-serif';R.ctx.textAlign='center';R.ctx.textBaseline='middle';R.ctx.fillText('LIVE',L[0],L[1]+0.5);}}}};
A.asambleista={n:'Asambleísta de CU',f:'oaxaquenos',prop:'The protest sign',joke:'The assembly began in March. There is still no quorum.',
 quirks:['Curly hair under a bandana','A tote bag covered in pins','Hands out flyers to anyone who stands still'],
 tiers:[['Volantes','A stack of flyers, one already in your hand'],['Pancarta','A handmade sign on a stick'],['Megáfono y manta','A megaphone and a full banner: LA ROMA NO SE VENDE']],
 draw(R,tr,cx,cy,team,t){const o={hair:'curly',hairc:'#1e1512',skin:'skin3',hat:'bandana',hatc:'cream',phase:2.1,trim:tr===3?'gold':tr===2?'white':null};
  R.shadow(cx,cy,0.45);
  if(tr===3){R.box(cx-0.34,cy-0.55,0,0.04,0.04,1.25,'wood');R.box(cx-0.34,cy+0.5,0,0.04,0.04,1.25,'wood');const m=R.box(cx-0.35,cy-0.52,0.8,0.03,1.04,0.4,'white');R.text(m,'x','LA ROMA',0.5,0.68,6,team);R.text(m,'x','NO SE VENDE',0.5,0.3,5.5,'dark');}
  o.back=b=>{const bag=R.box(cx-0.24,cy+0.02,b.tz-0.04,0.1,0.2,0.22,'cream');R.face(bag,'y',0.2,0.5,0.5,0.7,'gold');R.face(bag,'y',0.55,0.25,0.85,0.45,'tarp');};
  if(tr===1){o.armR='fwd';const p=person(R,cx,cy,0,team,o,t);const f=R.box(p.HR[0]-0.03,cy-0.08,p.HR[2]+0.04,0.16,0.14,0.05,'paper');R.face(f,'top',0.2,0.2,0.8,0.5,team);const k=(t*0.7)%1;if(!R.sil){const s=R.P(p.HR[0]+0.25,cy-0.1,p.HR[2]+0.2+k*0.3);R.ctx.save();R.ctx.globalAlpha=1-k;R.ctx.fillStyle='#fffdf4';R.ctx.strokeStyle='#1d1530';R.ctx.lineWidth=0.6;R.ctx.translate(s[0],s[1]);R.ctx.rotate(k*4);R.ctx.fillRect(-3,-2,6,4);R.ctx.strokeRect(-3,-2,6,4);R.ctx.restore();}}
  else if(tr===2){const p=person(R,cx,cy,0,team,o,t);R.box(cx+0.18,cy+0.16,0,0.04,0.04,1.25,'wood');const sg=R.box(cx-0.04,cy+0.18,1.0,0.5,0.04,0.34,'paper');R.face(sg,'y',0.08,0.55,0.92,0.82,team);R.text(sg,'y','¡NO!',0.5,0.3,7,'dark');}
  else{o.armR='up';const p=person(R,cx,cy,0,team,o,t);const z=p.HR[2]+0.02;R.box(p.HR[0]-0.02,cy-0.05,z,0.08,0.1,0.1,'white');R.box(p.HR[0]+0.06,cy-0.08,z-0.02,0.08,0.16,0.14,'white');const mg=R.box(p.HR[0]+0.14,cy-0.11,z-0.04,0.05,0.22,0.18,team);R.face(mg,'x',0.15,0.15,0.85,0.85,'dark');
   if(!R.sil){const s=R.P(p.HR[0]+0.3,cy,z+0.05);for(let i=0;i<3;i++){const k=(t*1.6+i/3)%1;R.ctx.strokeStyle='rgba(29,21,48,'+(0.8*(1-k))+')';R.ctx.lineWidth=1.2;R.ctx.beginPath();R.ctx.arc(s[0],s[1],4+k*10,-0.8,0.8);R.ctx.stroke();}}}}};
A.ciclista={n:'Ciclista de Reforma',f:'poblanos',prop:'The bike, and opinions',joke:"Will tell you about the bike lane. You didn't ask.",
 quirks:['A tiny mirror on the helmet','Lycra in every weather','A water bottle in the shape of an attitude'],
 tiers:[['Bici compartida','A sturdy shared bike with a front basket'],['Ruta','A road bike, lycra and the helmet mirror'],['Cargo con perro','A cargo bike with a dog in a sweater riding up front']],
 draw(R,tr,cx,cy,team,t){const o={hat:'helmet',mirror:tr>=2,skin:'skin1',seated:true,armR:'fwd',armL:'fwd',pants:tr>=2?'lycra':'denim',phase:2.6,trim:tr===3?'gold':tr===2?'white':null};
  R.shadow(cx,cy,0.6);
  if(tr<3){bike(R,cx,cy,tr===1?'#7fbf6a':team,t,{basket:tr===1,bottle:tr===2});person(R,cx-0.05,cy,0.22,team,o,t);bikeFront(R,cx,cy,t);}
  else{wheel(R,cx-0.42,cy-0.02,0,0.15,t);R.box(cx-0.36,cy-0.015,0.17,0.7,0.03,0.035,team);R.box(cx-0.32,cy-0.05,0.37,0.14,0.1,0.03,'dark');person(R,cx-0.12,cy,0.22,team,o,t);
   const bx=R.box(cx+0.22,cy-0.2,0.12,0.42,0.4,0.24,'wood');R.both(bx,0,0.75,1,0.85,team);
   const wag=Math.sin(t*10)*0.03;R.box(cx+0.3,cy-0.08,0.36,0.2,0.18,0.12,'#d9a066');const dh=R.box(cx+0.42,cy-0.08+wag,0.46,0.15,0.15,0.13,'#d9a066');R.face(dh,'x',0.25,0.55,0.4,0.7,'dark');R.face(dh,'x',0.65,0.55,0.8,0.7,'dark');R.box(cx+0.56,cy-0.04+wag,0.47,0.05,0.07,0.05,'dark');R.box(cx+0.44,cy-0.1+wag,0.59,0.04,0.04,0.06,'#8a5a3b');R.box(cx+0.44,cy+0.04+wag,0.59,0.04,0.04,0.06,'#8a5a3b');const sw=R.box(cx+0.31,cy-0.09,0.36,0.18,0.2,0.08,'poblanos');R.both(sw,0,0.4,1,0.6,'white');
   wheel(R,cx+0.42,cy-0.02,0,0.12,t);}}};
A.bicitaxista={n:'Bicitaxista',f:'veracruzanos',prop:'The canopy cart',joke:"Knows a street that doesn't exist on any app.",
 quirks:['A backwards cap and a towel round the neck','The cart has fringe, always','Music before you see him'],
 tiers:[['Triciclo','A tricycle with a bench and a sun umbrella'],['Con flecos','A canopy with fringe and a speaker'],['Neón y bajo','Neon edges, a subwoofer, and a tourist in the back seat']],
 draw(R,tr,cx,cy,team,t){const o={hat:'cap',capBack:true,skin:'skin3',towel:true,seated:true,armR:'fwd',armL:'fwd',phase:3.0,trim:tr===3?'gold':tr===2?'white':null};
  R.shadow(cx-0.2,cy,0.72);wheel(R,cx-0.72,cy+0.2,0,0.13,t);
  R.box(cx-0.76,cy-0.24,0.16,0.44,0.46,0.18,'white');R.box(cx-0.76,cy-0.24,0.34,0.1,0.46,0.22,'white');
  if(tr===3){const tp=person(R,cx-0.55,cy,0.32,'#ffd23f',{hat:'bucket',hatc:'khaki',skin:'skin1',hair:'short',hairc:'ginger',seated:true,armR:'fwd',blush:true,phase:0.4},t);R.box(tp.HR[0]-0.02,cy-0.06,tp.HR[2],0.08,0.12,0.08,'dark');R.box(tp.HR[0]+0.06,cy-0.02,tp.HR[2]+0.02,0.04,0.04,0.04,'lens');}
  R.box(cx-0.75,cy-0.23,0.34,0.03,0.03,0.6,'metal');R.box(cx-0.75,cy+0.2,0.34,0.03,0.03,0.6,'metal');
  const can=R.box(cx-0.8,cy-0.28,0.92,0.54,0.54,0.06,tr===1?'#ffe8a8':team);
  if(tr>=2&&!R.sil){for(let i=0;i<6;i++){R.box(cx-0.8+i*0.09,cy+0.26,0.84,0.045,0.01,0.08,'gold');R.box(cx-0.26,cy-0.28+i*0.09,0.84,0.01,0.045,0.08,'gold');}}
  if(tr===3&&!R.sil){const on=((t*4)|0)%2;R.line([cx-0.8,cy+0.26,0.92],[cx-0.26,cy+0.26,0.92],on?'neon':'cyan',2);R.line([cx-0.26,cy-0.28,0.92],[cx-0.26,cy+0.26,0.92],on?'cyan':'neon',2);}
  if(tr>=2){const sp=R.box(cx-0.4,cy+0.12,0.16,0.14,0.12,0.16,'dark');const pu=1+0.15*Math.abs(Math.sin(t*8));R.face(sp,'y',0.5-0.3*pu,0.5-0.3*pu,0.5+0.3*pu,0.5+0.3*pu,'metal');
   if(!R.sil){const s=R.P(cx-0.33,cy+0.3,0.3);for(let i=0;i<2;i++){const k=(t*1.5+i/2)%1;R.ctx.fillStyle='rgba(29,21,48,'+(1-k)+')';R.ctx.font='bold 8px sans-serif';R.ctx.fillText('♪',s[0]-8-k*6,s[1]-k*12);}}}
  R.box(cx-0.3,cy-0.02,0.16,0.6,0.04,0.04,'metal');
  person(R,cx,cy,0.16,team,o,t);wheel(R,cx+0.26,cy-0.03,0,0.13,t);R.box(cx+0.18,cy-0.15,0.44,0.03,0.3,0.03,'metal');}};
A.barista={n:'Barista',f:'veracruzanos',prop:'Pour-over and apron',joke:'The beans have a biography. The barista has three jobs.',
 quirks:['A curled mustache and a beanie in 26 °C','A sleeve of tattoos','The coffee is always steaming'],
 tiers:[['Barista','An apron and a cup'],['Pour-over','A gooseneck kettle, poured from a great height'],['Carrito de especialidad','A full espresso cart with a chalkboard sign: "notas de… nostalgia"']],
 draw(R,tr,cx,cy,team,t){const o={hat:'beanie',hatc:'#3a3550',skin:'skin2',mustache:true,hairc:'#3a2418',apron:'brown',tattoo:tr>=2?'#3d5a7a':null,glasses:tr===3,phase:3.4,trim:tr===3?'gold':tr===2?'white':null};
  R.shadow(cx,cy,0.45);
  if(tr===3){const c=R.box(cx+0.16,cy-0.48,0,0.32,0.62,0.44,'white');R.face(c,'x',0,0.65,1,0.85,team);R.box(cx+0.2,cy-0.42,0.44,0.24,0.2,0.2,'metal');R.box(cx+0.2,cy-0.42,0.64,0.24,0.2,0.03,'dark');steam(R,cx+0.32,cy-0.32,0.7,t,3);wheel(R,cx+0.28,cy+0.1,0,0.08,0);
   const sg=R.box(cx+0.5,cy+0.14,0,0.04,0.26,0.36,'dark');R.text(sg,'x','CAFÉ',0.5,0.62,4.2,'white');R.text(sg,'x','$95',0.5,0.32,4.2,'gold');}
  o.armR='fwd';const p=person(R,cx-(tr===3?0.1:0),cy+(tr===3?0.1:0),0,team,o,t);
  if(tr===1){R.box(p.HR[0]-0.02,cy-0.04,p.HR[2]-0.02,0.1,0.1,0.12,'white');steam(R,p.HR[0]+0.03,cy+0.01,p.HR[2]+0.12,t,2);}
  if(tr===2){const k=R.box(p.HR[0]-0.02,cy-0.06,p.HR[2]-0.04,0.12,0.12,0.14,'metal');R.box(p.HR[0]+0.1,cy-0.02,p.HR[2]+0.06,0.1,0.03,0.03,'metal');R.box(p.HR[0]+0.16,cy-0.14,0.36,0.12,0.12,0.12,'white');if(!R.sil){const a=R.P(p.HR[0]+0.2,cy,p.HR[2]+0.06),b=R.P(p.HR[0]+0.22,cy-0.08,0.5);R.ctx.strokeStyle='rgba(120,70,30,.85)';R.ctx.lineWidth=1;R.ctx.beginPath();R.ctx.moveTo(a[0],a[1]);R.ctx.lineTo(b[0],b[1]);R.ctx.stroke();}steam(R,p.HR[0]+0.22,cy-0.08,0.5,t,2);}}};
A.contadora={n:'Contadora',f:'oaxaquenos',prop:'The folder of receipts',joke:'Knows what you spent on brunch. Has a folder.',
 quirks:['A neat bun and reading glasses','A cardigan in every season','She can’t stop doing sums'],
 tiers:[['Carpeta','A thick folder, colour-coded'],['Calculadora','A desk calculator with its paper roll unspooling'],['La torre de tickets','A tower of receipts, a laptop and coins floating around her']],
 draw(R,tr,cx,cy,team,t){const o={hair:'bun',hairc:'#2a1d1a',skin:'skin1',glasses:true,vest:mix(team,'#ffffff',0.35),phase:3.8,trim:tr===3?'gold':tr===2?'white':null};
  R.shadow(cx,cy,0.45);
  if(tr===3){for(let i=0;i<7;i++)R.box(cx-0.3+Math.sin(i*1.7)*0.03,cy+0.2+Math.cos(i*2.1)*0.03,i*0.15,0.22,0.22,0.14,i%2?'paper':'#f2ecd8');}
  o.armR='fwd';o.armL=tr>=2?'fwd':'down';const p=person(R,cx,cy,0,team,o,t);
  if(tr===1){const f=R.box(p.HR[0]-0.04,cy-0.12,p.HR[2]-0.1,0.05,0.26,0.32,'gold');R.face(f,'x',0.1,0.85,0.9,0.95,'tarp');R.face(f,'x',0.1,0.7,0.9,0.8,'lona');}
  else{const c=R.box(cx+0.16,cy-0.12,p.HR[2]-0.02,0.2,0.26,0.05,'#e9e4da');R.face(c,'top',0.15,0.1,0.85,0.35,'plant',0.4);R.face(c,'top',0.15,0.45,0.45,0.9,'dark');R.face(c,'top',0.55,0.45,0.85,0.9,'dark');
   const roll=(t*0.3)%1;R.box(cx+0.2,cy-0.16,p.HR[2]+0.03,0.03,0.08,0.08,'paper');R.box(cx+0.22,cy-0.17,p.HR[2]-0.25-roll*0.15,0.02,0.06,0.28+roll*0.15,'paper');}
  if(tr===3&&!R.sil){for(let i=0;i<4;i++){const a=t*1.6+i*Math.PI/2;const s=R.P(cx+Math.cos(a)*0.5,cy+Math.sin(a)*0.5,0.9+Math.sin(a*2)*0.1);R.ctx.fillStyle=R.col('gold');R.ctx.strokeStyle='#7a5a10';R.ctx.lineWidth=0.8;R.ctx.beginPath();R.ctx.ellipse(s[0],s[1],3,3.2,0,0,7);R.ctx.fill();R.ctx.stroke();R.ctx.fillStyle='#7a5a10';R.ctx.font='bold 5px sans-serif';R.ctx.textAlign='center';R.ctx.textBaseline='middle';R.ctx.fillText('$',s[0],s[1]+0.3);}}}};
A.broker={n:'Broker',f:'regios',prop:'A render of your kitchen',joke:'Already has a mixed-use render of your kitchen.',
 quirks:['A blazer over the team shirt','A permanent sales smile','Always holding something that says SE VENDE'],
 tiers:[['Se renta','A SE RENTA sign with a phone number'],['El render','A mini glass tower model, rotating'],['El desarrollo','A hard hat, a tiny crane and a clipboard of permits']],
 draw(R,tr,cx,cy,team,t){const o={hair:'slick',hairc:'#1e1512',skin:'skin1',vest:'navy',collar:'white',tie:'gold',phase:4.2,trim:tr===3?'gold':tr===2?'white':null,hat:tr===3?'hard':null};
  R.shadow(cx,cy,0.45);
  if(tr===3){R.box(cx-0.42,cy+0.3,0,0.1,0.1,1.55,'gold');const jib=R.box(cx-0.42,cy-0.3,1.5,0.1,0.75,0.08,'gold');const hk=0.9+Math.sin(t*1.5)*0.12;R.line([cx-0.37,cy-0.2,1.5],[cx-0.37,cy-0.2,hk],'dark',1);R.box(cx-0.42,cy-0.25,hk-0.1,0.1,0.1,0.1,'metal');R.box(cx-0.48,cy+0.24,0,0.22,0.22,0.1,'dark');}
  o.armR='fwd';const p=person(R,cx,cy,0,team,o,t);
  if(tr===1){R.box(p.HR[0]+0.08,cy-0.02,p.HR[2]-0.3,0.03,0.03,0.5,'wood');const sg=R.box(p.HR[0]+0.06,cy-0.2,p.HR[2]+0.05,0.04,0.4,0.24,'paper');R.face(sg,'x',0,0,1,1,'#ffe23a');R.text(sg,'x','SE RENTA',0.5,0.62,4.6,'tie');R.text(sg,'x','55·5555',0.5,0.28,3.6,'dark');}
  else if(tr===2){const k=((t*2)|0)%2;const tw=R.box(p.HR[0]-0.05,cy-0.08,p.HR[2]+0.02,0.16,0.16,0.42,'glass',{top:'pool'});for(let i=0;i<4;i++){R.face(tw,k?'y':'x',0.2,0.12+i*0.22,0.8,0.22+i*0.22,'dark',0.3);}R.glow(p.HR[0]+0.03,cy,p.HR[2]+0.3,14,'rgba(127,214,216,.35)');}
  else{const cb=R.box(p.HR[0]-0.02,cy-0.12,p.HR[2]-0.06,0.03,0.22,0.28,'wood');R.face(cb,'x',0.1,0.1,0.9,0.85,'paper');R.face(cb,'x',0.2,0.55,0.8,0.62,'dark');R.face(cb,'x',0.2,0.35,0.8,0.42,'dark');R.face(cb,'x',0.55,0.12,0.85,0.25,'tie');}}};
A.foraneo={n:'Foráneo',f:'oaxaquenos',prop:'One suitcase, nine years',joke:'Moved here with one suitcase and a phone full of listings that were already taken.',
 quirks:['Messy hair and a lost-but-hopeful face','A phone showing a map with a blue dot','Gets more local with every tier'],
 tiers:[['Recién llegado','A suitcase and a map on his phone'],['Mudanza','A huge backpack, a rolled sleeping mat and a fern'],['Ya es chilango','A tote bag, a pan dulce bag, keys to his own place and a plant that survived']],
 draw(R,tr,cx,cy,team,t){const o={hair:'messy',hairc:'#3a2418',skin:'skin2',phase:4.6,trim:tr===3?'gold':tr===2?'white':null,hat:tr===3?'cap':null,hatc:'navy',blush:tr===3};
  R.shadow(cx,cy,0.45);
  if(tr===1){R.box(cx-0.32,cy+0.02,0,0.14,0.3,0.34,'brown');R.box(cx-0.28,cy+0.12,0.34,0.06,0.1,0.06,'dark');R.box(cx-0.32,cy+0.02,0.14,0.14,0.3,0.03,'gold');}
  if(tr===2)o.back=b=>{const bp=R.box(cx-0.32,cy-0.17,b.tz-0.1,0.18,0.34,0.55,'#5d7a4a');R.box(cx-0.32,cy-0.2,b.tz+0.45,0.18,0.4,0.12,'tarp');R.face(bp,'y',0.2,0.3,0.8,0.5,'#3e5530');};
  if(tr===3)o.back=b=>{const tb=R.box(cx-0.22,cy+0.08,b.tz-0.12,0.08,0.24,0.26,'cream');R.face(tb,'y',0.25,0.4,0.75,0.7,'tarp');};
  o.armR='fwd';o.armL=tr>=2?'fwd':'down';const p=person(R,cx,cy,0,team,o,t);
  if(tr===1){const ph=R.box(p.HR[0]-0.01,cy-0.05,p.HR[2]+0.02,0.03,0.1,0.16,'screen');R.face(ph,'x',0.35,0.4,0.6,0.6,'lona');}
  if(tr>=2){R.box(p.HL[0]-0.06,p.HL[1]-0.02,p.HL[2]-0.1,0.12,0.12,0.12,'terracotta');[[0,0],[0.05,0.04],[-0.03,0.05]].forEach((d,i)=>R.box(p.HL[0]-0.04+d[0],p.HL[1]+d[1],p.HL[2]+0.02,0.06,0.06,0.12+i*0.04,'plant'));}
  if(tr===3){R.box(p.HR[0]-0.02,cy-0.08,p.HR[2]-0.18,0.12,0.16,0.2,'paper');R.box(p.HR[0]+0.0,cy-0.04,p.HR[2]+0.0,0.06,0.06,0.04,'gold');}
  if(tr===2){R.box(p.HR[0]-0.01,cy-0.05,p.HR[2]+0.02,0.03,0.1,0.16,'screen');}}};

const ORDER=['repartidor','godin','mirrey','taquero','influencer','asambleista','ciclista','bicitaxista','barista','contadora','broker','foraneo'];

function drawUnit(R,key,tier,cx,cy,t,opt){
  const a=A[key],team=FAC[a.f],ctx=R.ctx;opt=opt||{};
  if(tier===3&&!opt.noPed){R.glow(cx,cy,0,22,'rgba(255,200,58,.35)');R.ring(cx,cy,0.7,R.col('gold'),1.4);}
  else if(tier===2&&!opt.noPed){R.ring(cx,cy,0.62,team,1.2);}
  if(R.st.diecut){R.sil=true;R.silW=3;R.silColor='#1d1530';ctx.save();ctx.translate(1.3*R.k,1.3*R.k);a.draw(R,tier,cx,cy,team,t);ctx.restore();R.silColor='#ffffff';a.draw(R,tier,cx,cy,team,t);R.sil=false;}
  R.rim=true;a.draw(R,tier,cx,cy,team,t);R.rim=false;
  if(!opt.noStars){const p=R.P(cx,cy,tier===3?2.05:1.6);for(let i=0;i<tier;i++)star2d(ctx,p[0]+(i-(tier-1)/2)*7,p[1]-2,3.2,'#ffc83a');}
}

/* ================= stages ================= */
function setup(canvas,W,H,scale){canvas.width=Math.round(W*scale);canvas.height=Math.round(H*scale);const ctx=canvas.getContext('2d');ctx.setTransform(scale,0,0,scale,0,0);return ctx;}
function paintBg(ctx,st,W,H){const g=ctx.createLinearGradient(0,0,0,H);g.addColorStop(0,st.bg[0]);g.addColorStop(1,st.bg[1]);ctx.fillStyle=g;ctx.fillRect(0,0,W,H);
  if(st===STYLES.rotulo){ctx.fillStyle='rgba(255,79,163,.13)';for(let y=5;y<H;y+=8)for(let x=(y/8%2)*4;x<W;x+=8){ctx.beginPath();ctx.arc(x,y,1,0,7);ctx.fill();}}}
const DPR=Math.min(2.5,window.devicePixelRatio||1);
function stage(canvas,styleKey,W0,H0,zoom,n,ox,oy,fn,ground){
  const z=zoom||1,W=W0/z,H=H0/z,st=STYLES[styleKey];
  if(canvas.width!==Math.round(W0*DPR)){canvas.width=Math.round(W0*DPR);canvas.height=Math.round(H0*DPR);}
  const ctx=canvas.getContext('2d');ctx.setTransform(DPR*z,0,0,DPR*z,0,0);
  paintBg(ctx,st,W,H);const R=makeR(ctx,st,ox,oy);R.k=Math.min(1,2.4/z);
  if(n){R.box(0,0,-st.slab*0.6,n,n,st.slab*0.6,'board');for(let i=0;i<n;i++)for(let j=0;j<n;j++){const c=ground?ground(i,j,R):((i+j)%2?R.col('plaza'):mix(R.col('plaza'),'#c9a46a',0.12));R.poly([[i,j,0],[i+1,j,0],[i+1,j+1,0],[i,j+1,0]],c,st.outline?'rgba(29,21,48,.35)':'rgba(20,10,40,.14)');}}
  fn(R);return R;
}


/* ============ rotating recorder ============ */
const DUMMY=document.createElement('canvas').getContext('2d');
function rotFn(k,cx,cy){return (x,y)=>{const dx=x-cx,dy=y-cy;switch(k){case 1:return [cx-dy,cy+dx];case 2:return [cx-dx,cy-dy];case 3:return [cx+dy,cy-dx];default:return [x,y];}};}
function rotDir(k,v){switch(k){case 1:return [-v[1],v[0]];case 2:return [-v[0],-v[1]];case 3:return [v[1],-v[0]];default:return v;}}
function turnR(ctx,st,ox,oy,k,cx,cy,pass,rec,K){
  const rot=rotFn(k,cx,cy);
  const Pw=(x,y,z)=>[ox+(x-y)*TW/2,oy+(x+y)*TH/2-z*ZH];
  const P=(x,y,z)=>{const r=rot(x,y);return Pw(r[0],r[1],z);};
  const base=makeR(DUMMY,st,ox,oy);
  const R={st,P,ctx:pass===1?DUMMY:ctx,sil:false,flash:0,rim:false,k:K,col:base.col,shades:base.shades};
  const aabb=b=>{const c=[rot(b.x,b.y),rot(b.x+b.w,b.y),rot(b.x,b.y+b.d),rot(b.x+b.w,b.y+b.d)];const xs=c.map(p=>p[0]),ys=c.map(p=>p[1]);const x0=Math.min(...xs),y0=Math.min(...ys);return {x:x0,y:y0,z:b.z,w:Math.max(...xs)-x0,d:Math.max(...ys)-y0,h:b.h};};
  R.box=(x,y,z,w,d,h,m,o)=>{const b={x,y,z,w,d,h};if(pass===1){const r={local:b,world:aabb(b),m,o:o||{},decals:[]};b._rec=r;rec.items.push(r);}return b;};
  const ensure=b=>{if(!b._rec){const r={local:b,world:aabb(b),m:null,o:{},decals:[],noBox:true};b._rec=r;rec.items.push(r);}return b._rec;};
  R.face=(b,f,u0,v0,u1,v1,m,dim)=>{if(pass===1)ensure(b).decals.push({f,u0,v0,u1,v1,m,dim});};
  R.both=(b,u0,v0,u1,v1,m)=>{R.face(b,'y',u0,v0,u1,v1,m);R.face(b,'x',u0,v0,u1,v1,m);};
  R.text=(b,f,txt,u,v,px,color)=>{if(pass===1)ensure(b).decals.push({text:txt,f,u,v,px,color});};
  R.shadow=(x,y,rx,a)=>{if(pass!==1||!st.shadow)return;rec.under.push(()=>{const s=P(x,y,0);ctx.fillStyle='rgba(25,12,45,'+(a||0.28)+')';ctx.beginPath();ctx.ellipse(s[0],s[1],rx*TW/2,rx*TH/2,0,0,7);ctx.fill();});};
  R.ring=(x,y,r,color,lw)=>{if(pass!==1)return;rec.under.push(()=>{const s=P(x,y,0.01);ctx.strokeStyle=color;ctx.lineWidth=(lw||1.6)*K;ctx.beginPath();ctx.ellipse(s[0],s[1],r*TW/2,r*TH/2,0,0,7);ctx.stroke();});};
  R.glow=(x,y,z,r,color)=>{if(pass!==1)return;rec.under.push(()=>{const s=P(x,y,z);const g=ctx.createRadialGradient(s[0],s[1],0,s[0],s[1],r);g.addColorStop(0,color);g.addColorStop(1,'rgba(0,0,0,0)');ctx.fillStyle=g;ctx.fillRect(s[0]-r,s[1]-r,2*r,2*r);});};
  R.line=(a,b,color,w)=>{if(pass!==2)return;const p=P(a[0],a[1],a[2]),q=P(b[0],b[1],b[2]);ctx.strokeStyle=R.col(color);ctx.lineWidth=(w||1)*K;ctx.beginPath();ctx.moveTo(p[0],p[1]);ctx.lineTo(q[0],q[1]);ctx.stroke();};
  R.dot=(x,y,z,r,color)=>{if(pass!==2)return;const s=P(x,y,z);ctx.fillStyle=R.col(color);ctx.beginPath();ctx.arc(s[0],s[1],r,0,7);ctx.fill();};
  R.path=()=>{};R.poly=()=>{};
  R.Pw=Pw;R.rot=rot;R.kk=k;
  return R;
}
function sortItems(items){
  const n=items.length,adj=items.map(()=>[]),indeg=new Array(n).fill(0),e=0.0005;
  const front=(a,b)=>(b.x>=a.x+a.w-e)||(b.y>=a.y+a.d-e)||(b.z>=a.z+a.h-e);
  for(let i=0;i<n;i++)for(let j=0;j<n;j++){if(i===j)continue;const A=items[i].world,B=items[j].world;if(front(A,B)&&!front(B,A)){adj[i].push(j);indeg[j]++;}}
  const key=i=>{const w=items[i].world;return w.x+w.w/2+w.y+w.d/2+w.z*0.5;};
  const out=[],ready=[];for(let i=0;i<n;i++)if(!indeg[i])ready.push(i);
  while(ready.length){ready.sort((a,b)=>key(a)-key(b));const k=ready.shift();out.push(items[k]);adj[k].forEach(m=>{if(--indeg[m]===0)ready.push(m);});}
  if(out.length<n)items.forEach(it=>{if(out.indexOf(it)<0)out.push(it);});
  return out;
}
function drawItems(ctx,st,R,list,K){
  const poly=(pts,fill)=>{ctx.beginPath();pts.forEach((p,i)=>{const s=R.Pw(p[0],p[1],p[2]);i?ctx.lineTo(s[0],s[1]):ctx.moveTo(s[0],s[1]);});ctx.closePath();ctx.fillStyle=fill;ctx.fill();
    if(st.outline){ctx.strokeStyle=st.outline;ctx.lineWidth=st.lw*K;ctx.lineJoin='round';ctx.stroke();}else{ctx.strokeStyle=fill;ctx.lineWidth=0.5*K;ctx.stroke();}};
  const polyNo=(pts,fill)=>{ctx.beginPath();pts.forEach((p,i)=>{const s=R.Pw(p[0],p[1],p[2]);i?ctx.lineTo(s[0],s[1]):ctx.moveTo(s[0],s[1]);});ctx.closePath();ctx.fillStyle=fill;ctx.fill();ctx.strokeStyle=fill;ctx.lineWidth=0.4*K;ctx.stroke();};
  list.forEach(it=>{
    const b=it.world;
    if(!it.noBox){const s=R.shades(it.m);
      poly([[b.x,b.y+b.d,b.z],[b.x+b.w,b.y+b.d,b.z],[b.x+b.w,b.y+b.d,b.z+b.h],[b.x,b.y+b.d,b.z+b.h]],s.left);
      poly([[b.x+b.w,b.y,b.z],[b.x+b.w,b.y+b.d,b.z],[b.x+b.w,b.y+b.d,b.z+b.h],[b.x+b.w,b.y,b.z+b.h]],s.right);
      poly([[b.x,b.y,b.z+b.h],[b.x+b.w,b.y,b.z+b.h],[b.x+b.w,b.y+b.d,b.z+b.h],[b.x,b.y+b.d,b.z+b.h]],it.o.top?R.shades(it.o.top).top:s.top);
      if(st.bevel&&b.h>0.03&&b.w>0.08){const a=R.Pw(b.x,b.y+b.d,b.z+b.h),c=R.Pw(b.x+b.w,b.y+b.d,b.z+b.h),d=R.Pw(b.x+b.w,b.y,b.z+b.h);ctx.strokeStyle='rgba(255,250,235,.55)';ctx.lineWidth=0.6*K;ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(c[0],c[1]);ctx.lineTo(d[0],d[1]);ctx.stroke();
        const f0=R.Pw(b.x+b.w,b.y+b.d,b.z),f1=R.Pw(b.x+b.w,b.y+b.d,b.z+b.h);ctx.strokeStyle='rgba(255,214,160,.5)';ctx.beginPath();ctx.moveTo(f0[0],f0[1]);ctx.lineTo(f1[0],f1[1]);ctx.stroke();}}
    const L=it.local;
    it.decals.forEach(d=>{
      const n=d.f==='y'?[0,1]:d.f==='x'?[1,0]:null;let wf='top';
      if(n){const r=rotDir(R.kk,n);if(r[0]===1&&r[1]===0)wf='x';else if(r[0]===0&&r[1]===1)wf='y';else return;}
      const lp=(u,v)=>d.f==='y'?[L.x+u*L.w,L.y+L.d,L.z+v*L.h]:d.f==='x'?[L.x+L.w,L.y+u*L.d,L.z+v*L.h]:[L.x+u*L.w,L.y+v*L.d,L.z+L.h];
      const rp=p=>{const r=R.rot(p[0],p[1]);return [r[0],r[1],p[2]];};
      if(d.text){const p=rp(lp(d.u,d.v)),s=R.Pw(p[0],p[1],p[2]);ctx.save();ctx.translate(s[0],s[1]);ctx.transform(1,wf==='y'?0.5:-0.5,0,1,0,0);ctx.font='900 '+d.px+'px "Arial Black",Impact,sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillStyle=R.col(d.color||'dark');ctx.fillText(d.text,0,0);ctx.restore();return;}
      let c=R.col(d.m);if(wf==='x')c=mix(c,st.shade.right[0],st.shade.right[1]*0.6);if(d.dim)c=mix(c,'#000000',d.dim);
      polyNo([rp(lp(d.u0,d.v0)),rp(lp(d.u1,d.v0)),rp(lp(d.u1,d.v1)),rp(lp(d.u0,d.v1))],c);
    });
  });
}
function drawTurned(ctx,st,ox,oy,k,key,tier,t,K,opt){
  opt=opt||{};const a=A[key],team=opt.team||FAC[a.f],cx=0.5,cy=0.5;
  const rec={items:[],under:[]};
  const R1=turnR(ctx,st,ox,oy,k,cx,cy,1,rec,K);a.draw(R1,tier,cx,cy,team,t);
  if(tier===3)rec.under.unshift(()=>{});
  rec.under.forEach(f=>f());
  const R2=turnR(ctx,st,ox,oy,k,cx,cy,2,rec,K);
  drawItems(ctx,st,R2,sortItems(rec.items),K);
  a.draw(R2,tier,cx,cy,team,t);
  return rec;
}

/* ================= CRITTERS ================= */
function quad(R,cx,cy,o,t){
  const s=o.s||1,ph=o.ph||0,mv=o.move!==false;
  const bx=(x,y,z,w,d,h,m)=>R.box(cx+x*s,cy+y*s,z*s,w*s,d*s,h*s,m);
  const L=o.L,W=o.W,H=o.H,lg=o.leg,c=o.c;const bob=mv?Math.abs(Math.sin((t+ph)*8))*0.03:0;const st=mv?Math.sin((t+ph)*16)*0.04:0;
  R.shadow(cx,cy,L*0.62*s,0.25);
  if(o.tail)o.tail(bx,L,W,H,lg+bob,t);
  const lw=Math.min(0.08,W*0.35);
  bx(-L/2+0.03,-W/2+0.01,Math.max(0,st),lw,lw,lg,o.legc||c);bx(L/2-0.04-lw,-W/2+0.01,Math.max(0,-st),lw,lw,lg,o.legc||c);
  const body=bx(-L/2,-W/2,lg+bob,L,W,H,c);
  if(o.belly)R.face(body,'y',0.1,0,0.9,0.35,o.belly);
  if(o.ridge)bx(-L/2+0.04,-0.04,lg+H+bob,L-0.1,0.08,0.05,o.ridge);
  if(o.sweater){R.both(body,0.45,0,1,1,o.sweater);R.both(body,0.45,0.45,1,0.6,'white');}
  if(o.band){bx(L/2-0.12,-W/2-0.01,lg+H*0.35+bob,0.1,W+0.02,H*0.7,o.band);}
  bx(-L/2+0.03,W/2-0.01-lw,Math.max(0,-st),lw,lw,lg,o.legc||c);bx(L/2-0.04-lw,W/2-0.01-lw,Math.max(0,st),lw,lw,lg,o.legc||c);
  const hl=o.hl,hw=o.hw,hh=o.hh,hz=lg+H*o.hzf+bob+(o.headBob?Math.sin((t+ph)*3)*0.02:0);
  if(o.neck)bx(L/2-0.08,-hw/2+0.02,lg+H*0.6+bob,0.12,hw-0.04,hz-(lg+H*0.6+bob),o.neckc||c);
  const head=bx(L/2-0.04,-hw/2,hz,hl,hw,hh,o.hc||c);
  if(o.face)R.face(head,'x',0,0,1,1,o.face);
  if(o.mask){R.face(head,'top',0.1,0.35,1,0.65,'white');R.face(head,'x',0.35,0,0.65,1,'white');}
  if(o.snout){const sn=bx(L/2-0.04+hl,-o.snout[1]/2,hz+0.01,o.snout[0],o.snout[1],o.snout[2],o.snoutc||c);R.face(sn,'x',0.25,0.55,0.75,1,o.nose||'dark');if(o.tusk){bx(L/2+hl+o.snout[0]-0.08,-o.snout[1]/2-0.02,hz+0.02,0.03,0.03,0.08,'white');bx(L/2+hl+o.snout[0]-0.08,o.snout[1]/2-0.01,hz+0.02,0.03,0.03,0.08,'white');}}
  R.face(head,'y',0.55,0.55,0.75,0.75,'dark');R.face(head,'x',0.08,0.55,0.25,0.75,'dark');R.face(head,'x',0.75,0.55,0.92,0.75,'dark');
  if(o.ears){const e=o.ears;bx(L/2-0.02,-hw/2+0.01,hz+hh,e[0],e[1],e[2],o.earc||c);bx(L/2-0.02,hw/2-0.01-e[1],hz+hh,e[0],e[1],e[2],o.earc||c);}
  if(o.antler){const az=hz+hh;[[-1],[1]].forEach(([sg])=>{const yy=sg<0?-hw/2+0.02:hw/2-0.05;bx(L/2+0.02,yy,az,0.03,0.03,0.22,'#7a5230');bx(L/2+0.02,yy+sg*0.06,az+0.12,0.03,0.08,0.03,'#7a5230');bx(L/2+0.02,yy+sg*0.08,az+0.12,0.03,0.03,0.12,'#7a5230');bx(L/2-0.06,yy,az+0.18,0.1,0.03,0.03,'#7a5230');});}
  if(o.collar)bx(L/2-0.08,-hw/2-0.01,hz-0.01,0.06,hw+0.02,0.04,o.collar);
  return {hz,head};
}
const CR={};
CR.lobo={n:'El Lobo Foráneo',es:'Lobo · from the pack',sprite:'wolf',rar:'r',joke:'Came down from the north for a job interview. Still looking for a place.',plain:'Rare. At night it howls, and units nearby move 30% slower for 3 seconds.',maps:'Any map at night; more common in Chapultepec',
 draw(R,cx,cy,t,band){const howl=((t%6)>4.6);quad(R,cx,cy,{L:0.66,W:0.22,H:0.2,leg:0.28,c:'#8a93a6',belly:'#e3e6ec',ridge:'#5c6372',legc:'#6a7180',hl:0.18,hw:0.18,hh:0.17,hzf:howl?1.4:0.85,neck:true,neckc:'#8a93a6',snout:[0.17,0.09,0.07],snoutc:'#e3e6ec',ears:[0.05,0.05,0.12],earc:'#5c6372',band,move:!howl,
   tail:(bx,L,W,H,z)=>{bx(-L/2-0.12,-0.05,z+H*0.5,0.14,0.1,0.1,'#6a7180');bx(-L/2-0.22,-0.05,z+H*0.8,0.12,0.1,0.12,'#5c6372');}},t);if(howl&&!R.sil){const s=R.P(cx+0.5,cy,0.8);R.ctx.fillStyle='#1d1530';R.ctx.font='900 9px Arial Black,sans-serif';R.ctx.fillText('auuu',s[0],s[1]);}}};
CR.jabali={n:'El Jabalí del Ajusco',es:'Jabalí · from the pack',sprite:'boar',rar:'r',joke:'Has never once used a crosswalk.',plain:'Charges down one street in a straight line, knocking back units and flattening a stall.',maps:'Narvarte and the southern map edges',
 draw(R,cx,cy,t,band){quad(R,cx,cy,{L:0.62,W:0.3,H:0.26,leg:0.12,c:'#4a3f3a',ridge:'#2a2220',legc:'#3a302c',hl:0.18,hw:0.24,hh:0.2,hzf:0.3,snout:[0.1,0.14,0.1],snoutc:'#6b5a52',nose:'#d98a8a',tusk:true,ears:[0.05,0.06,0.06],band,
   tail:(bx,L,W,H,z)=>bx(-L/2-0.06,-0.02,z+H*0.6,0.06,0.04,0.04,'#2a2220')},t);if(!R.sil){for(let i=0;i<3;i++){const k=(t*2+i/3)%1;const s=R.P(cx-0.5-k*0.3,cy,0.05);R.ctx.fillStyle='rgba(200,180,150,'+(0.6*(1-k))+')';R.ctx.beginPath();R.ctx.arc(s[0],s[1],2+k*3,0,7);R.ctx.fill();}}}};
CR.venado={n:'El Venado de la foto',es:'Venado · from the pack',sprite:'stag',rar:'u',joke:'Everyone stops for the photo. Everyone.',plain:'Units nearby pause for 1 second to take a photo. Influencers nearby gain 10% more aura.',maps:'Chapultepec and Copilco (the Pedregal reserve)',
 draw(R,cx,cy,t,band){quad(R,cx,cy,{L:0.56,W:0.22,H:0.22,leg:0.34,c:'#b98a5a',belly:'#f4e6cf',legc:'#9a7048',hl:0.16,hw:0.16,hh:0.16,hzf:1.25,neck:true,snout:[0.08,0.09,0.07],snoutc:'#d9b48a',ears:[0.04,0.05,0.07],antler:true,band,move:false,headBob:true,
   tail:(bx,L,W,H,z)=>bx(-L/2-0.05,-0.04,z+H*0.6,0.05,0.08,0.08,'#f4e6cf')},t);if(!R.sil&&((t*0.7)%2)<0.15){const s=R.P(cx,cy,1.2);R.ctx.fillStyle='rgba(255,255,255,.7)';R.ctx.beginPath();R.ctx.arc(s[0]+10,s[1]-4,5,0,7);R.ctx.fill();}}};
CR.tlalcoyote={n:'El Tlalcoyote',es:'Tejón · from the pack',sprite:'badger',rar:'u',joke:'The only crew in the city that finishes an obra on time.',plain:'Burrows in at one edge of the map and comes out at another, leaving a tunnel your units can use for 20 seconds.',maps:'Copilco and Chapultepec',
 draw(R,cx,cy,t,band){const dig=(t%5)>3.6;if(dig&&!R.sil){const s=R.P(cx,cy,0);R.ctx.fillStyle='#5a3a2a';R.ctx.beginPath();R.ctx.ellipse(s[0],s[1],14,7,0,0,7);R.ctx.fill();for(let i=0;i<5;i++){const k=(t*3+i/5)%1;const p=R.P(cx-0.2+i*0.1,cy+0.1,k*0.4);R.ctx.fillStyle='#8a6a4a';R.ctx.fillRect(p[0],p[1],2.5,2.5);}}
   quad(R,cx,cy,{L:0.56,W:0.32,H:0.16,leg:dig?0.0:0.08,c:'#6b6f78',belly:'#9a9ea8',legc:'#2c2c36',hl:0.16,hw:0.22,hh:0.13,hzf:0.3,mask:true,snout:[0.07,0.08,0.06],snoutc:'#2c2c36',ears:[0.04,0.05,0.04],band,move:!dig,
   tail:(bx,L,W,H,z)=>bx(-L/2-0.08,-0.04,z+H*0.4,0.08,0.08,0.06,'#6b6f78')},t);}};
CR.tlacuache={n:'El Tlacuache',es:'Tlacuache · new',rar:'c',joke:'Plays dead whenever the rent is due.',plain:'Snacks at resource sites. Scare it and it plays dead for 5 seconds, blocking that spot.',maps:'Every map, mostly at night',
 draw(R,cx,cy,t,band){const dead=((t%6)>3.8);if(dead){R.shadow(cx,cy,0.4);const b=R.box(cx-0.25,cy-0.13,0,0.5,0.26,0.16,'#c9c9cf');R.box(cx+0.22,cy-0.1,0.02,0.16,0.2,0.14,'#f4f1ea');[[-0.18,-0.1],[0.1,-0.1],[-0.18,0.06],[0.1,0.06]].forEach(d=>R.box(cx+d[0],cy+d[1],0.16,0.05,0.05,0.12,'#f2b8c0'));R.box(cx-0.55,cy-0.02,0.02,0.3,0.04,0.04,'#f2b8c0');if(!R.sil){const s=R.P(cx+0.3,cy,0.32);R.ctx.fillStyle='#1d1530';R.ctx.font='900 8px Arial Black';R.ctx.fillText('x x',s[0]-6,s[1]);}return;}
   quad(R,cx,cy,{L:0.46,W:0.24,H:0.2,leg:0.1,c:'#c9c9cf',legc:'#2c2c36',hl:0.16,hw:0.18,hh:0.15,hzf:0.45,hc:'#f4f1ea',snout:[0.1,0.07,0.06],snoutc:'#f4f1ea',nose:'#f28aa0',ears:[0.04,0.06,0.06],earc:'#2c2c36',band,
   tail:(bx,L,W,H,z,t)=>{bx(-L/2-0.3,-0.02,z+0.06,0.3,0.04,0.04,'#f2b8c0');bx(-L/2-0.34,-0.02,z+0.06,0.04,0.04,0.1,'#f2b8c0');}},t);}};
CR.ardilla={n:'La Ardilla de Chapultepec',es:'Ardilla · new',rar:'c',joke:'Has never once paid for a torta.',plain:'Steals 1 Food from the nearest unit carrying it, then runs up a tree.',maps:'La Roma parks, Chapultepec and Copilco',
 draw(R,cx,cy,t,band){R.shadow(cx,cy,0.3);const nib=Math.sin(t*14)*0.01;const tl=Math.sin(t*3)*0.02;
   R.box(cx-0.28,cy-0.07,0.05,0.12,0.14,0.32+tl,'#8a6a52');R.box(cx-0.3,cy-0.07,0.3+tl,0.18,0.14,0.14,'#8a6a52');R.box(cx-0.22,cy-0.07,0.42+tl,0.1,0.14,0.08,'#a8866a');
   R.box(cx-0.08,cy-0.1,0,0.06,0.06,0.06,'#6a4a3a');R.box(cx-0.08,cy+0.04,0,0.06,0.06,0.06,'#6a4a3a');
   const b=R.box(cx-0.12,cy-0.1,0.04,0.2,0.2,0.26,'#9a7a62');if(band)R.both(b,0,0.75,1,0.95,band);else R.face(b,'y',0.3,0,1,0.8,'#e8d8c0');
   R.box(cx+0.06,cy-0.06,0.2+nib,0.08,0.12,0.06,'pineapple');R.box(cx+0.06,cy-0.06,0.24+nib,0.08,0.12,0.02,'plant');
   const h=R.box(cx-0.1,cy-0.09,0.3,0.18,0.18,0.15,'#9a7a62');R.face(h,'x',0.2,0.5,0.35,0.7,'dark');R.face(h,'x',0.65,0.5,0.8,0.7,'dark');R.face(h,'x',0.4,0.15,0.6,0.3,'#f28aa0');
   R.box(cx-0.08,cy-0.09,0.45,0.04,0.04,0.06,'#8a6a52');R.box(cx-0.08,cy+0.05,0.45,0.04,0.04,0.06,'#8a6a52');}};
CR.firulais={n:'Firulais',es:'Perro callejero · new',rar:'c',joke:'Adopted by three armies. Loyal to whoever has tacos.',plain:'Follows the side with a Taquero on the field and reveals the fog around it.',maps:'Every map',
 draw(R,cx,cy,t,band){quad(R,cx,cy,{L:0.5,W:0.22,H:0.2,leg:0.18,c:'#d9a066',legc:'#c48a52',hl:0.17,hw:0.17,hh:0.16,hzf:0.7,snout:[0.08,0.09,0.07],ears:[0.05,0.04,0.05],earc:'#8a5a3b',sweater:band?null:'poblanos',band,ph:0.3,
   tail:(bx,L,W,H,z,t)=>{const w=Math.sin(t*16)*0.05;bx(-L/2-0.08,-0.02+w,z+H*0.7,0.08,0.04,0.12,'#d9a066');}},t);}};
CR.xolo={n:'El Xolo',es:'Xoloitzcuintle · new',rar:'r',joke:'Older than the city, and acts like it.',plain:'Sits by your flat: the next one who gets in costs 1 less patience.',maps:'Any street at night, after a boss',
 draw(R,cx,cy,t,band){quad(R,cx,cy,{L:0.5,W:0.19,H:0.2,leg:0.26,c:'#3d3944',legc:'#2e2a34',hl:0.15,hw:0.14,hh:0.15,hzf:0.95,neck:true,neckc:'#3d3944',snout:[0.12,0.08,0.06],snoutc:'#4a4552',nose:'#1d1530',ears:[0.04,0.05,0.14],earc:'#2e2a34',band,ph:0.5,
   tail:(bx,L,W,H,z,t)=>{const w=Math.sin(t*9)*0.03;bx(-L/2-0.04,-0.01+w,z+H*0.7,0.04,0.03,0.14,'#3d3944');bx(-L/2-0.06,-0.01+w,z+H*0.7+0.12,0.04,0.03,0.05,'#d9c9a8');}},t);}};
CR.palomas={n:'Las Palomas',es:'Palomas · new',rar:'c',joke:'They have a seat at every march.',plain:'A flock scatters when a fight starts nearby: a free warning that someone is coming.',maps:'Every map, around plazas and Cibeles',
 draw(R,cx,cy,t,band){[[0,0,0],[0.28,0.2,1.1],[-0.22,0.25,2.3]].forEach(([dx,dy,ph])=>{const pk=Math.max(0,Math.sin((t+ph)*5))*0.05;const x=cx+dx,y=cy+dy;R.shadow(x,y,0.18,0.2);
   R.box(x-0.03,y-0.01,0,0.02,0.02,0.06,'#d9707a');R.box(x+0.02,y-0.01,0,0.02,0.02,0.06,'#d9707a');R.box(x-0.14,y-0.06,0.06,0.24,0.12,0.12,'#9aa0b0');R.box(x-0.2,y-0.05,0.1,0.07,0.1,0.04,'#5a6070');
   const nk=R.box(x+0.06,y-0.05,0.14,0.07,0.1,0.06,'#6a9a8a');R.face(nk,'y',0,0,1,1,'#8a6aa8');const hd=R.box(x+0.08,y-0.045,0.19-pk,0.08,0.09,0.07,'#8a90a0');R.face(hd,'y',0.6,0.5,0.8,0.7,'dark');R.box(x+0.16,y-0.015,0.2-pk,0.04,0.03,0.02,'#2c2c36');});}};
CR.ajolote={n:'El Ajolote',es:'Ajolote · new',rar:'l',joke:'Can regrow anything. Even your hopes.',plain:'Legendary, Xochimilco only. The first side to reach it heals every unit by 20%.',maps:'Xochimilco (proposed map)',
 draw(R,cx,cy,t,band){R.ring(cx,cy,0.6,'rgba(120,220,255,.7)',1.2);const sw=Math.sin(t*4)*0.03;const b=R.box(cx-0.24,cy-0.09+sw,0.02,0.4,0.18,0.12,'#ffb3c7');R.box(cx-0.42,cy-0.03+sw,0.04,0.2,0.06,0.1,'#ffc8d6');
   const h=R.box(cx+0.12,cy-0.14,0.02,0.18,0.28,0.14,'#ffb3c7');R.face(h,'x',0.18,0.55,0.32,0.75,'dark');R.face(h,'x',0.68,0.55,0.82,0.75,'dark');R.face(h,'x',0.3,0.2,0.7,0.27,'mouth');
   [0,1,2].forEach(i=>{const w=Math.sin(t*6+i)*0.02;R.box(cx+0.12+i*0.05,cy-0.22+w,0.12+i*0.02,0.03,0.08,0.03,'#ff6f9a');R.box(cx+0.12+i*0.05,cy+0.14-w,0.12+i*0.02,0.03,0.08,0.03,'#ff6f9a');});
   [[-0.18,-0.12],[0.04,-0.12],[-0.18,0.08],[0.04,0.08]].forEach(d=>R.box(cx+d[0],cy+d[1]+sw,0,0.05,0.05,0.04,'#ff9ab4'));if(band)R.both(b,0.6,0.2,0.8,1,band);}};

