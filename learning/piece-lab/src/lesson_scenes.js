// Each pair uses a shared start, a controlled change and a measured result.
const topics=[
['Cells','What does one cell represent?','Look at a single occupied position, then give a second cell the same XYZ coordinates.','One location','Same XYZ, different W','A cell is identified by its complete XYZW address. The cube is how we draw its location inside a slice.','Four integer coordinates identify a lattice site. Projecting onto XYZ forgets W, so two distinct sites can have the same XYZ image.'],
['Size','Does adding a coordinate always increase size?','Begin with four cells. Try a new address and a repeated address.','Add the W tip','Repeat the origin','Five entries can describe only four different cells. A duplicate is invalid in a piece definition.','Size is the cardinality of the set of occupied addresses. Deduplicate before counting or checking contacts.'],
['Face adjacency','Which cells touch through a face?','Follow the link between the two centers. Try a diagonal step.','One unit along W','One X and one Y','One coordinate changes by one. A diagonal contact has no face link.','Add the absolute differences in X, Y, Z and W. Face neighbors have Manhattan distance 1. In four dimensions their shared facet is three-dimensional.'],
['Edges','How many contacts do four cells make?','Count links between cells, ignoring the outlines of the cubes.','Close a square','Extend a bar','Both shapes have four cells. Closing the square adds an extra contact.','Each unordered pair at Manhattan distance one contributes one edge. The sum of the vertex degrees equals twice the edge count.'],
['Connectivity','Can you reach every cell by face steps?','Watch what happens when the W tip moves one slice farther away.','Connected cross','Missing middle cell','The gap isolates one cell. A piece can look close together while containing two components.','Flood-fill from one cell along face links. A connected piece has exactly one component.'],
['Degree and branches','Where does a path branch?','Inspect each numbered cell and count its incident links.','Four-way hub','Unbranched path','An endpoint has degree one. A branch has at least three neighbors.','Degree counts face neighbors. Maximum degree is eight on the 4D grid. A connected nontrivial path has two endpoints and all other degrees equal two.'],
['Cycles and trees','Can a route return without retracing an edge?','Trace the loops in Double square and compare them with Cross 7.','Two squares','One tree','Two independent cycles share one cell in the first piece. A tree has a unique simple path between any two cells.','Independent cycles = edges − cells + components. For these pieces that gives 8 − 7 + 1 = 2 and 6 − 7 + 1 = 0.'],
['Affine rank','What makes a piece genuinely 4D?','Add the last arm. Does it leave the space spanned by the first three?','Add a W direction','Stay in W0','Both have five cells. Only the first needs four independent directions.','Subtract one reference cell from every cell and take the rank of the resulting vectors. Translation does not affect that rank.'],
['Axis variation','Does using all four coordinates prove rank four?','Compare four independent arms with a single diagonal segment.','Independent directions','One diagonal','All four coordinates vary in both cases. The disconnected diagonal spans just one direction.','For a face-connected set, variation in a coordinate implies a unit edge along that axis. Without connectivity the shortcut fails.'],
['Minimum size','Why do four dimensions need five cells?','Count independent vectors from a shared origin.','Four differences','Three differences','The reference cell consumes one address. Four more are needed for four independent vectors.','The affine rank of n points is at most n − 1. Five cells are necessary for rank four, but a five-cell straight line still has rank one.'],
['Bounding box','Is the whole bounding box occupied?','Compare the extended cross with every possible position inside its bounds.','Six occupied sites','Twenty-four possible sites','The extent counts lattice positions, including empty ones between the extremes.','For each axis take maximum − minimum + 1. Multiply the four extents for capacity. The extended cross fills 6/24 of its box.'],
['W slices','What is missing from one slice?','Isolate W0 of Double square, then restore its neighbor.','All layers','Only W0','The two violet cells belong to the same piece as the five green cells.','A slice fixes W and preserves XYZ. Distinct slices partition a piece. Their populations sum to the piece size.'],
['Across W','When are cells in different slices adjacent?','Keep XYZ identical and change only the gap in W.','W0 to W1','W0 to W2','One step links the first pair. The second requires an intermediate cell.','An edge crossing W requires equal X, Y and Z and an absolute W difference of one.'],
['Overlay','Does apparent contact prove adjacency?','Render the same piece twice with two display modes.','Separated slices','Offset overlay','The offset helps you see several layers. Screen-space distance cannot establish face adjacency.','The overlay adds an illustrative diagonal offset proportional to W. Use the original four coordinates for all geometric tests.'],
['Projection','Can two cells become one image?','Drop the W component of two addresses that differ only along W.','Preserve both slices','Project to XYZ','Two contributors occupy one projected location. The projection loses their separation.','The map (x,y,z,w) → (x,y,z) has a kernel along W. A slice selects cells while a projection can merge them.'],
['Axis map','Did the camera move or did the piece turn?','Watch the little axes and the marked endpoint as you step.','Orbit the camera','Turn the piece in XY','Only the camera moves the screen directions of the world axes. A piece turn changes its coordinates.','The arrow for direction e is drawn along P(e) − P(0) for the camera projection P. Each object turn keeps P fixed.'],
['View snaps','What makes a view exactly axial?','Look straight down an axis and compare with a slight tilt.','Front, side, top','Nearly aligned','An end-on axis has zero screen length. A dot points toward you and a cross points away.','The exact view projects the viewing direction to zero. A small angle leaves a nonzero component and can expose a sliver of another face.'],
['Occlusion','Does a hidden cell still exist?','Look along Z at a pair of aligned cubes. Then turn the camera.','Hidden behind','Actually removed','Orbiting exposes the hidden cube. It cannot bring back a removed cube.','Occlusion depends on depth along a line of sight. The number of occupied coordinates is independent of the camera.'],
['Orthogonal planes','Can two squares share just one cell?','Follow the two arms of each square from the shared origin.','XY and ZW','XY and XZ','The first pair has no shared direction. The second shares X and occupies only three dimensions.','The first pair of direction spaces is mutually orthogonal and their direct sum spans four dimensions. In 3D two 2D subspaces share at least a line.'],
['Translation','Did the entire shape move together?','Shift every address by two along X or move just one arm.','Global shift','Move one tip','All pairwise differences survive a translation. Moving a single endpoint can break connectivity.','A translation sends every p to p + t with the same vector t. The diagrams preserve the original coordinate frame.'],
['Normalization','Does moving to the origin undo a turn?','Compare a shifted cross and a rotated cross before and after normalization.','Shift only','Turn and shift','The original shape is recovered from a translation. A turn may still leave a different pose.','Subtract each coordinate minimum independently. The resulting zero corner need not itself be occupied.'],
['Six planes','Why are there six rotation planes?','Select two axes. Watch what changes when their order is reversed.','Positive XY','Positive YX','Both use the same plane. Reversing the ordered pair reverses the turn.','Choose two axes from four. The six unordered pairs are XY, XZ, YZ, XW, YW and ZW. There are two quarter-turn directions per plane.'],
['Signed turns','Which way does the marked arm go?','Follow the orange +X tip through both quarter-turn directions.','Positive XY','Negative XY','The marked displacement goes to +Y or −Y relative to its hub.','Before translation normalization, a positive AB turn maps (a,b) to (−b,a). Its inverse maps (a,b) to (b,−a).'],
['Turning through W','Which turn changes the W slices?','Start with the three slices of Extended cross. Predict how many remain after one turn.','XW quarter-turn','XY quarter-turn','XW sends the long arm along negative X. XY preserves every W coordinate.','After XW, new W equals old X. Five cells have X = 0 and one has X = 1. The populations change from 4, 1, 1 to 5, 1.'],
['Inverse turns','How do you undo a quarter-turn?','Move the marked tip twice. Compare opposite turns and repeated turns.','Turn and reverse','Two positive turns','An inverse returns the arm immediately. Two equal quarter-turns produce a half-turn.','R⁻¹R = I and R⁴ = I. Some symmetric pieces return sooner when the cells have no labels.'],
['Order of turns','Does the order of two turns matter?','Start with the marked +X direction. Follow it through both operations.','XY then YZ','YZ then XY','The first path ends at +Z. The second ends at +Y.','The two rotations share the Y direction and do not commute. Rotations acting on disjoint XY and ZW coordinates commute.'],
['Pose and shape','Can two poses belong to one candidate?','Compare a free rotation with a change of handedness.','Turn Branch 5','Switch staircases','One ID contains all rotated poses. Equal cell and pose counts cannot establish equivalence.','Two shapes are equivalent here when a proper signed permutation followed by a translation matches their complete sets.'],
['Linked turns','What does linking comparisons do?','Treat these panels as A and B. Turn both, then turn only B.','Panel A','Panel B','Link controls object turns. Camera motion stays shared even after unlinking.','Each panel stores its own cell array. Linking broadcasts one object command to both arrays. The shared camera is separate state.'],
['Board legality','Is every free turn legal in a game?','Rotate an arm in open space and beside a fixed obstacle.','Free target','Blocked target','A geometric pose can be valid in isolation yet overlap a frozen board cell.','This teaching board checks intersection with one occupied address. Gameplay also depends on the native pivot, walls and move rules.'],
['Symmetry','When can a turn leave a piece unchanged?','Cycle X → Y → Z → X and compare occupied locations.','Cross 4','Branch 5','The arms of the cross exchange places. The extra endpoint of the branch moves to an empty site.','A proper symmetry preserves the complete set up to translation. The three-axis cycle is an even permutation.'],
['192 rotations','Why exactly 192 grid rotations?','Build an oriented frame one arrow at a time. Then inspect all 384 signed permutations below.','Keep handedness','Reverse handedness','The last axis has only one allowed sign for a proper rotation. Continuous rotations are infinite. Here the grid must map onto itself.','A unit lattice vector can only map to a signed axis. There are 4! axis orders and 16 patterns of signs. Exactly eight patterns per order have determinant +1. That gives 24 × 8 = 192, including identity.'],
['Orbit and stabilizer','Why does the cross have only 16 poses?','Compare the same 192 operations applied to two five-cell pieces.','Cross 4','Branch 5','Twelve rotations preserve the cross. Only the identity preserves Branch 5.','The orbit is the set of distinct poses. The stabilizer is the set of rotations preserving the original occupancy. Each pose has as many witnesses as the original. Poses = 192 ÷ stabilizer size.'],
['Size versus poses','Does a bigger piece have more orientations?','Compare a seven-cell cross and a five-cell branch.','Seven cells','Five cells','The larger cross has only 24 poses. Branch 5 has 192. Size alone cannot predict difficulty.','Eight proper rotations preserve Cross 7, so 192 ÷ 8 = 24. A pose count does not measure recognition or available space on a board.'],
['Reflection','Is flipping a sign a rotation?','Track the X and Y tips in two transformations.','Reverse X only','Reverse X and Y','One sign flip reverses handedness. Two sign flips give a half-turn in the XY plane.','The determinant of a diagonal sign matrix is the product of its signs. A proper rotation has determinant +1.'],
['Chirality','Can you turn a piece into its mirror?','Trace the two staircases. Swap Z and W to reflect the first. Try the same exchange using a legal quarter-turn.','5-0003 · Path A','5-0004 · Path B','A chiral piece cannot reach its mirror by rotations and translations. These paths have opposite handedness. Choose Try cross to test an achiral piece.','The four ordered steps form a basis. Exchanging Z and W reverses its determinant. Starting at the opposite end reverses the order by six swaps and negates four vectors. Both changes keep the sign. Neither traversal can match the opposite path by rotation.'],
['Achiral asymmetry','Must an achiral piece have a rotational symmetry?','Reflect each piece in X, then recover the reflected set using only legal turns.','Cross 4','Branch 5','Both are achiral. Branch 5 has no nonidentity proper symmetry, despite matching its mirror.','Exchanging Y and Z preserves Branch 5 and reverses handedness. Composing that exchange with the X reflection gives a proper rotation to the mirror.'],
['Marked cells','Do permanent marks change symmetry?','Cycle three arms of the same cross. Watch the orange tip.','Interchangeable tips','Marked X tip','The same locations stay occupied but the permanent mark changes location. Slice colors follow W and do not identify cells.','A labeled symmetry preserves both the position set and the label at each occupied site. Its group is a subgroup of the unlabeled stabilizer.'],
['Catalogue identity','Can two names refer to the same shape?','Compare SKEW4_B and STAIR4, then align their occupied cells.','SKEW4_B','STAIR4','Both names refer to candidate 5-0004. A name alone cannot identify a rotation class.','For every proper rotation, normalize and sort the cells. Choose the lexicographically least list. The catalogue numbers these representatives within each size.'],
['Counting the catalogue','Why are there 765 candidates?','Build the count by size. Watch how the result changes when mirror partners merge.','Keep mirror partners','Merge reflections','The lab keeps distinct handed pieces separate. Counting them together produces 450 classes.','For each size the merged count is (proper classes + self-mirror classes) ÷ 2. A self-mirror class remains a singleton.'],
['Existing pieces','Is every candidate already in Tet4D?','Compare a legacy catalogue match with a new geometry.','Existing cross','Double square','A candidate passes the geometric rules. Presence in the audited game data requires a separate match.','The lookup compares normalized rotation classes against the catalogue snapshot. An empty legacy name list makes no claim about newer releases.'],
['Filters','Does filtering remove a bag member?','Use a sample bag with three sizes. Show six-cell shapes only.','Visible results','Saved membership','Only the visible list shrinks. Clearing the filter restores the other entries.','The visible set is the intersection of several predicates. The stored set stays unchanged.'],
['Bags','Can a piece belong to two bags?','Add Double square to two example bags. Then remove it from only the first.','Example bag A','Example bag B','Each bag owns a set of IDs. Removing one membership does not delete a piece.','The same catalogue key can occur once per bag. These examples use temporary sets and leave your selections untouched.'],
['Export','What survives a bag export?','Rotate an extended cross and compare its inspection pose with its stored representation.','Inspection pose','Exported geometry','The ID and original geometry travel with the selection. Viewing angles and temporary rotations stay in the lab.','Export saves the assigned IDs and their canonical catalogue records once each. Import validates IDs and restores memberships in this browser.']
];
const lessonsByGroup=['Cells & dimension','Looking at 4D','Turns & poses','Symmetry & counting','Bags & selection'];
function category(n){return n<=11?0:n<=19?1:n<=29?2:n<=39?3:4}
const ids={A:'5-0001',B:'5-0002',C:'5-0003',D:'5-0004',E:'6-0001',F:'7-0318',G:'7-0688'};
const shapes=Object.fromEntries(Object.entries(ids).map(([k,id])=>[k,by.get(id).cells]));
const [X,Y,Z,W]=[0,1,2,3].map(unit4),O=zero,add=(a,b)=>a.map((x,i)=>x+b[i]),shift=(c,t)=>c.map(v=>add(v,t)),turn=(c,...ps)=>ps.reduce((a,p)=>rotate(a,p.slice(0,2),p.endsWith('-')?-1:1),c),cycle=c=>transform(c,[3,1,2,4]),orange=[255,164,54];
const square=[O,X,Y,add(X,Y)],bar=[O,X,add(X,X),[3,0,0,0]],tip=[O,X,Y,Z],markTip=c=>c.map((_,i)=>i===1?orange:null);
const routes=[[[1,0,1,0],Z,O,W,[0,1,0,1]],[[1,0,0,1],W,O,Z,[0,1,1,0]]];
function scenario(n,t,right,custom){
 const {A,B,C,D,E,F,G}=shapes,R=right,k=t>0,end=t===2;
 let c=A,opt={a:.65,b:.47,overlay:false,zoom:1},note='',special='',id,cam=false;
 switch(n){
 case 1:c=R&&k?[O,W]:[O];note=R&&k?'0000 and 0001':'0000';break;
 case 2:c=k?(R?tip:[...tip,W]):tip;note=k?(R?'Duplicate 0000 rejected':'0001 accepted'):'4 unique addresses';break;
 case 3:case 13:c=[O,k&&R?(n===3?add(X,Y):add(W,W)):W];opt.graph=true;break;
 case 4:c=(R?bar:square).slice(0,2+t);opt.graph=true;break;
 case 5:c=k&&R?[...tip,add(W,W)]:[...tip,W];opt.graph=true;break;
 case 6:case 7:c=n===6?(R?C:A):(R?G:F);opt.graph=k;break;
 case 8:case 10:c=k?(R?(n===8?[...tip,add(X,Y)]:tip):[...tip,W]):tip.slice(0,3+t);opt.graph=true;break;
 case 9:c=R?[O,[1,1,1,1]]:A;opt.graph=k;break;
 case 11:c=R&&k?Array.from({length:24},(_,j)=>[j%2,j>>1&1,j>>2&1,j>>3]):E;note=c.length+' / 24 sites';break;
 case 12:c=R&&k?F.filter(v=>!v[3]):F;break;
 case 14:c=E;opt.overlay=R&&k;break;
 case 15:c=R&&k?[O]:[O,W];note=R&&k?'2 cells → 1 XYZ address':'2 distinct addresses';break;
 case 16:c=R&&k?turn(tip,'XY'):tip;opt.colors=markTip(c);cam=true;if(!R)opt.a+=t*.65;note=R?'Camera fixed':'Pose fixed';break;
 case 17:c=tip;cam=true;[opt.a,opt.b]=snaps[[2,0,1][t]].map(v=>v+(R?.18:0));note=viewNames[[2,0,1][t]]+(R?' + tilt':'');break;
 case 18:c=R?[Z]:[O,Z];opt.a=t*.58;opt.b=t*.2;cam=true;break;
 case 19:c=k?[...square,...(R?[Z,add(X,Z)]:[Z,W,add(Z,W)])]:square;opt.graph=true;break;
 case 20:case 21:{let src=R&&n===21?turn(A,'XY'):A;c=!k?A:n===20&&R?[...tip,[2,0,0,1]]:shift(src,[2,0,0,0]);if(n===21&&end)c=normalize(c);note='Minimum X = '+Math.min(...c.map(v=>v[0]));opt.graph=true;break}
 case 22:case 23:case 25:case 26:case 34:{
 let seq=n===26?(R?['YZ','XY']:['XY','YZ']):n===25?['XY',R?'XY':'XY-']:[R?'XY-':'XY'];
 c=n===34?(k?(R?turn(tip,'XY','XY'):reflect(tip)):tip):turn(tip,...seq.slice(0,t));opt.colors=markTip(c);cam=true;
 let d=c[1].map((x,i)=>x-c[0][i]);note=(n===34?(R?'Two flips':'One flip'):seq.slice(0,t).join(' → '))+' · tip '+(d.includes(-1)?'−':'+')+axes[d.findIndex(Boolean)];break}
 case 24:c=k?turn(E,R?'XY':'XW'):E;cam=true;opt.colors=c.map((_,i)=>i===2?[255,206,95]:null);break;
 case 27:c=R?(k?D:C):(k?turn(B,'XW'):B);note=R?(k?'5-0004':'5-0003'):'5-0002';break;
 case 28:c=turn(E,...['XW','XY'].slice(0,R?t:Math.min(t,1)));note=['Shared start','Linked XW','Only B turns XY'][t];break;
 case 29:c=k?[O,Y]:[O,X];if(R){c=[O,X,Y];opt.colors=[null,k?[255,185,69]:null,[251,91,105]]}note=R?(k?'Overlap at +Y · rejected':'Red cell occupied'):(k?'Clear · accepted':'Free turn');break;
 case 30:case 37:c=n===37?[O,X,Y,Z,W]:R?B:A;if(k)c=cycle(c);if(n===37&&R)opt.colors=markTip(c);note=n===37?(R?(k?'Tip now +Y':'Tip at +X'):'Same occupied set'):(k&&R?'Different set':'Original set');break;
 case 31:special='frame';break;
 case 32:case 33:case 36:{let src=R?B:n===33?G:A;c=k?(n===36?reflect(src):cycle(src)):src;let m=proof(src);note=m.fixed+' symmetries · '+m.poses+' poses';break}
 case 35:c=routes[+R];if(k&&!R)c=end?transform(c,[1,2,4,3]):turn(c,'ZW');opt.graph=true;note=!k?(R?'−X  −W  +Z  +Y':'−X  −Z  +W  +Y'):R?'Target B':end?'Reflect Z ↔ W · match':'ZW turn · mismatch';break;
 case 38:{
 let source=normalize(R?[O,Y,[1,1,0,0],[1,1,1,0],[1,1,1,1]]:[O,X,[1,-1,0,0],[1,-1,1,0],[1,-1,1,1]]);
 let route=rotations.find(r=>signature(transform(source,r))===signature(D)),seq=paths.get(route.join(','));
 c=seq.slice(0,Math.ceil(seq.length*t/2)).reduce((cells,[p,d])=>rotate(cells,p,d),source);
 note='5-0004 · '+seq.map(([p,d])=>p+(d>0?'+':'−')).join(' ');opt.graph=true;break}
 case 39:case 41:case 42:special='chart';break;
 case 40:c=R?F:A;note=!k?'Ready to check':R?'7-0318 · no legacy name':'5-0001 · CROSS4';break;
 case 43:c=R?E:turn(E,...['XW','YZ'].slice(0,t));note='6-0001';break;
 }
 if(custom){let src=custom.cells;c=src;opt.colors=null;opt.graph=false;note=custom.id;special='';
 if([3,4,5,6,7,8,13].includes(n)){opt.graph=R;note=R?'Face graph':'Selected piece'}else if(R){if([14,12].includes(n)){if(n===14)opt.overlay=true;else c=c.filter(v=>v[3]===0)}
 else if([34,35,36].includes(n))c=reflect(c);
 else if([30,32,33,37].includes(n))c=cycle(c);
 else c=turn(c,...['XW','XY'].slice(0,t))}
 if(n===37)opt.colors=markTip(c);
 if([32,33,35,36].includes(n)){let m=proof(src);note=m.poses+' poses · '+m.fixed+' symmetries · '+(m.witness?'achiral':'chiral')}
 }
 if(!custom&&n===40&&k)opt.graph=true;
 if(!custom){
 if(n===4||n===3&&k&&R){opt.a=.22;opt.b=.18}
 if(n===20||n===21)opt.bounds=[4,2,2,2];
 if(n===15&&R&&k){opt.projection=true;opt.numbers=['2']}
 if([16,22,23,25,26,34].includes(n))opt.numbers=['H','X','Y','Z'];
 if([30,32,33,36].includes(n))opt.numbers=c.map((_,i)=>i+1);
 if(n===36&&end){let src=R?B:A;c=proof(src).witness.reduce((v,[p,d])=>rotate(v,p,d),src)}
 if([7,19,40].includes(n)){opt.a=.78;opt.b=.62;opt.splitLinks=!R||n===40}
 if(n===29)opt.bounds=[2,2,1,1];
}
 if(!special){let stats=metrics(c),slices=Array.from({length:dims(c)[3]},(_,i)=>c.filter(v=>v[3]===i).length);
 let detail=n===6?'Degrees '+stats.degree.join(' '):n===7?stats.cycles+' cycles':n<=10||n===19?stats.edges.length+' edges · '+stats.components+' components · rank '+stats.rank:'W counts ['+slices.join(', ')+']';
 note=[note,detail].filter(Boolean).join(' · ');
 id=catalogue.find(p=>p.cells===c)?.id;
 if(!k&&[6,7,9].includes(n))opt.numbers=null;
 }
 return {c,opt,note,special,id,cam}
}
