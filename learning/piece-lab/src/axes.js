let highlighted='',showAxes=true;
const snaps=[[Math.PI/2,0],[0,Math.PI/2],[0,0]],viewNames=['Side','Top','Front'],ink=['#ff8894','#6ff6a8','#73bdff'];
function snap(i){auto(false);[yaw,pitch]=snaps[i];redraw()}
function mapParts(proj){
 let used=[],points=[];
 for(let i=0;i<3;i++){
  let [x,y,z]=proj(unit4(i)),end=Math.hypot(x,y)<.08;
  let a=Math.atan2(y,x),tx=end?48:48+36*Math.cos(a),ty=end?48:48+36*Math.sin(a);
  for(let n=0;n<12&&used.some(([u,v])=>Math.hypot(u-tx,v-ty)<22);n++){a+=.56;tx=48+36*Math.cos(a);ty=48+36*Math.sin(a)}
  used.push([tx,ty]);points.push({i,x:48+26*x,y:48+26*y,z,tx,ty,end})
 }
 return points.sort((a,b)=>a.z-b.z)
}
function paintMap(el,proj){
 el.proj=proj;
 let ctx=el.getContext('2d');ctx.setTransform(2,0,0,2,0,0);ctx.clearRect(0,0,96,96);
 el.parts=mapParts(proj);
 for(let {i,x,y,z,tx,ty,end} of el.parts){
 let col=ink[i],on=highlighted.includes(axes[i])||el.hover===i;
 ctx.strokeStyle=col;ctx.lineWidth=on?3.5:2;ctx.beginPath();ctx.moveTo(48,48);ctx.lineTo(x,y);ctx.stroke();
 if(!end){let a=Math.atan2(y-48,x-48);ctx.fillStyle=col;ctx.beginPath();ctx.moveTo(x,y);for(let s of [-1,1])ctx.lineTo(x-7*Math.cos(a+s*.44),y-7*Math.sin(a+s*.44));ctx.fill();ctx.lineWidth=.8;ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(tx,ty);ctx.stroke()}
 ctx.fillStyle=on?col:'#101923';ctx.beginPath();ctx.arc(tx,ty,10,0,7);ctx.fill();ctx.strokeStyle=col;ctx.lineWidth=1;ctx.stroke();
 ctx.fillStyle=on?'#0c1421':col;ctx.textAlign='center';ctx.textBaseline='middle';ctx.font='bold 11px monospace';ctx.fillText((end?(z>0?'⊙':'⊗'):'+')+axes[i],tx,ty)
 }}
function attachMap(div){
 let el=document.createElement('canvas');el.className='triad';el.height=el.width=192;el.setAttribute('aria-label','XYZ view indicator');div.append(el);
 function hit(e){
 let r=el.getBoundingClientRect(),x=(e.clientX-r.left)*96/r.width,y=(e.clientY-r.top)*96/r.height,best=Infinity,result=-1;
 for(let p of el.parts){let dx=p.x-48,dy=p.y-48,t=Math.max(.31,Math.min(1,((x-48)*dx+(y-48)*dy)/(dx*dx+dy*dy||1))),d=Math.min(Math.hypot(x-p.tx,y-p.ty)-11,p.end?Infinity:Math.hypot(x-48-dx*t,y-48-dy*t)-4);if(d<=0&&d<best){best=d;result=p.i}}
 return result}
 let start;
 el.onpointerdown=e=>{start=[e.clientX,e.clientY,yaw,pitch,hit(e)];el.setPointerCapture(e.pointerId);auto(false)};
 el.onpointermove=e=>{if(start&&Math.hypot(e.clientX-start[0],e.clientY-start[1])>5){start[4]=-1;yaw=start[2]+(e.clientX-start[0])*.012;pitch=Math.max(-1.5,Math.min(1.5,start[3]+(e.clientY-start[1])*.012))}
 el.hover=hit(e);el.title=viewNames[el.hover]||'Drag to orbit';el.style.cursor=el.hover>=0?'pointer':'grab';redraw()};
 el.onpointerup=e=>{if(start&&start[4]>=0&&hit(e)===start[4])snap(start[4]);start=null};
 el.onpointercancel=()=>start=null;el.onpointerleave=()=>{el.hover=-1;redraw()};
}
function strip(div,c){
 let box=div.querySelector('.strip');
 let counts=Array.from({length:dims(c)[3]},(_,k)=>c.filter(v=>v[3]===k).length),key=counts.join();
 if(box.dataset.key===key)return;box.dataset.key=key;box.replaceChildren();
 counts.forEach((n,i)=>{let b=button('W'+i+' · '+n,()=>{});b.style.color='rgb('+palette[i]+')';b.title='Slice '+i+' · '+n+' cells';
 b.onfocus=b.onmouseenter=()=>{div.slice=i;redraw()};b.onblur=b.onmouseleave=()=>{div.slice=null;redraw()};box.append(b)})
}
