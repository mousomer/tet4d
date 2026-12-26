// Inputs are local to the current lesson. No trial writes to Lab selections.
const controlsByLesson=[
 ['Place a second cell','Along X','Along W','Same spot'],
 ['Try a fifth address','0000','0001','1100'],
 ['Choose the offset from cell 1','+X','+W','+X and Y'],
 ['Build four cells','Square','Bar','T branch'],
 ['Change the bridge to W2','Add bridge','Cut bridge','Move bridge'],
 ['Inspect one cell','Hub','X tip','W tip'],
 ['Trace a loop or remove a cell','Cut corner','Cut hub','Restore','Trace 1','Trace 2'],
 ['Grow a flat L','Add Z','Add Z and W','Stay flat'],
 ['Change the diagonal','Two ends','Add a bend','Add all arms'],
 ['Build from one cell','2 arms','3 arms','4 arms'],
 ['Fill the bounding box','W0 only','All layers','Only tips'],
 ['Isolate a layer','W0','W1','Both'],
 ['Set the second W value','W1','W2','Bridge W2'],
 ['Choose a view of B','Overlay','Slices','W0 only'],
 ['Project onto XYZ','Stack in W','Shift X','Shift Z'],
 ['Move the view or the shape','Orbit 45°','Turn XY','Turn XW'],
 ['Choose the viewing axis','X side','Y top','Z front'],
 ['Look past the front cell','Head on','Tilt 30°','Side view'],
 ['Add a square to XY','Along ZW','Along XZ','Along YW'],
 ['Move cells along X','All +1','All +2','Tip only'],
 ['Choose what to normalize','Shift only','Turn + shift','Turn only'],
 ['Apply a quarter-turn','XY','XZ','YZ','XW','YW','ZW'],
 ['Turn the orange arm','XY +90°','XY −90°','XZ +90°'],
 ['Turn the long arm','XW','YW','ZW','XY'],
 ['Build or undo a turn','XY +90°','XY −90°','Half-turn'],
 ['Choose the next turn','XY','YZ','XZ'],
 ['Transform the staircase','Turn XY','Turn XW','Mirror X'],
 ['Choose which pieces turn','Both XW','A only XY','B only XY'],
 ['Place a block, then turn','Block Y','Block Z','Clear','Try turn'],
 ['Test which sites stay filled','Cycle XYZ','Turn XY','Flip X and Y','Original'],
 ['Change the frame','Swap X/Y','Flip W','Flip X'],
 ['Count poses for a piece','Cross','Branch','Staircase'],
 ['Compare with a 5-cell branch','5-cell cross','6-cell cross','7-cell cross'],
 ['Reverse directions','X only','Y only','X and Y'],
 ['Try to match the mirror','Turn ZW','Turn XY','Reflect Z/W','Try cross'],
 ['Test a mirror match','Cross','Branch','Staircase'],
 ['Move or change the mark','Cycle XYZ','Mark W','Mark X'],
 ['Align B with the target','Turn XY','Turn YW −','Turn XW'],
 ['Toggle sizes in the count','5 cells','6 cells','7 cells'],
 ['Check a candidate','Cross','Staircase','Double square'],
 ['Filter a practice bag','5 cells','6 cells','7 cells','All'],
 ['Toggle practice membership','Bag A','Bag B','Both bags'],
 ['Change a practice export','Turn XW','Turn XY','Change piece']
];
let trial=null;
const counts=c=>Array.from({length:dims(c)[3]},(_,k)=>c.filter(v=>v[3]===k).length).join(' / ');
function experiment(n,i,prev){
 const {A,B,C,D,E,F,G}=shapes;
 let name=i<0?'Reverse order':controlsByLesson[n-1][i+1],state={...prev},feedback='',a,b;
 const panel=(c,title,note,opt={},cam=false)=>({c,title,note:note||c.length+' cells · W counts '+counts(c),opt:{a:.65,b:.47,overlay:false,zoom:1,...opt},cam});
 const graph=(c,title,note,opt={})=>{
 let m=metrics(c);
 return panel(c,title,note||m.edges.length+(m.edges.length===1?' link':' links')+' · '+m.components+' group'+(m.components===1?'':'s'),{graph:true,...opt})};
 const rows=(title,lines,note)=>({title,lines,note,special:'trial',opt:{}});
 const same=(x,y)=>signature(x)===signature(y);
 const vector=(c,j=1)=>{let v=c[j].map((x,k)=>x-c[0][k]),d=v.findIndex(Boolean);return (v[d]<0?'−':'+')+axes[d]};
 const marked=(c,title)=>panel(c,title,'Orange tip at '+vector(c),{numbers:['H','X','Y','Z','W'],colors:markTip(c)},true);
 const stats=c=>{let m=proof(c);return m.fixed+' × '+m.poses+' = 192'};
 const marks=c=>({numbers:c.map((_,j)=>j+1)});
 switch(n){
 case 1:case 2:{
 let src=n===1?[O]:tip,v=(n===1?[X,W,O]:[O,W,add(X,Y)])[i],duplicate=src.some(q=>q.join()===v.join()),c=duplicate?src:[...src,v];
 a=panel(src,'Original',src.length+(n===1?' cell':' cells'));
 b=panel(c,duplicate?'Already occupied':'New cell',c.length+(c.length===1?' cell':' cells')+' · '+v.join(''),{colors:c.map(q=>q.join()===v.join()?orange:null)});
 feedback='The orange address '+v.join('')+(duplicate?' was occupied. A duplicate cannot increase the count.':' was free. The piece gains one cell.');break}
 case 3:case 13:{
 let c=n===3?[O,[X,W,add(X,Y)][i]]:[[O,W],[O,add(W,W)],[O,W,add(W,W)]][i];
 a=graph([O,W],'One W step');b=graph(c,name);
 feedback=metrics(c).components===1?(c.length===3?'The middle cell supplies two consecutive W links.':'One coordinate differs by one. The cells share a face.'):'Two steps separate the cells. There is no direct face link.';break}
 case 4:{
 let c=[square,bar,[[1,0,0,0],O,[2,0,0,0],[1,1,0,0]]][i],m=metrics(c);
 a=graph(bar,'Straight bar');b=graph(c,name,'Links '+m.edges.length+' · most at one cell '+Math.max(...m.degree));
 feedback=['Closing the square gives the fourth cell two neighbors.','A bar has three links and two ends. Can you close a loop?','The middle cell has three neighbors. The total stays at three links.'][i];break}
 case 5:{
 let gap=[...tip,add(W,W)],c=i===1?gap:[...gap,i?add(X,W):W];
 a=graph(gap,'Open gap');b=graph(c,name);
 feedback=i===0?'The new cell touches W0 and W2 at the same XYZ address.':i===1?'W2 has no neighbor. Put the bridge back to reconnect it.':'The bridge reaches W0, but its X coordinate misses the isolated tip.';break}
 case 6:{
 let j=[0,4,1][i],m=metrics(A),near=m.edges.filter(e=>e.includes(j)).flat();
 a=graph(A,'All links');b=graph(A,name,'Cell '+(j+1)+' · degree '+m.degree[j],{colors:A.map((_,k)=>k===j?orange:near.includes(k)?[81,218,194]:[91,106,135])});
 feedback='The orange cell has '+m.degree[j]+(j?' neighbor. Its only link leads to the hub.':' neighbors. Follow its four links to the tips.');break}
 case 7:{
 if(i>=3){
 const path=i===3?[1,2,4,3]:[1,5,7,6],colors=F.map((_,j)=>path.includes(j+1)?orange:null);
 a=graph(F,'Both loops','2 loops',{splitLinks:true});
 b=graph(F,name,[...path,1].join(' → '),{splitLinks:true,colors,trace:path});
 feedback='The orange route returns to cell 1 without repeating a link. Both loops use that hub.';break
 }
 let c=F.filter((_,k)=>k!==[6,0,-1][i]),m=metrics(c);
 a=graph(F,'Two loops','2 loops',{splitLinks:true});b=graph(c,name,m.cycles+(m.cycles===1?' loop':' loops')+' · '+m.components+(m.components===1?' group':' groups'),{splitLinks:true});
 feedback=['Only the square through W survives.','Both loops used the hub. Removing it separates two paths.','Both squares close. Try removing a cell they share.'][i];break}
 case 8:case 9:case 10:{
 let src=n===9?[O,[1,1,1,1]]:n===8?tip.slice(0,3):[O];
 let c=n===8?[tip,A,square][i]:n===9?[src,[O,X,[1,1,1,1]],A][i]:[O,X,Y,Z,W].slice(0,3+i);
 const rankPanel=(v,t)=>graph(v,t,v.length+(v.length===1?' cell':' cells')+' · rank '+metrics(v).rank);
 a=rankPanel(src,'Starting points');b=rankPanel(c,name);
 feedback='Rank '+metrics(c).rank+' counts independent directions. '+(n===9?'All four coordinates vary in every option.':n===10?'Each arm adds one direction to the hub.':'A fourth corner in XY still lies in the same plane.');break}
 case 11:{
 let c=scenario(11,1,true).c.filter(v=>i===1||(!i?!v[3]:v.reduce((x,y)=>x+y)===1||v[3]===2&&v.slice(0,3).every(x=>!x)));
 a=panel(E,'Starting piece','6 / 24 sites');b=panel(c,name,c.length+' / 24 sites',{bounds:[2,2,2,3]});
 feedback='The box stays 2 × 2 × 2 × 3. Your selection leaves '+(24-c.length)+' empty sites.';break}
 case 12:case 14:{
 let src=n===12?F:E,layer=n===12?(i===2?null:i):i===2?0:null;
 a=panel(src,'All layers');b=panel(src,name,layer==null?'All '+src.length+' cells visible':src.filter(v=>v[3]===layer).length+' bright cells in W'+layer,{slice:layer,overlay:n===14&&!i});
 feedback=layer==null?(n===14&&!i?'The offset helps you see several layers together. Switch to slices to check real positions.':'Each W address gets its own view.'):'Only W'+layer+' is bright. The dim cells still belong to the piece.';break}
 case 15:{
 let c=[O,add(W,[O,X,Z][i])],flat=c.map(v=>[...v.slice(0,3),0]),u=flat[0].join()===flat[1].join()?[O]:flat;
 a=panel(c,'Two W layers');b=panel(u,'Drop W',u.length+(i?' distinct XYZ sites':' XYZ site'),{projection:!i,numbers:i?['1','1']:['2']});
 feedback=i?'Changing '+(i===1?'X':'Z')+' separates the projected addresses.':'Both cells land at one site. The label counts the two contributors.';break}
 case 16:{
 state.angle=(prev.angle||0)+(i?0:Math.PI/4);state.c=i?turn(prev.c||tip,i===1?'XY':'XW'):prev.c||tip;
 a=marked(tip,'Start');b=marked(state.c,'Your view');b.opt.a+=state.angle;
 feedback=i?'The piece turned. The axis map kept its direction.':'Only the axis map and viewpoint turned. The orange tip kept its world direction.';break}
 case 17:case 18:{
 let [x,y]=n===17?snaps[i]:[[0,Math.PI/6,Math.PI/2][i],0],c=n===17?tip:[O,Z];
 a=panel(c,n===17?'Exactly aligned':'Front',n===17?viewNames[i]:'2 cells · 1 silhouette',{a:n===17?x:0,b:n===17?y:0},true);
 b=panel(c,n===17?'Slight tilt':name,n===17?'Tilted view':'2 cells · '+name,{a:x+(n===17?.17:0),b:y+(n===17?(i===1?-.17:.17):0)},true);
 feedback=n===17?'In A the '+axes[i]+' axis points at you. In B its arrow has a visible length.':i?'The second cell was behind the first. Only the camera moved.':'Both cells share a line of sight. Choose Side view to separate them.';break}
 case 19:{
 let extra=[[Z,W,add(Z,W)],[Z,add(X,Z)],[W,add(Y,W)]][i],c=[...square,...extra];
 a=graph(square,'XY square');b=graph(c,name,(i?2:1)+' shared · '+c.length+' total',{splitLinks:true,colors:c.map((_,j)=>j===0||i&&j===i?orange:null)});
 feedback=i?'The gold edge runs along '+axes[i-1]+'. The second square adds only two new cells.':'Neither direction repeats. Only the gold corner is shared.';break}
 case 20:case 21:{
 let d=[n===21||i?2:1,0,0,0],src=n===21&&i?turn(A,'XY'):A,c=n===20&&i===2?[...tip,add(W,d)]:n===21&&i===2?src:shift(src,d);
 let opt={bounds:[4,2,2,2]},out=n===21?normalize(c):c;
 a=graph(n===21?c:A,n===21?'Before normalization':'Original',null,opt);
 b=graph(out,n===21?'After normalization':name,'Min X '+Math.min(...out.map(v=>v[0]))+' · '+metrics(out).edges.length+' links',opt);
 feedback=n===20?(same(A,c)?'All relative positions survived the shift.':'The tip moved alone and lost its link.'):same(A,out)?'Subtracting the smallest coordinates recovered the original pose.':'The minimum is zero. Normalization leaves the XY turn intact.';break}
 case 22:case 23:case 24:case 25:case 26:{
 let src=n===24?E:tip,seq=({22:planes,23:['XY','XY-','XZ'],24:['XW','YW','ZW','XY'],25:['XY','XY-','XY'],26:['XY','YZ','XZ']})[n];
 let moves=i<0?[...prev.moves].reverse():n===25&&i===2?['XY','XY']:[seq[i]];
 let c=turn(i<0?src:prev.c||src,...moves);state.c=c;state.moves=i<0?moves:[...(prev.moves||[]),...moves];
 const show=(v,t)=>n===24?panel(v,t,'Long arm '+vector(v,2)+' · W counts '+counts(v),{colors:v.map((_,k)=>k===2?orange:null),numbers:['H','W','T','Z','Y','X']},true):marked(v,t);
 a=i<0?show(prev.c,'Previous order'):show(src,'Starting pose');b=show(c,name);
 let restored=c.every((v,j)=>v.join()===src[j].join());
 feedback='Turns '+state.moves.slice(-6).join(' → ')+' · '+(restored?'All labeled cells are back at the start.':n===24?'Track T from hub H and compare W counts.':n===26?'Compare where X lands.':n===25?'Undo the last turn with its inverse.':'Follow the orange X relative to H. Each turn starts from B.');break}
 case 27:case 40:{
 let p=n===27?by.get(ids.C):by.get([ids.A,ids.C,ids.F][i]),c=n===27?[turn(C,'XY'),turn(C,'XW'),reflect(C)][i]:p.cells;
 let id=n===27&&i===2?p.mirror:p.id;
 a=panel(n===27?C:A,n===27?'Staircase':'Known match',n===27?ids.C:'CROSS4');b=graph(c,name,id+' · '+(by.get(id).catalogue_names.join(', ')||'No game name'));
 feedback=n===27?(id===p.id?'A turn changes pose but keeps the catalogue ID.':'The mirror has a different ID. No rotation reaches it.'):p.catalogue_names.length?'This ID has a name in the game data.':'The shape is a valid candidate without a match in the game data.';break}
 case 28:{
 state.left=i===2?prev.left||E:turn(prev.left||E,i?'XY':'XW');state.right=i===1?prev.right||E:turn(prev.right||E,i?'XY':'XW');
 a=panel(state.left,'Piece A');b=panel(state.right,'Piece B');
 feedback=(i?'Only '+(i===1?'A':'B')+' turned. ':'Both received the same XW turn. ')+(same(state.left,state.right)?'The poses match.':'The poses differ. A linked turn preserves that difference.');break}
 case 29:{
 state.block=i===3?(prev.block??2):i;let obstacle=[Y,Z,null][state.block],blocked=i===3&&state.block===0;
 let cells=up=>[O,up?Y:X,...obstacle?[obstacle]:[]],opt={bounds:[2,2,2,1],colors:[null,null,[251,91,105]]};
 a=panel(cells(false),'Before','Horizontal bar',opt);b=panel(cells(i===3&&!blocked),i===3?'After attempt':'Board',blocked?'Blocked at +Y':i===3?'Turn accepted':name,opt);
 feedback=i!==3?'Will the bar fit when it turns toward +Y?':blocked?'The red block occupies +Y. Move it to Z to clear the way.':'The destination was free. The bar can stand upright.';break}
 case 30:case 37:{
 let src=[O,X,Y,Z,W],op=[cycle,c=>turn(c,'XY'),c=>turn(c,'XY','XY'),c=>c][i];
 if(n===30){
 let result=(v,label)=>{let c=op(v);return panel(c,label,same(v,c)?'Same occupied sites':'Sites changed',marks(c))};
 a=result(A,'Cross');b=result(B,'Branch');feedback=i===3?'These are the initial sites. Pick a turn and compare the two sets.':(same(A,op(A))?'Only the cross keeps its sites.':'Both shapes change sites.')+' Numbers track cells but do not count as permanent marks.'
 }else{
 state.index=i?i===1?4:1:prev.index||1;state.c=i?src:cycle(prev.c||src);
 let show=(v,t)=>panel(v,t,'Mark at '+vector(v,state.index),{colors:v.map((_,j)=>j===state.index?orange:null)});
 a=show(src,'Before');b=show(state.c,'After');
 feedback=i?'Now cycle XYZ. Will the orange cell stay in its place?':vector(state.c,state.index)===vector(src,state.index)?'The marked site is preserved.':'The shape matches but its mark has moved.'}break}
 case 31:{
 let f=[...(prev.f||[1,2,3,4])];if(!i)[f[0],f[1]]=[f[1],f[0]];else f[i===1?3:0]*=-1;state.f=f;
 let det=determinant(f),show=(r,t)=>panel(normalize(transform(A,r)),t,frameName(r)+' · det '+determinant(r),{numbers:['H','W','Z','Y','X']},true);
 a=show([1,2,3,4],'Original');b=show(f,det===1?'Rotation':'Reversed frame');
 feedback=det===1?'The changes preserve handedness. This is one of 192 rotations.':'Handedness reversed. Flip one more sign to reach one of the 192 proper frames.';break}
 case 32:case 33:{
 let v=n===32?[A,B,C][i]:[A,E,G][i],m=proof(v),show=(c,t)=>panel(c,t,stats(c)+' · symmetries × poses',marks(c));
 a=show(n===32?A:B,n===32?'Reference cross':'5-cell branch');b=show(v,name);
 feedback='B has '+m.fixed+' symmetry'+(m.fixed===1?'':' operations')+' among 192 turns, leaving '+m.poses+' distinct poses. '+(n===33?'Compare the counts as you change size.':'More symmetries leave fewer distinct poses.');break}
 case 34:{
 let r=[[-1,2,3,4],[1,-2,3,4],[-1,-2,3,4]][i],v=normalize(transform(tip,r));a=marked(tip,'Original');b=marked(v,name);b.note='X at '+vector(v)+' · Y at '+vector(v,2);
 feedback=determinant(r)>0?'Two sign flips give a half-turn in XY.':'One sign flip reverses handedness. Compare with flipping both axes.';break}
 case 35:{
 if(i===3){
 state.c=routes[0];state.reflected=false;
 a=panel(reflect(A),'Mirror of cross','X reflected',marks(A));
 b=panel(turn(A,'XY'),'Rotated cross','XY +90° · same sites',marks(A));
 feedback='A quarter-turn reaches the mirror of the cross. Its arms can trade places, so it is achiral.';break
 }
 state.c=i===2?transform(routes[0],[1,2,4,3]):turn(prev.reflected?routes[0]:prev.c||routes[0],i?'XY':'ZW');state.reflected=i===2;
 let match=same(state.c,routes[1]);a=graph(routes[1],'Mirror target','Fixed path');b=graph(state.c,'Your path',match?'Matches target':'Different sites');
 feedback=i===2?'Swapping Z and W on the original without a sign flip is a reflection. It matches.':(prev.reflected?'Back on the original. ':'')+'This turn misses. Use the mirror proof to check all 192 rotations.';break}
 case 36:{
 let src=[A,B,C][i],m=proof(src),target=reflect(src),v=m.witness?m.witness.reduce((c,[p,d])=>rotate(c,p,d),src):src;
 a=panel(target,'Mirror target',name,marks(target));b=panel(v,m.witness?'Rotated original':'Original',m.witness?'Same sites':'No match in 192',marks(v));
 feedback=m.witness?'Match via '+m.witness.map(([p,d])=>p+(d>0?' +90°':' −90°')).join(' then ')+'. '+(m.fixed===1?'Only the identity preserves the original.':m.fixed+' rotations preserve the original.'):'The staircase is chiral. None of the 192 rotations matches its mirror.';break}
 case 38:{
 let src=scenario(38,0,true).c;state.c=turn(prev.c||src,['XY','YW-','XW'][i]);let match=same(state.c,D);
 a=graph(D,'Catalogue target',ids.D);b=graph(state.c,'STAIR4',match?'Aligned':'Different pose');
 feedback=match?'All sites line up. STAIR4 and SKEW4_B share this ID.':'Match occupied sites, ignoring cell numbers.';
 state.aligned=match;break}
 case 39:{
 state.sizes=[...(prev.sizes||[false,false,false])];state.sizes[i]=!state.sizes[i];
 const total=merge=>{let sum=0,lines=state.sizes.map((on,j)=>{let group=pieces.filter(p=>p.cells.length===j+5),k=on?new Set(group.map(p=>merge&&p.mirror<p.id?p.mirror:p.id)).size:0;sum+=k;return (j+5)+' cells · '+k});return rows(merge?'Merge mirrors':'Keep both hands',lines,'Total '+sum)};
 a=total(false);b=total(true);feedback='Toggle another size to change both totals. Only chiral pairs merge in B.';break}
 case 41:case 42:{
 let list=['5-0001','6-0001','7-0318'];
 if(n===41){let shown=list.filter((_,k)=>i===3||k===i);a=rows('Filtered list',shown,shown.length+' visible');b=rows('Practice bag',list,'3 saved');feedback=i===3?'All three members are visible again.':'The filter hides two rows in A. The bag still holds all three.'}
 else{state.bags=[0,1].map(k=>!!prev.bags?.[k] !== (i===k||i===2));let show=k=>rows('Bag '+(k?'B':'A'),[state.bags[k]?'7-0318':'Empty'],state.bags[k]?'1 member':'0 members');a=show(0);b=show(1);feedback='7-0318 belongs to '+state.bags.filter(Boolean).length+' practice bag'+(state.bags[0]!==state.bags[1]?'':'s')+'. Toggle again to reverse the change. No saved edits.'}break}
 case 43:{
 state.id=i===2?(prev.id===ids.A?ids.E:ids.A):prev.id||ids.E;let p=by.get(state.id);state.c=i===2?p.cells:turn(prev.c||p.cells,i?'XY':'XW');
 let out=bagExport({Practice:[p.id]}).pieces[0];a=panel(state.c,'Preview',p.id+' · '+counts(state.c));b=panel(out.cells,'Export record',out.id+' · '+counts(out.cells));
 feedback=i===2?'Changing membership changes the exported ID. Try turning the preview now.':'Only the preview turns. The practice export uses the original catalogue coordinates.';break}
 }
 // Suggestions carry their input, so an instruction cannot point at a missing control.
 let next=null;
 if(n===25&&!state.c.every((q,j)=>q.join()===tip[j].join()))next=[1,0,2][i];
 if(n===26){
  if(state.moves.length<2){feedback+=' Add a different second turn.';next=i===0?1:0}
  else {feedback=i<0?'A keeps the previous order. B uses '+state.moves.join(' → ')+'. '+(same(prev.c,state.c)?'The sites match.':'The sites differ.'):'Your sequence is '+state.moves.join(' → ')+'. Compare it with the reverse order.';next=-1}
 }
 if(n===29)next=i!==3?3:state.block===0?1:0;
 if(n===38&&!state.aligned){
  const one=['XY','YW-','XW'].findIndex(p=>same(turn(state.c,p),D));
  if(one!==-1)next=one;else next='align';
 }
 if(n===35&&i<2)next='explore';
 if(n===37&&i)next=0;
 if(n===41&&i!==3)next=3;
 if(n===43&&i===2)next=0;
 if(n===31&&determinant(state.f)<0)next=1;
 if(n===18&&!i)next=2;
 if(n===14&&!i)next=1;
 if(n===7&&i>=2)next=i===2?1:i===3?4:3;
 if(n===5&&i===1)next=0;
 if(n===4&&i===1)next=0;
 if(n===34&&i!==2)next=2;
 return {panels:[a,b],feedback,state,index:i,next};

}
function chooseExperiment(i){
 stopLesson();orbitOffset=[0,0];
 let next=experiment(lesson,i==='align'?0:i,i==='align'?{}:trial?.state||{});next.previous=trial;trial=next;
 renderPair();focusDemo();
}
function trialControls(){
 $('lessonTools').classList.toggle('testing',!!trial);
 const box=$('trialButtons'),[prompt,...choices]=controlsByLesson[lesson-1];
 $('experiment').hidden=!!custom;
 $('trialPrompt').textContent=prompt;
 if(box.dataset.lesson!==String(lesson)){
 box.dataset.lesson=lesson;box.replaceChildren();
 choices.forEach((value,i)=>box.append(button(value,()=>chooseExperiment(i))))
 }
 Array.from(box.children).forEach((el,i)=>{
 const active=trial&&(lesson===39?trial.state.sizes[i]:lesson===42?(i===2?trial.state.bags.every(Boolean):trial.state.bags[i]):lesson===29&&i!==3?trial.state.block===i:trial.index===i);
 el.classList.toggle('chosen',!!active);
 if([39,42].includes(lesson))el.setAttribute('aria-pressed',String(!!active));else el.removeAttribute('aria-pressed')
 });
 $('prevStage').textContent=trial?'Undo':'Back one step';
 $('step').setAttribute('title',trial?'Resume the guided example':'Guided example');
 if(trial){
 $('step').textContent='Back to example';$('prevStage').disabled=false;
 $('lead').textContent=trial.feedback;$('progress').textContent='Result';
 $('resultBar').hidden=true;$('replay').hidden=true;
 $('cameraBar').hidden=!!trial.panels[0].special;
 $('lessonTools').classList.remove('finished');
 if(lesson===19)$('explore').hidden=true;
 }
 const follow=$('follow'),action=trial?.next;
 follow.hidden=action==null;follow.onclick=null;
 if(action!=null){
  const target=action==='explore'?$('explore'):box.children[action];
  follow.textContent=action===-1?'Reverse order':action==='align'?'Restart with XY':target.textContent;
  follow.onclick=()=>target?target.click():chooseExperiment(action);
 }
 $('progress').textContent=trial?'Result':custom?'Your piece':tick===lastStage()?'Result':'Guided example';
 $('goOn').hidden=$('resultBar').hidden&&!(trial&&lesson===43);
 $('forwardLesson').hidden=!$('goOn').hidden;
 $('goOn').textContent=lesson===43?'Return to Lab':'Next lesson';
}
function trialChart(cv,s,right){
 let [g,w,h]=ctx2(cv),dy=Math.min(43,h/3.5);
 g.font='bold 15px monospace';
 s.lines.forEach((line,i)=>{
 const y=h/2+dy*(i-(s.lines.length-1)/2);
 g.fillStyle='#21384c';g.fillRect(w*.12,y-dy*.42,w*.76,dy*.84);
 g.fillStyle=right?'#ffbf90':'#83f5d6';g.fillText(line,w/2,y,w*.72)
 })
}
