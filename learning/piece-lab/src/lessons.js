let showShared=false;
let lesson=1,tick=0,swapped=false,custom=null,playing=null,extraTimer,orbitOffset=[0,0],resumeSpin=false,chosenFrame=0;
function highlight(p){highlighted=p;document.body.classList.toggle('litW',p.includes('W'));redraw()}
$('mapToggle').onclick=()=>{showAxes=!showAxes;document.body.classList.toggle('noaxes',!showAxes);$('mapToggle').classList.toggle('active',showAxes);redraw()};
$('snap').onchange=e=>{if(e.target.value!=='')snap(+e.target.value);e.target.value=''};
function teachLink(el,n){el.tabIndex=0;el.role='button';el.title='Explain '+topics[n-1][0];el.onclick=()=>learn(n);el.onkeydown=e=>{if(['Enter',' '].includes(e.key)){e.preventDefault();learn(n)}}}
teachLink($('chiral'),35);
function updateMenu(){
 let box=$('topics'),q=$('findTopic').value.toLowerCase();box.replaceChildren();let g=-1;
 topics.forEach((card,j)=>{let n=j+1,group=category(n);
 if(q&&!(card.join(' ')+' '+lessonsByGroup[group]+' '+n).toLowerCase().includes(q))return;
 if(group!==g){let h=document.createElement('h3');g=group;h.textContent=lessonsByGroup[g];box.append(h)}
 let b=button('',()=>learn(n,true),lesson===n?'active':'');b.innerHTML='<span>'+String(n).padStart(2,'0')+'</span>'+card[0];box.append(b)
 });if(!box.children.length)box.textContent='No matching concepts.'
}
function stopLesson(){clearInterval(playing);clearInterval(extraTimer);playing=null;$('replay').textContent='Replay'}
function showTab(name){for(const [tab,view] of [['labTab','labMain'],['setsTab','sets'],['learnTab','concepts']]){$(view).hidden=tab!==name;$(tab).className=tab===name?'active':''}}
function returnLab(p){stopLesson();showTab('labTab');if(p){clearFilters();choose(p)}redraw();if(resumeSpin)auto(true)}
function learn(n,keep=false){
 stopLesson();if($('concepts').hidden){resumeSpin=spin;auto(false)}
 showTab('learnTab');
 trial=null;lesson=n;tick=0;custom=null;swapped=false;orbitOffset=[0,0];let card=topics[n-1];
 $('chapter').textContent=lessonsByGroup[category(n)]+'   /   '+String(n).padStart(2,'0')+' of 43';$('question').textContent=card[1];$('lead').textContent=card[2];
 $('math').open=false;$('explain').innerHTML='<p>'+card[6]+'</p>';
 $('backLesson').disabled=n===1;$('forwardLesson').disabled=n===43;
 if(!keep)$('findTopic').value='';updateMenu();
 let activeItem=$('topics').querySelector('.active');if(activeItem&&!keep)$('topics').scrollTop=activeItem.offsetTop-$('topics').offsetTop-80;
 $('reading').scrollTop=0;renderPair();extras();
 if(matchMedia('(max-width:850px)').matches)$('reading').scrollIntoView()
}
function ctx2(cv){let {width:w,height:h}=cv.getBoundingClientRect();cv.width=Math.round(w*2);cv.height=Math.round(h*2);let g=cv.getContext('2d');g.scale(2,2);g.textAlign='center';g.textBaseline='middle';return [g,w,h]}
function diagram(cv,right){
 let [g,w,h]=ctx2(cv),color=right?'#ffba80':'#69edc5';
 function txt(s,x,y,font='13px monospace',fill='#e8f2ff'){g.fillStyle=fill;g.font=font;g.fillText(s,x,y,w-18)}
 if(lesson===31){
 let vals=['+X','+Y','+Z',right?'−W':'+W'];
 for(let i=0;i<4;i++){let x=w*(i+.5)/4,shown=i<=[0,2,3][tick];
 g.fillStyle=shown?'#283f54':'#1c2633';g.fillRect(x-w*.104,h*.31,w*.208,48);txt(axes[i],x,h*.19);txt(shown?vals[i]:'?',x,h*.31+24,'bold 17px monospace',shown?color:'#7a8a99');txt([8,6,4,1][i]+(i===3?' choice':' choices'),x,h*.31+69,'11px monospace')}
 txt(['8 ways to place X','8 × 6 × 4 = 192',right?'det −1 · reflected':'det +1 · proper'][tick],w/2,h*.85,'bold 15px monospace',color);return
 }
 if(lesson===39){
 let data=right?[3,35,412]:[4,52,709];
 data.forEach((v,i)=>{let y=h*(.18+i*.22);txt((i+5)+' cells',42,y);if(i<=tick){g.fillStyle=color;g.fillRect(81,y-8,Math.max(3,(w-150)*v/709),16);txt(v,w-33,y)}});
 txt('Total   '+data.slice(0,tick+1).reduce((a,b)=>a+b,0),w/2,h*.87,'bold 18px monospace',color);return
 }
 let arr=lesson===41?['5-0001','6-0001','7-0318']:['7-0318'];
 arr.forEach((s,i)=>{let visible=lesson===41?(tick!==1||right||i===1):tick===1||(tick===2&&right);let y=h/2+44*(i-(arr.length-1)/2);g.fillStyle=visible?'#233c4d':'#141c27';g.fillRect(w*.17,y-18,w*.66,36);txt((visible?'✓  ':'—  ')+s,w/2,y,'bold 15px monospace',visible?color:'#8496aa')})
}
function evidence(n,r){if(n===31&&tick<2)return ['First arrow · 8 choices','Three arrows · 192 choices'][tick];if(n===31)return r?'Opposite sign on W':'Last sign determined by parity';if(n===39)return r?'Identify mirror pairs':'Proper rotations only';return 'Temporary demonstration · no saved edits'}
function paintScenes(){
 if($('concepts').hidden)return;
 for(let cv of $('pair').querySelectorAll('canvas.model')){
 let r=cv.dataset.side==='1',s=trial?trial.panels[+r]:scenario(lesson,tick,r,custom);
 if(s.lines){trialChart(cv,s,r);continue}
 s.opt={...s.opt};
 if(s.special){diagram(cv,r);continue}
 s.opt.a+=orbitOffset[0];s.opt.b=Math.min(Math.PI/2,Math.max(-Math.PI/2,s.opt.b+orbitOffset[1]));

 if(!trial&&lesson===19&&tick&&showShared)s.opt.colors=s.c.map((_,i)=>i<=(r?1:0)?orange:null);
 draw(cv,s.c,false,s.opt);
 let tri=cv.parentNode.querySelector('.triad');if(tri)paintMap(tri,project(s.opt.a,s.opt.b))
 }
}
function renderPair(){
 if(!tick)showShared=false;let n=lesson,card=topics[n-1],pair=$('pair');pair.replaceChildren();
 for(let right of (swapped?[true,false]:[false,true])){
 let s=trial?trial.panels[+right]:scenario(n,tick,right,custom),section=document.createElement('section'),scene=document.createElement('div'),cv=document.createElement('canvas');
 section.className=right?'other':'';scene.className='scene';cv.className='model';cv.dataset.side=+right;scene.append(cv);
 let heading=custom?(right?([3,4,5,6,7,8,13].includes(n)?'Face graph':'Transformed'):'Selected pose'):card[right?4:3];
 section.innerHTML='<div class="spread wrap"><span class="kicker">'+(right?'B · Contrast':'A · Example')+'</span><b>'+heading+'</b></div>';section.append(scene);
 if(!custom&&!tick&&[1,2,3,4,5,11,12,13,14,15,16,19,20,21,22,23,24,25,26,27,28,31,34,41,42,43].includes(n))section.querySelector('b').textContent='Starting view';

 if(!custom&&n===35&&tick>0&&!right)section.querySelector('b').textContent=tick===1?'After rotation · mismatch':'After reflection · match';
 if(!custom&&n===24&&tick===1)section.querySelector('b').textContent=right?'XY · still three layers':'XW · now two layers';
 if(trial){section.querySelector('b').textContent=s.title;section.querySelector('.kicker').textContent=right?'B':'A';heading=s.title}
 let footer=document.createElement('div');footer.className='evidence';footer.textContent=trial?s.note:s.special?evidence(n,right):plainEvidence(s,n,right);section.append(footer);pair.append(section);
 if(!s.special){
 cv.setAttribute('aria-label',heading+' · '+s.note);let start;
 cv.onpointerdown=e=>{start=[e.clientX,e.clientY,...orbitOffset];cv.setPointerCapture(e.pointerId)};
 cv.onpointermove=e=>{if(start){orbitOffset=[start[2]+(e.clientX-start[0])*.012,start[3]+(e.clientY-start[1])*.012];paintScenes()}};
 cv.onlostpointercapture=()=>start=null;
 if(s.cam){let el=document.createElement('canvas');el.className='triad';el.height=el.width=192;scene.append(el)}
 }
 }
 instruction();if(n===19)$('explore').textContent=showShared?'Hide shared cells':'Show shared cells';
 trialControls();let box=$('transfer');box.replaceChildren();
 if([4,5,6,7,8,12,13,14,24,30,32,33,34,35,36,37,43].includes(n))box.append(button(custom?'Restore worked example':'Try selected piece · '+current().p.id,()=>{stopLesson();trial=null;custom=custom?null:{...current().p,cells:current().c};tick=custom?1:0;renderPair();extras();focusDemo()}));
 let samples=['A','A','A','F','A','C','F','A','A','A','E','F','E','E','F','E','F','F','F','A','A','E','E','E','E','E','B','E','E','B','A','A','G','C','C','B','A','D','F','A','E','F','E'];
 let p=by.get(ids[samples[n-1]]);
 box.append(button('Open '+p.id+' in Lab',()=>returnLab(p)),button('Back to my Lab',()=>returnLab()));
 paintScenes()
}
function focusDemo(){
 let area=$('reading'),pair=$('pair'),tools=$('lessonTools');
 if(matchMedia('(max-width:850px)').matches){if(area.getBoundingClientRect().top<0)area.scrollIntoView()}
 else if(pair.getBoundingClientRect().top<tools.getBoundingClientRect().bottom)area.scrollTop=0
}
function advance(){tick=tick===lastStage()?0:tick+1;renderPair()}
$('step').onclick=()=>{stopLesson();focusDemo();orbitOffset=[0,0];if(trial){trial=null;renderPair()}else if(custom){custom=null;tick=0;renderPair();extras()}else advance()};
$('prevStage').onclick=()=>{focusDemo();if(trial){trial=trial.previous;orbitOffset=[0,0];renderPair();return}jump(Math.max(0,tick-1))};
$('orbitL').onclick=()=>{orbitOffset[0]-=Math.PI/6;paintScenes()};
$('orbitR').onclick=()=>{orbitOffset[0]+=Math.PI/6;paintScenes()};
$('homeCamera').onclick=()=>{orbitOffset=[0,0];paintScenes()};
$('explore').onclick=()=>{
 if(lesson===19){stopLesson();tick=1;showShared=!showShared;renderPair();focusDemo();return}
 $('special').scrollIntoView({block:'start'})
};
$('goOn').onclick=()=>lesson===43?returnLab():learn(lesson+1);
$('swap').onclick=()=>{focusDemo();swapped=!swapped;renderPair()};
$('restart').onclick=()=>learn(lesson,true);$('replay').onclick=()=>{
 if(playing){stopLesson();return}trial=null;focusDemo();tick=0;orbitOffset=[0,0];renderPair();$('replay').textContent='Pause';
 playing=setInterval(()=>{advance();if(tick===lastStage())stopLesson()},matchMedia('(prefers-reduced-motion: reduce)').matches?5200:3500)
};
$('learnTab').onclick=()=>learn(lesson);$('labTab').onclick=()=>returnLab();$('findTopic').oninput=updateMenu;
$('backLesson').onclick=()=>learn(lesson-1);$('forwardLesson').onclick=()=>learn(lesson+1);
new ResizeObserver(paintScenes).observe($('pair'));
function frameName(r){return r.map(x=>(x<0?'−':'+')+axes[Math.abs(x)-1]).join(' ')}
function extras(){
 let n=lesson,el=$('special');el.replaceChildren();clearInterval(extraTimer);
 if(n===31){
 el.innerHTML='<h2>Explore all 384 signed frames</h2><p>Choose a tile to move the four arms around hub H. Each letter follows its original arm. A green tick means you can reach this arrangement by turning. A pink cross reverses the frame. Toggle the final sign to switch between the two. The determinant is +1 for a rotation and −1 for a reversal.</p><div id="frameOut"></div><div class="framegrid"></div><p>Every row has eight of each kind. The parity of the axis permutation and the number of minus signs together decide the determinant.</p><span class="equation">4! × 2⁴ ÷ 2 = 24 × 8 = 192</span>';
 let grid=el.querySelector('.framegrid');
 let frameModel=document.createElement('div');frameModel.className='scene';frameModel.innerHTML='<canvas style="height:195px"></canvas>';grid.before(frameModel);
 let flip=button('Toggle final sign',()=>select(chosenFrame^8));grid.before(flip);
 function select(i){chosenFrame=i;let r=signedFrames[i],det=determinant(r),steps=paths.get(r.join(','));grid.querySelector('.selected')?.classList.remove('selected');grid.children[i].classList.add('selected');let row=grid.children[i].getBoundingClientRect(),box=grid.getBoundingClientRect();if(row.bottom>box.bottom||row.top<box.top)grid.scrollTop+=row.top-box.top-58;draw(frameModel.firstChild,normalize(transform(shapes.A,r)),false,{overlay:false,a:.65,b:.47,zoom:1,numbers:['H','W','Z','Y','X']});
 $('frameOut').textContent='Output XYZW = ('+frameName(r)+') · det '+(det>0?'+1 · '+(steps.length?steps.map(([p,d])=>p+(d>0?'+':'−')).join(' → '):'Identity'):'−1 · orientation reversing')}
 signedFrames.forEach((r,i)=>{let b=button(determinant(r)>0?'✓':'×',()=>select(i),determinant(r)>0?'':'neg');b.title=frameName(r);b.setAttribute('aria-label',b.title);grid.append(b)});select(chosenFrame);
 $('explain').innerHTML+='<p>After X, Y and Z are fixed, reversing W alone switches the determinant sign. The last choice is forced. Each quarter-turn exchanges two axes with one sign reversal. Once the axes are ordered, paired sign changes are half-turns. The six plane controls therefore reach the entire proper group.</p><p>In dimension d the count is d! × 2ᵈ⁻¹. This gives 4 in two dimensions, 24 in three and 192 in four.</p>'
 }
 if([30,32,33,35,36].includes(n)){
 let p=custom||by.get(n===35?'5-0003':n===36?'5-0002':n===33?'7-0688':'5-0001');
 el.innerHTML='<h2>Rotation test</h2><p>Choose a piece to check every legal rotation. Compare Original with X reflection. When a match exists, Replay match shows the turns.</p><div class="row wrap" id="proofButtons"></div><div id="proofText"></div><div class="row wrap" id="proofMoves"></div><div id="proofStatus" role="status"></div><div id="proofViz" class="scene"><canvas style="height:195px"></canvas></div>';
 let cv=$('proofViz').firstChild;
 function run(q){
 clearInterval(extraTimer);let m=proof(q.cells),match=m.witness!==null;
 $('proofText').innerHTML='<p><b>'+q.id+'</b> · '+(match?'Achiral · the mirror is reachable':'Chiral · the mirror belongs to '+q.mirror)+'</p><span class="equation">192 ÷ '+m.fixed+' = '+m.poses+' poses</span><p>'+ (match&&!m.witness.length?'The original already matches its mirror.':match?'Press Replay match to see the turns that reach the mirror. The sequence is '+(m.witness.map(([p,d])=>p+(d>0?' +90°':' −90°')).join(' → ')||'the identity')+'.':'All 192 rotations checked. Zero matches to the X reflection. The two sets of poses are disjoint.')+'</p>';
 function show(c,label='Original'){$('proofStatus').textContent=label;draw(cv,c,false,{overlay:false,a:.65,b:.47,zoom:1})}
 let actions=$('proofMoves');actions.replaceChildren();show(q.cells);
 actions.append(button('Original',()=>{clearInterval(extraTimer);show(q.cells)}),button('X reflection',()=>{clearInterval(extraTimer);show(reflect(q.cells),'Target · X reflection')}));
 if(match&&m.witness.length)actions.append(button('Replay match',()=>{clearInterval(extraTimer);let c=q.cells,j=0;show(c);if(!m.witness.length)return;extraTimer=setInterval(()=>{let [plane,d]=m.witness[j++];c=rotate(c,plane,d);show(c,'Turn '+j+' of '+m.witness.length+' · '+plane+(d>0?' +90°':' −90°')+(j===m.witness.length?' · mirror matched':''));if(j===m.witness.length)clearInterval(extraTimer)},700)}));
 }
 for(let q of [by.get('5-0001'),by.get('5-0002'),by.get('5-0003'),current().p])$('proofButtons').append(button(q===current().p&&$('proofButtons').children.length===3?'My selection':q.id,()=>run(q)));
 run(p);
 if(n===35){
 $('explain').innerHTML+='<p>A reflection of a planar shape can be reached by turning it over in 3D. Similarly, when all cells lie at W = 0, an XW half-turn reverses X while W remains zero. Full rank removes this spare direction, but does not guarantee chirality.</p>';
 let proof=document.createElement('div');proof.innerHTML='<h2>Why a turn cannot match these paths</h2><p>Each letter is one step along the numbered path. The determinant records which way those four steps are ordered. Reverse both paths and watch the last column. Their signs stay opposite, so a turn cannot match them.</p><div id="traceRows"></div>';el.prepend(proof);
 let reversed=false;function trace(){let steps=routes.map(path=>{let c=reversed?[...path].reverse():path;return c.slice(1).map((v,i)=>{let d=v.map((x,j)=>x-c[i][j]),k=d.findIndex(Boolean);return (k+1)*d[k]})});$('traceRows').innerHTML='<table><tr><th>Path</th><th>Steps</th><th>Determinant</th></tr>'+steps.map((s,i)=>'<tr><td>5-000'+(3+i)+'</td><td>'+frameName(s)+'</td><td>'+determinant(s)+'</td></tr>').join('')+'</table>'}
 trace();proof.append(button('Reverse both paths',()=>{reversed=!reversed;trace()}));
 }}
 if(n===22||n===23||n===24||n===26){
 el.innerHTML='<h2>Experiment with the six planes</h2><p>Press XW to move the orange tip T out of W. Reset and try XY. This turns the short arms but leaves T in place. Each click adds a 90° turn.</p><div id="mini" class="scene"><canvas style="height:240px"></canvas></div><div class="row wrap" id="planes"></div><p id="miniText"></p>';
 let c=shapes.E;function mini(move='Start'){draw($('mini').firstChild,c,false,{a:.66,b:.48,overlay:false,zoom:1,numbers:['H','W','T','Z','Y','X'],colors:c.map((_,i)=>i===2?orange:null)});$('miniText').textContent=move+' · T from hub H in (X, Y, Z, W) = ('+c[2].map((x,i)=>x-c[0][i]).join(', ')+')'}
 planes.forEach(p=>$('planes').append(button(p,()=>{c=rotate(c,p);mini(p+' +90°')})));$('planes').append(button('Reset',()=>{c=shapes.E;mini()}));mini()
 }
}
$('setsTab').onclick=()=>{stopLesson();auto(false);showTab('setsTab');renderSets()};
scopes();buildStage();filter();renderSets();
