const axes='XYZW',unit4=i=>[0,1,2,3].map(j=>+(j===i)),zero=[0,0,0,0];
const normalize=c=>{let m=zero.map((_,i)=>Math.min(...c.map(v=>v[i])));return c.map(v=>v.map((x,i)=>x-m[i]))};
const signature=c=>normalize(c).map(p=>p.join(',')).sort().join(';');
const transform=(c,r)=>c.map(v=>r.map(j=>Math.sign(j)*v[Math.abs(j)-1]));
function quarter(v,plane,d=1){let [a,b]=[...plane].map(x=>axes.indexOf(x)),u=v.slice();u[a]=-d*v[b];u[b]=d*v[a];return u}
function rotate(c,p,d=1){return normalize(c.map(v=>quarter(v,p,d)))}
function permutations(a){return a.length?a.flatMap(x=>permutations(a.filter(y=>x!==y)).map(r=>[x,...r])):[[]]}
const perm=permutations([1,2,3,4]);
function determinant(r){return r.reduce((s,x,i)=>s*Math.sign(x)*(-1)**r.slice(i+1).filter(y=>Math.abs(y)<Math.abs(x)).length,1)}
const signedFrames=perm.flatMap(row=>Array.from({length:16},(_,i)=>row.map((v,k)=>i>>k&1?-v:v)));
const paths=new Map([['1,2,3,4',[]]]);
for(let [s,path] of paths)for(let p of ['XY','XZ','YZ','XW','YW','ZW'])for(let d of [1,-1]){
 let k=quarter(s.split(',').map(Number),p,d).join(',');if(!paths.has(k))paths.set(k,[...path,[p,d]])
}
const rotations=Array.from(paths.keys(),s=>s.split(',').map(Number));
const reflect=c=>normalize(transform(c,[-1,2,3,4]));
function proof(c){
 let orig=signature(c),ref=signature(reflect(c)),seen=new Set(),fixed=0,witness=null;
 for(let r of rotations){let k=signature(transform(c,r));seen.add(k);if(k===orig)fixed++;if(k===ref&&!witness)witness=paths.get(r.join(','))}
 return {poses:seen.size,fixed,witness}
}
function metrics(c){
 let v=Array.from(new Map(c.map(x=>[x.join(),x])).values()),edges=[];
 v.forEach((p,i)=>v.slice(0,i).forEach((q,j)=>{if(q.reduce((s,x,k)=>s+Math.abs(x-p[k]),0)===1)edges.push([j,i])}));
 let components=0,visited=new Set();
 function visit(i){if(visited.has(i))return;visited.add(i);for(let [a,b] of edges){if(i===a)visit(b);if(i===b)visit(a)}}
 v.forEach((_,i)=>{if(!visited.has(i)){components++;visit(i)}});
 let rows=v.slice(1).map(p=>p.map((x,i)=>x-v[0][i])),rank=0;
 for(let j=0;j<4;j++){let i=rows.findIndex(r=>r[j]);if(i<0)continue;let [q]=rows.splice(i,1);rows=rows.map(r=>r.map((x,k)=>x*q[j]-q[k]*r[j]));rank++}
 return {rank,edges,components,cycles:edges.length-v.length+components,degree:v.map((_,i)=>edges.filter(e=>e.includes(i)).length)}
}
function project(a,b){let C=Math.cos(a),S=Math.sin(a),U=Math.cos(b),V=Math.sin(b);
return ([x,y,z])=>[x*C-z*S,(x*S+z*C)*V-y*U,(x*S+z*C)*U+y*V]}
// The Lab and Sets tabs show pieces as the game does: +Y is down, and +90° in
// plane AB maps (a,b) to (b,−a). The lessons keep the textbook frame above.
function projectGame(a,b){const flat=project(a,b);return ([x,y,z])=>flat([x,-y,z])}
function gameTurn(c,plane,d=1){return rotate(c,plane,-d)}
