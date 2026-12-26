'use strict';
if(!Element.prototype.replaceChildren)Element.prototype.replaceChildren=function(...nodes){this.textContent="";this.append(...nodes)};
if(!Object.hasOwn)Object.hasOwn=(obj,key)=>Object.prototype.hasOwnProperty.call(obj,key);
const $=id=>document.getElementById(id),by=new Map(catalogue.map(p=>[p.id,p])),planes=['XY','XZ','YZ','XW','YW','ZW'],palette=[[75,229,191],[145,148,255],[255,168,88],[245,108,151],[226,215,112]],names={'7-0318':'Double square','7-0689':'Bent cross','7-0709':'Linked bars','6-0001':'Extended cross'},spanNames=['','','Fits a plane','Fits in 3D','Spans all four axes'];
const label=p=>settings[p.id]?.name||p.catalogue_names.join(' / ')||names[p.id]||'',kind=p=>p.id===p.mirror?'Achiral':'Chiral',pose=p=>({p,c:spawnPose(p)}),dims=c=>[0,1,2,3].map(i=>1+Math.max(...c.map(v=>v[i])));
let settings={},yaw=.65,pitch=.47,zoom=1,spin=false,linked=true,slots=[pose(by.get('5-0002'))],active=0,size=0,list=catalogue,historyStack=[],bags={'My 4D set':['4-0002','4-0003','4-0007','4-0006','5-0002','5-0003','5-0004']},timer;
const current=()=>slots[active],key='tet4d.lab.v2',oldKey='tet4d.lab.v1',formats=['tet4d.piece-lab.v1','tet4d.piece-lab.v2'];
function message(s,action){$('notice').hidden=false;$('notice').textContent=s+' ';if(action)$('notice').append(button(action[0],()=>{action[1]();$('notice').hidden=true}));clearTimeout(timer);timer=setTimeout(()=>$('notice').hidden=true,action?8000:2600)}
function validate(b){if(!b||typeof b!=='object'||Array.isArray(b))throw Error();for(let [n,ids] of Object.entries(b))if(!n.trim()||n.length>32||['__proto__','constructor','prototype'].includes(n)||!Array.isArray(ids)||ids.some(id=>!by.has(id))||ids.length!==new Set(ids).size)throw Error();return b}
// Per-piece choices: a name and a spawn pose. Anything else in a file is dropped.
function validateSettings(all){
 const clean={};
 for(const [id,entry] of Object.entries(all||{})){
  const piece=by.get(id);if(!piece||!entry||typeof entry!=='object')throw Error();
  const kept={};
  if(entry.name!==undefined){if(typeof entry.name!=='string'||!entry.name.trim()||entry.name.length>32)throw Error();kept.name=entry.name.trim()}
  if(entry.spawn!==undefined){if(!isPoseOf(piece,entry.spawn))throw Error();kept.spawn=entry.spawn}
  if(Object.keys(kept).length)clean[id]=kept
 }
 return clean
}
function isPoseOf(piece,cells){
 if(!Array.isArray(cells)||cells.some(v=>!Array.isArray(v)||v.length!==4||v.some(x=>!Number.isInteger(x))))return false;
 const wanted=signature(cells);return rotations.some(r=>signature(transform(piece.cells,r))===wanted)
}
function restore(data){return {bags:validate(data.bags),settings:validateSettings(data.settings)}}
function persist(){try{localStorage.setItem(key,JSON.stringify({bags,settings}));$('saved').textContent='Saved locally'}catch{$('saved').textContent='Export to save';message('Storage unavailable. Export to keep changes.')}}
try{const saved=localStorage.getItem(key),old=localStorage.getItem(oldKey);if(saved)({bags,settings}=restore(JSON.parse(saved)));else if(old)bags=validate(JSON.parse(old));$('saved').textContent='Local workspace'}catch{$('saved').textContent='Export to save'}
function button(t,fn,cls=''){let b=document.createElement('button');b.textContent=t;b.onclick=fn;b.className=cls;return b}
function bagExport(bags){const used=[...new Set(Object.values(bags).flat())];return {format:formats[1],bags,settings:Object.fromEntries(used.filter(id=>settings[id]).map(id=>[id,settings[id]])),pieces:used.map(id=>by.get(id))}}
function save(data,name){const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),3000)}
$('file').onchange=async e=>{try{let d=JSON.parse(await e.target.files[0].text());if(!formats.includes(d.format))throw Error();const next=restore(d);const how=await ask({title:'Import bags',text:'Add these bags to yours, or replace yours with this file?',buttons:[['Add to mine','add'],['Replace mine','replace']]});if(how){if(how.action==='replace')bags={};for(const [n,ids] of Object.entries(next.bags))bags[n]=[...new Set([...(bags[n]||[]),...ids])];settings=how.action==='replace'?next.settings:{...settings,...next.settings};persist();scopes();clearFilters();renderSets();message('Bags imported')}}catch{message('Use a valid Piece Lab bags export.')}e.target.value=''}
function draw(canvas,c,thumb=false,opt={}){
 let r=canvas.getBoundingClientRect(),w=r.width,h=r.height;if(!w||!h)return;
 let dpi=Math.min(devicePixelRatio,2);if(canvas.width!==Math.round(w*dpi)||canvas.height!==Math.round(h*dpi)){canvas.width=Math.round(w*dpi);canvas.height=Math.round(h*dpi)}
 let ctx=canvas.getContext('2d');ctx.setTransform(dpi,0,0,dpi,0,0);ctx.clearRect(0,0,w,h);
 let [X,Y,Z,W]=opt.bounds||dims(c),overlay=thumb||(opt.overlay??($('view').selectedIndex===1)),n=overlay?1:W,cols=n>2&&w/h<1.65?2:n,rows=Math.ceil(n/cols),cw=w/cols,ch=(h-(thumb?0:42))/rows;
 let a=opt.a??(thumb?.66:yaw),b=opt.b??(thumb?.48:pitch),C=Math.cos(a),S=Math.sin(a),U=Math.cos(b),V=Math.sin(b);
 let game=opt.game??thumb,proj=(game?projectGame:project)(a,b);
 let ext=overlay?(W-1)*.52:0,unit=Math.min(cw*.84/((X+ext)*Math.abs(C)+(Z+ext)*Math.abs(S)),(ch-(thumb?6:34))*.85/((X*Math.abs(S)+Z*Math.abs(C)+ext*1.5)*Math.abs(V)+(Y+ext)*U))*(opt.zoom??(thumb?1:zoom));
 unit=Math.max(2,unit);
 let centers=[];for(let k=0;k<n;k++){
 let ox=(k%cols+.5)*cw,oy=(Math.floor(k/cols)+.5)*ch+(thumb?0:34);
 let xy=v=>{let [x,y]=proj(v);return [ox+unit*x,oy+unit*y]};
 function path(points,stroke,fill,width=1){ctx.beginPath();points.forEach((v,i)=>(i ? ctx.lineTo(...xy(v)) : ctx.moveTo(...xy(v))));if(fill){ctx.closePath();ctx.fillStyle=fill;ctx.fill()}ctx.strokeStyle=stroke;ctx.lineWidth=width;ctx.lineJoin='round';ctx.stroke()}
 if(!thumb){
 ctx.textAlign='center';ctx.font='bold 12px monospace';ctx.fillStyle='rgb('+palette[k]+')';ctx.fillText(opt.projection?'XYZ · 2 cells here':overlay?'W · offset overlay':('W'+k+' · '+c.filter(v=>v[3]===k).length),ox,Math.floor(k/cols+1)*ch+29);
 if(!overlay){let y=game?Y/2+.06:-Y/2-.06;for(let i=0;i<=X;i++)path([[i-X/2,y,-Z/2],[i-X/2,y,Z/2]],'#53688188');for(let i=0;i<=Z;i++)path([[-X/2,y,i-Z/2],[X/2,y,i-Z/2]],'#53688188')}
 }
 let faces=[];
 for(let v of c){
 if(!overlay&&v[3]!==k)continue;
 let t=overlay?(v[3]-(W-1)/2)*.49:0,center=[v[0]-(X-1)/2+t,v[1]-(Y-1)/2+t,v[2]-(Z-1)/2-t];
 centers.push([c.indexOf(v),...xy(center)]);for(let i=0;i<3;i++){let normal=[0,0,0];normal[i]=1;let dep=proj(normal)[2];if(Math.abs(dep)<.00001)continue;
 let corners=[[-1,-1],[1,-1],[1,1],[-1,1]].map(([u,j])=>center.map((x,l)=>x+.475*(l===i?Math.sign(dep):l===(i+1)%3?u:j)));
 let scale=i===1?1.09:i===0?.64:.84;
 faces.push({slice:v[3],z:proj(center)[2]+.475*Math.abs(dep),corners,color:(opt.colors?.[c.indexOf(v)]||palette[v[3]]).map(x=>Math.min(255,Math.round(x*scale+(i===1?12:0))))})
 }}
 faces.sort((a,b)=>a.z-b.z);for(let f of faces){ctx.globalAlpha=opt.slice==null||opt.slice===f.slice?1:.17;path(f.corners,'#081822','rgb('+f.color+')',thumb?1:1.9);if(!thumb)path(f.corners,'#e1fff960',null,.65)}
 ctx.globalAlpha=1;
 }
 if(opt.graph||opt.numbers){
 let pts=Object.fromEntries(centers.map(([i,x,y])=>[i,[x,y]]));
 if(opt.graph)for(let [i,j] of metrics(c).edges){ctx.beginPath();ctx.moveTo(...pts[i]);if(c[i][3]!==c[j][3]&&opt.splitLinks&&Math.abs(pts[i][0]-pts[j][0])>60){
 let [x,y]=pts[i],[u,v]=pts[j],bend=c[i][2]?Math.min(50,h*.25):-Math.min(25,h*.12);
 ctx.bezierCurveTo(x+(u-x)*.16,y+bend,u-(u-x)*.16,v+bend,u,v)
 }else ctx.lineTo(...pts[j]);ctx.lineWidth=4;ctx.strokeStyle='#07131e';ctx.stroke();let route=opt.trace?.includes(i+1)&&opt.trace.includes(j+1);ctx.lineWidth=route?4:2;ctx.strokeStyle=route?'#ffb045':opt.trace?'#708095':'#fffab5';ctx.stroke()}
 for(let [i,x,y] of centers){ctx.beginPath();ctx.arc(x,y,h<182?7:9,0,7);let mark=opt.colors?.[i];ctx.fillStyle=mark?'rgb('+mark+')':'#0f1723';ctx.fill();ctx.strokeStyle=mark?'#182537':'#afc9df';ctx.lineWidth=1;ctx.stroke();ctx.fillStyle=mark?'#101820':'white';ctx.font=h<182?'bold 10px monospace':'bold 11px monospace';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(opt.numbers?.[i]??i+1,x,y)}
 }
}
function redraw(){slots.forEach((s,i)=>{let cv=$('cv'+i);if(!cv)return;let div=cv.parentElement;draw(cv,s.c,false,{slice:div.slice,game:true});if(showAxes)paintMap(div.querySelector('.triad'),projectGame(yaw,pitch))})}
function buildStage(){
 $('surface').replaceChildren();$('surface').classList.toggle('dual',slots.length===2);
 slots.forEach((s,i)=>{let div=document.createElement('div');div.className='pane';let cv=document.createElement('canvas');cv.id='cv'+i;cv.tabIndex=0;cv.setAttribute('aria-label','Piece view. Drag, or use Shift with the arrow keys, to orbit.');let cap=document.createElement('div');cap.className='caption spread';cap.id='cap'+i;div.append(cv,cap);attachMap(div);let ws=document.createElement('div');ws.className='strip';div.append(ws);$('surface').append(div);
 let start;cv.onpointerdown=e=>{active=i;update();start=[e.clientX,e.clientY,yaw,pitch];cv.setPointerCapture(e.pointerId);auto(false)};
 cv.onpointermove=e=>{if(start){yaw=start[2]+(e.clientX-start[0])*.012;pitch=Math.max(-1.5,Math.min(1.5,start[3]+(e.clientY-start[1])*.012));redraw()}};
 cv.onlostpointercapture=()=>start=null;cv.onwheel=e=>{e.preventDefault();zoom=Math.max(.45,Math.min(2.5,zoom*Math.exp(-e.deltaY*.001)));redraw()};
 });update()}
function auto(on){if(spin===on)return;spin=on;$('spin').textContent=spin?'Ⅱ Pause':'▷ Auto orbit';if(on)requestAnimationFrame(frame)}
function frame(){if(spin){yaw+=.008;redraw();requestAnimationFrame(frame)}}
$('spin').onclick=()=>auto(!spin);$('reset').onclick=()=>{auto(false);yaw=.65;pitch=.47;zoom=1;redraw()};$('view').onchange=redraw;
new ResizeObserver(redraw).observe($('surface'));
function saveTurn(){historyStack.push(slots.map(s=>s.c));if(historyStack.length>150)historyStack.shift()}
function change(fn){saveTurn();slots.forEach((s,i)=>{if(linked||i===active)s.c=fn(s)});update()}
// The game's own keys for a 4D turn: minus, then plus.
const turnKeys={XY:'RT',XZ:'FG',YZ:'VB',XW:'YU',YW:'HJ',ZW:'NM'},turnByKey={};
for(let p of planes){let d=document.createElement('div');d.innerHTML='<b>'+p+'</b>';for(let dir of [-1,1]){const letter=turnKeys[p][dir===1?1:0];turnByKey[letter.toLowerCase()]=()=>change(s=>gameTurn(s.c,p,dir));let b=button((dir===1?'+ ':'− ')+letter,turnByKey[letter.toLowerCase()]);b.title=p+(dir===1?' +90°':' −90°')+' · key '+letter;b.setAttribute('aria-label',b.title);b.onfocus=b.onmouseenter=()=>highlight(p);b.onblur=b.onmouseleave=()=>highlight('');d.append(b)}$('turns').append(d)}
$('restore').onclick=()=>change(s=>spawnPose(s.p));$('undo').onclick=()=>{let old=historyStack.pop();if(old){slots.forEach((s,i)=>s.c=old[i]);update()}};
$('link').onclick=()=>{linked=!linked;update()};
function scopes(){let sel=$('scope'),v=sel.value;sel.replaceChildren(new Option('All bags',''),...Object.keys(bags).map(n=>new Option(n,n)));sel.value=Object.hasOwn(bags,v)?v:''}
function renderBags(){let id=current().p.id;$('bags').replaceChildren();for(let [n,ids] of Object.entries(bags)){
 let d=document.createElement('div');d.className='bag';let has=ids.includes(id);
 let check=button(has?'✓':'+',()=>{if(has)ids.splice(ids.indexOf(id),1);else ids.push(id);persist();renderBags();renderSets();if($('scope').value===n)filter(false);else mark();message(id+(has?' removed from ':' added to ')+n)},has?'active':'');check.setAttribute('aria-label',(has?'Remove from ':'Add to ')+n);
 let name=button(n,()=>{clearFilters(n);if(list.length)choose(list[0])},$('scope').value===n?'mint':'');name.style.overflowWrap='anywhere';let count=document.createElement('span');count.textContent=ids.length;d.append(check,name,count,button('⋯',()=>editBag(n)));d.lastChild.setAttribute('aria-label','Rename or delete '+n);$('bags').append(d)
 }
 if(!Object.keys(bags).length)$('bags').innerHTML='<small>No bags. Create one, or copy a set from the Sets tab.</small>';
}
// One dialog for every question, because browsers may block prompt() and confirm().
function ask({title,text='',value,buttons}){
 return new Promise(resolve=>{
  const box=$('ask'),field=$('askValue');$('askTitle').textContent=title;$('askText').textContent=text;
  field.hidden=value===undefined;field.value=value||'';let answer=null;
  $('askButtons').replaceChildren(...buttons.map(([name,action],i)=>button(name,()=>{answer={action,value:field.value.trim()};box.close()},i?'':'primary')),button('Cancel',()=>box.close()));
  field.onkeydown=e=>{if(e.key==='Enter'){e.preventDefault();$('askButtons').firstChild.click()}};
  box.onclose=()=>resolve(answer);box.showModal();if(value!==undefined)field.select()
 })
}
const bagNameProblem=n=>!n?'Enter a name.':n.length>32?'Use at most 32 characters.':Object.hasOwn(bags,n)?'You already have a bag with that name.':['__proto__','constructor','prototype'].includes(n)?'Choose a different name.':'';
function bagsChanged(){persist();scopes();renderBags();renderSets()}
async function newBag(ids=[],value=''){
 const answer=await ask({title:'New bag',value,buttons:[['Create','create']]});if(!answer)return;
 const problem=bagNameProblem(answer.value);if(problem)return message(problem);
 bags[answer.value]=[...ids];bagsChanged();message('Created '+answer.value);return answer.value
}
async function editBag(name){
 const answer=await ask({title:'Bag '+name,text:bags[name].length+' pieces',value:name,buttons:[['Rename','rename'],['Delete bag','delete']]});if(!answer)return;
 if(answer.action==='delete'){const old=bags;bags=Object.fromEntries(Object.entries(bags).filter(([n])=>n!==name));bagsChanged();if($('scope').value==='')filter(false);message('Deleted '+name,['Undo',()=>{bags=old;bagsChanged()}]);return}
 if(answer.value===name)return;const problem=bagNameProblem(answer.value);if(problem)return message(problem);
 bags=Object.fromEntries(Object.entries(bags).map(([n,ids])=>[n===name?answer.value:n,ids]));bagsChanged()
}
$('spawnHere').onclick=()=>{const {p,c}=current();settings[p.id]={...settings[p.id],spawn:c};persist();update();renderSets();message('The piece will spawn in this pose')};
$('spawnAuto').onclick=()=>{const {p}=current();if(settings[p.id])delete settings[p.id].spawn;persist();update();renderSets()};
$('pieceName').onchange=e=>{const {p}=current(),name=e.target.value.trim().slice(0,32);settings[p.id]={...settings[p.id],name};if(!name)delete settings[p.id].name;persist();filter(false);renderSets()};
$('newbag').onclick=()=>newBag();
function mark(){let selected=$('grid').querySelector('.active');if(selected)selected.classList.remove('active');let b=$('p'+current().p.id);if(b){b.classList.add('active');b.lastChild.textContent=Object.values(bags).some(a=>a.includes(current().p.id))?'✓':''}}
function update(){
 let {p,c}=current(),dual=slots.length===2;
 $('title').textContent=label(p)||'Piece '+p.id;$('chiral').textContent=kind(p);
 $('stats').innerHTML=[['Cells',c.length],['Poses',p.orientations],['Edges',p.edges]].map(([n,v])=>'<div><small>'+n+'</small><b>'+v+'</b></div>').join('');
 $('detail').textContent=p.id+' · '+(p.mirror===p.id?'Self-mirror':'Mirror '+p.mirror)+' · '+(p.catalogue_names.length?'In Tet4D':'Not in Tet4D')+' · '+spanNames[p.span];
 const spawn=spawnPose(p);$('pieceName').value=settings[p.id]?.name||'';$('pieceName').placeholder=gameName(p);$('spawnHere').disabled=signature(spawn)===signature(c);$('spawnAuto').hidden=!settings[p.id]?.spawn;$('spawnNote').textContent='Spawns '+dims(spawn)[1]+' high, '+dims(spawn)[3]+' deep in W'+(settings[p.id]?.spawn?' · your pose':'');
 $('dims').textContent='XYZW  ·  '+dims(c).join(' × ');$('cells').textContent=p.id+'\n\n'+c.map(v=>v.join('   ')).join('\n');
 $('compare').textContent=dual?'End compare':'＋ Compare';$('mirror').disabled=p.mirror===p.id;$('link').hidden=!dual;$('link').className=linked?'active':'';$('link').textContent=linked?'Linked':'Unlinked';$('undo').disabled=!historyStack.length;
 $('assign').textContent='Assign '+p.id+' to';$('prev').disabled=$('next').disabled=!list.length;
 slots.forEach((s,i)=>{strip($('cv'+i).parentElement,s.c);$('cap'+i).innerHTML='<b class="mono '+(active===i?'mint':'mut')+'">'+(dual?(i?'B  ':'A  '):'')+s.p.id+(dual?'  '+label(s.p):'')+'</b><small>'+s.c.length+' cells · '+s.p.orientations+' poses'+(dual?' · '+kind(s.p):'')+'</small>'});
 renderBags();mark();redraw();$('stats').querySelectorAll('div').forEach((el,i)=>teachLink(el,[2,32,4][i]))
}
function choose(p){if(!p)return;slots[active]=pose(p);historyStack=[];update();$('p'+p.id)?.scrollIntoView({block:'nearest'})}
function compare(p){slots=[current(),pose(p)];active=1;historyStack=[];buildStage()}
$('mirror').onclick=()=>compare(by.get(current().p.mirror));
$('compare').onclick=()=>{if(slots.length===2){slots=[current()];active=0;historyStack=[];buildStage()}else compare(adj(1)||catalogue.find(p=>p!==current().p))};
function adj(d){let i=list.indexOf(current().p);return list[i<0?(d===1?0:list.length-1):(i+d+list.length)%list.length]}
$('prev').onclick=()=>choose(adj(-1));$('next').onclick=()=>choose(adj(1));
document.onkeydown=e=>{if($('labMain').hidden||e.target.matches('input,select')||document.querySelector('dialog[open]')||e.metaKey||e.ctrlKey||e.altKey)return;
 const turn=turnByKey[e.key.toLowerCase()];if(turn){e.preventDefault();turn();return}
 if(e.shiftKey&&e.key.startsWith('Arrow')){e.preventDefault();auto(false);if(e.key==='ArrowLeft')yaw-=.2;if(e.key==='ArrowRight')yaw+=.2;if(e.key==='ArrowUp')pitch=Math.max(-1.5,pitch-.2);if(e.key==='ArrowDown')pitch=Math.min(1.5,pitch+.2);redraw();return}
 if(e.key==='ArrowRight'||e.key==='ArrowLeft'){e.preventDefault();choose(adj(e.key==='ArrowRight'?1:-1))}};
let observer=new IntersectionObserver(entries=>{for(let e of entries)if(e.isIntersecting)draw(e.target,spawnPose(by.get(e.target.dataset.id)),true)},{root:$('grid'),rootMargin:'120px'});
function filter(top=true){
 let q=$('search').value.toLowerCase().trim(),sc=$('scope').value,h=$('hand').value,o=+$('orient').value;
 const span=+$('span').value;list=catalogue.filter(p=>(!span||p.span===span)&&(!size||p.cells.length===size)&&(!q||(p.id+' '+label(p)).toLowerCase().includes(q))&&(!sc||bags[sc].includes(p.id))&&(!h||kind(p)===h)&&(!o||p.orientations===o));
 if($('sort').selectedIndex===1)list.sort((a,b)=>a.orientations-b.orientations);if($('sort').selectedIndex===2)list.sort((a,b)=>b.edges-a.edges);
 $('count').textContent=list.length+' / '+catalogue.length;observer.disconnect();let g=$('grid'),frag=document.createDocumentFragment(),saved=new Set(Object.values(bags).flat());
 for(let p of list){let b=button(p.id,()=>choose(p));b.id='p'+p.id;b.title=label(p)||p.id;let cv=document.createElement('canvas');cv.dataset.id=p.id;b.prepend(cv);let tick=document.createElement('i');tick.textContent=saved.has(p.id)?'✓':'';b.append(tick);frag.append(b);observer.observe(cv)}
 g.replaceChildren(frag);if(!list.length)g.innerHTML='<small style="grid-column:1/-1">No matches. Browse all to select pieces.</small>';if(top)g.scrollTop=0;
 for(let b of $('sizes').children)b.classList.toggle('active',+b.dataset.n===size);update()
}
function clearFilters(sc=''){size=0;for(let id of ['hand','orient','sort','span'])$(id).selectedIndex=0;$('search').value='';$('scope').value=sc;filter()}
$('all').onclick=()=>clearFilters();
for(let n of [0,4,5,6,7]){let b=button(n?n+(n===4?' cells':''):'All',()=>{size=n;filter()});b.dataset.n=n;$('sizes').append(b)}
for(let n of [...new Set(catalogue.map(p=>p.orientations))].sort((a,b)=>a-b))$('orient').add(new Option(n+' poses',n));
for(const n of [4,3,2])$('span').add(new Option(spanNames[n],n));
$('all').textContent='Browse all '+catalogue.length;$('total').textContent=catalogue.length;
$('guideButton').onclick=()=>$('help').showModal();$('importButton').onclick=()=>$('file').click();$('coordsButton').onclick=()=>$('coords').showModal();
$('exportBags').onclick=()=>save(bagExport(bags),'Tet4D-bags.json');$('exportCatalogue').onclick=()=>save(catalogue,'Tet4D-catalogue.json');
for(const el of document.querySelectorAll('[data-lesson]'))el.onclick=()=>learn(+el.dataset.lesson);
for(let id of ['search','hand','orient','scope','sort','span'])$(id).oninput=()=>filter();
