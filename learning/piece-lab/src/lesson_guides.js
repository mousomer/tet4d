// Each row describes the visible action, the initial observation and the result.
// A second action is offered only for a distinct intermediate state.
const guides=[
['Add a cell in W1','Both pictures start with one cube. In B, add another cube at the same X, Y and Z but in the next layer.','B now has two cells. The last number in each address tells you which layer it occupies. W0 and W1 are separate places.'],
['Add 0001 in A and 0000 in B','A and B each have four cells. A will use a new address. B will try to place a fifth cell on top of the first.','A reaches five cells. B stays at four because a piece cannot occupy the same address twice.'],
['Move B to X1 Y1 W0','The yellow line joins neighbors, even across W layers. In B, put cell 2 back in W0, one step along X and one along Y from cell 1.','B loses its link. A face neighbor differs by exactly one step on one axis. A diagonal takes two steps.'],
['Add a third cell','A line connects each pair of cells that share a face. Add one cell to each shape and count the links.','Each shape now has two links. The fourth cell can close a square in A or extend the bar in B.','Add the fourth cell','A has four links and B has three. The new corner touches two neighbors, while the new end of the bar touches only one.'],
['Move B from W1 to W2','Every cell can reach the center along the yellow lines. Move the violet tip one W layer farther away in B.','An empty W1 separates the orange tip from the rest. B now has two disconnected groups. A remains in one piece.'],
['Draw the connections','Find the cell with the most neighbors in each piece. Reveal the links to check your guess.','Four lines meet at the hub in A. In B, each cell has at most two neighbors. The number of links at a cell is its degree.'],
['Reveal both loop counts','Both pieces have seven cells. Can you follow the links back to a starting cell without using a link twice?','Both loops in A pass through cell 1. Choose Trace 1 or Trace 2 to highlight the route. B is a tree, with only one simple path between any two cells.'],
['Add the last two cells','Both shapes start in a flat plane. A will grow in Z and W. B will grow in Z and add one more cell in the original plane.','Both have five cells. A uses four independent directions, B only three. Rank counts the independent directions a shape needs.'],
['Reveal the face links','Both shapes change along X, Y, Z and W. Does each one really need four independent directions?','A has four independent arms. B has no connecting edge. Its two points lie on one straight line, so its rank is only one.'],
['Add Z to both and W to A','Three cells give you a starting point and two directions. Add a Z arm to both and a W arm only to A.','Four cells give B at most three directions from the starting point. A needs its fifth cell to extend in the fourth direction.'],
['Fill the box in B','Both panels start with six cells. Fill every empty position between the smallest and largest coordinates in B.','The same bounds hold 24 positions, since 2 × 2 × 2 × 3 = 24. A occupies only a quarter of them.'],
['Hide W1 in B','A slice is one layer at a fixed W value. Double square has five cells in W0 and two in W1. Hide the second layer in B.','Only five cells remain visible in B. A still shows all seven. Hiding a layer in the viewer leaves the piece intact.'],
['Skip a layer in B','The two cells share X, Y and Z. Increase their separation from one W step to two.','A keeps its link. B would need an extra cell at W1 to bridge the gap.'],
['Overlay B','A and B both show three W layers. Combine the layers in B to see how the lab previews a whole shape.','B still has six cells. The diagonal offset separates the colors for viewing. Use A to check exact positions.'],
['Drop W in B','Two cells share X, Y and Z. Only their W values differ. Drop W and count the visible positions in B.','B shows one location because the two cells project to the same point. A keeps the two original addresses separate.'],
['Orbit A and turn B','Follow the orange X label from the hub H. The labels travel with the cells. The axis map shows world directions. Only A will move the camera. B will rotate the piece.','The axis map moved in A. In B it stayed fixed while the orange arm moved from +X to +Y.','Orbit A farther','Only the view in A changed again. The arm is still pointing along the same world direction.'],
['Look from the side','A looks straight down Z. B is slightly tilted. Switch both to the side and compare how many faces you see.','A looks exactly along X. Its X arrow points straight at you. In B you can still see the side faces.','Look from above','Now Y points straight at you in A. The dot shows an end-on axis. The other two arrows span the screen.'],
['Peek around the front cube','Both panels appear to show one cell. Turn the camera to see what is behind it.','A has a second cube. B has empty space behind the first. A hidden cube still counts as part of the shape.','Orbit farther','The separation is easier to see now. Changing your viewpoint never adds or removes cells.'],
['Build the second square','Both panels start with an XY square. A adds a square along Z and W. B adds one along X and Z.','A shares just one cell between squares. B shares an entire edge because both squares extend along X. Count seven cells in A and six in B.'],
['Shift all of A and one tip of B','In A, move every cell two places along X. In B, move only the W tip. Watch the floor grid and yellow links.','A moves together and keeps all four links. B loses its tip connection. Moving a whole piece by the same amount is a translation.'],
['Shift both and turn B in XY','Shift both pieces two steps right. Also turn B in the XY plane.','Both start at X = 2. Subtract the smallest coordinate on each axis to bring each piece back to the origin.','Normalize both pieces','A returns to its starting pose. B is still turned. Normalization removes a shift while preserving orientation.'],
['Turn XY and YX','Follow the orange X from hub H. A turns X toward Y. B turns Y toward X. Compare where X lands.','A points to +Y and B to −Y. Reversing the name reverses the turn in the same plane. Choose any of the six plane buttons. X pairs with Y, Z or W. The other pairs are YZ, YW and ZW.'],
['Turn A +90° and B −90°','Watch the orange tip pointing along +X. A turns by +90° in XY and B by −90°.','A points to +Y. B points to −Y. Read the orange X from hub H. The label follows the cell as it turns.'],
['Turn XW and XY','Both pieces have three W layers. The long arm ends in gold. Which turn will bring that arm into a single layer?','A now has two layers with 5 and 1 cells. Its long arm lies along X. B keeps its original 4, 1, 1 split because XY leaves W alone.'],
['Turn both +90°','The orange tips start at +X. Turn both into +Y.','Both tips point to +Y. A will reverse the turn. B will repeat it. Which one goes back to the start?','Reverse A and repeat B','A returns to +X. B points to −X after two quarter-turns. Four equal quarter-turns bring both pieces back.'],
['Start with XY vs YZ','Follow the orange +X tip. A turns in XY first. B starts with YZ, which leaves X alone.','A points along +Y. B still points along +X. Now apply the other turn in each panel.','Turn A in YZ and B in XY','A ends at +Z and B at +Y. The same two turns give different answers when you reverse their order.'],
['Rotate A and replace B','A will turn in place. B will switch to its mirror partner. Watch the two catalogue IDs.','A keeps 5-0002. Its orientation changed. B changes from 5-0003 to 5-0004 because no allowed turn connects these two staircases.'],
['Turn both in XW','A and B are linked. One XW command turns both.','The same arm moved in both panels. Now break the link and apply an XY turn to B alone.','Unlink and turn B in XY','Only B changed. Drag either picture to see how the camera still moves both views together.'],
['Try the upward turn','The two green cells form a bar. Both bars will try to stand upright. The red cell in B is already occupied.','A stands upright. B stays horizontal because the red cell blocks the turn. A legal rotation in empty space can fail on the board.'],
['Cycle X, Y and Z','Follow cell 5 as X turns to Y, Y to Z and Z to X. Do the occupied sites change if you ignore the numbers?','The arms of A trade places and fill exactly the same sites. B’s extra endpoint moves to a different site. Only A has this symmetry.'],
['Place Y and Z','X can point along any of four axes in either direction. That gives eight choices. Each new arrow must use a different axis.','Y has six choices left and Z has four. That gives 8 × 6 × 4 = 192 ways to place the first three arrows. W has two possible signs.','Compare the two W signs','Only one sign keeps the original handedness. The other makes a mirror. We therefore have 192 rotations and 192 reversed frames.'],
['Cycle X to Y to Z','Cycle X to Y, Y to Z and Z to X. Use the numbers to track moving cells, then ignore them to compare the shapes.','The cross looks unchanged. Twelve rotations preserve it, so 192 rotations give 16 poses. Only one preserves the branch, which has all 192 poses.'],
['Turn both pieces','Predict which piece has more ways to face. Try the same rotation on the seven-cell cross and the five-cell branch.','The larger cross has only 24 poses. The smaller branch has 192. Counting cells alone cannot tell you how many poses are possible.'],
['Flip X vs flip X and Y','In A reverse X only. In B reverse both X and Y. Look at the arm along Y to tell the two results apart.','Both orange tips reverse X. Only B also reverses Y. B is an ordinary half-turn. A changes handedness like a mirror.'],
['Try a ZW turn','Can A match B using only turns? Follow the numbered cells from 1 to 5. B stays fixed while A turns.','Look at cells 3 and 4. A quarter-turn swaps axes and reverses one direction. The numbered cells still disagree. Now exchange Z and W without changing a sign.','Swap Z and W by reflection','The paths match after reflection. All 192 rotations fail to match them. A shape with this property is chiral, like a left hand compared with a right hand.'],
['Mirror both pieces','Reflect each piece across X. Remember the occupied sites in each mirror image. The numbers only help you track individual cells.','These are the mirror targets. Now start from the originals and reach these same sites using rotations alone. Watch the numbers trade places.','Match mirrors with turns','Both pieces reach their mirrors, so both are achiral. Of 192 rotations, 12 preserve the original cross, but only the identity preserves the branch.'],
['Turn the X tip onto Y','Both crosses have the same shape. Only B has a permanent orange tip. Turn the X arm onto Y.','Every occupied location stays filled. The orange tip in B moved. A player matching colors would notice a difference that a shape-only check misses.'],
['Start aligning the pieces','Two names appear in the original game data. Rotate each piece toward its standard catalogue pose to check if they differ.','The pieces already line up. Now turn both in YW to reach the catalogue pose. Compare the cells in each layer.','Turn both in YW −90°','The shapes coincide. Both names map to the same candidate, 5-0004. A catalogue ID identifies a whole family of rotated poses.'],
['Add six-cell shapes','Start with the four five-cell shapes. A counts both handed versions separately. B combines mirror partners.','Adding six-cell shapes gives 56 classes in A and 38 in B. Seven-cell shapes contribute the largest group.','Add seven-cell shapes','A contains 4 + 52 + 709 = 765 candidates. B contains 3 + 35 + 412 = 450. The lab uses A so that you can select either handed version.'],
['Check the game catalogue','Both pieces are valid 4D candidates. Check which geometry appears in the original Tet4D catalogue.','A matches CROSS4. B has no match in the audited game data. B is available in the Lab as 7-0318.'],
['Filter to six-cell pieces','Both lists contain the same three sample IDs. Apply a six-cell filter to the visible list in A.','A shows one result. B still holds all three saved IDs. Filters change what you see.','Clear the filter','All three results return. Filtering did not change the bag.'],
['Add to both bags','These are practice bags. Add Double square to both and watch the check marks. Your saved bags stay untouched.','Both bags refer to the same piece. Remove the entry from A only.','Remove from bag A','B keeps its selection. A membership belongs to one bag, and the original piece stays in the catalogue.'],
['Rotate the preview','A shows your working view. B shows the piece saved by Export bags. Turn A and compare their IDs.','A changed orientation. B still shows the original coordinates and the ID stayed the same.','Rotate the preview again','The file keeps the selected piece and bag membership. It does not store your temporary viewing angle or rotation.']
];
function lastStage(){return guides[lesson-1].length===5?2:1}
function jump(step){stopLesson();tick=step;orbitOffset=[0,0];renderPair()}
function instruction(){
 const n=lesson,g=guides[n-1],done=tick===lastStage();
 $('step').textContent=custom?'Return to example':done?'Try again':g[tick?3:0];
 $('prevStage').disabled=custom||!tick;
 $('progress').textContent=custom?'Your piece':done?'Result':tick?'Next action':'Try it';
 $('lead').textContent=custom?'You are using a copy of '+custom.id+'. Drag either model to look around. Return to the example to continue the lesson.':g[[1,2,4][tick]];
 $('lessonTools').classList.toggle('finished',done&&!custom);
 $('replay').hidden=!!custom;
 $('cameraBar').hidden=[31,39,41,42].includes(n);
 $('explore').hidden=![19,22,23,24,26,30,31,32,33,35,36].includes(n);
 $('explore').textContent=n===31?'Explore 384 frames':n===35?'Test the mirror proof':n===19?'Highlight shared cells':n<30?'Try all six planes':'Test 192 rotations';
 $('resultBar').hidden=!done||!!custom;
 $('goOn').textContent=n===43?'Return to Lab':'Next · '+topics[n][0]+' →';
 $('caption').textContent=done?'What to remember':'What to watch';
 $('takeaway').textContent=custom?'Your saved pose and bags are unchanged.':done?topics[n-1][5]:topics[n-1][2];
}
function plainEvidence(s,n,r){
 let v=s.c,m=metrics(v),count=v.length;
 if(custom)return s.note;
 if(n===22)return !tick?'Orange X at +X':r?'YX +90° · X now at −Y':'XY +90° · X now at +Y';
 if(n===15&&tick&&r)return 'W0 and W1 land on the same spot';
 if(n===20)return 'W tip at X = '+v[4][0]+' · '+m.edges.length+' links';
 if(n===36&&tick)return tick===1?'Mirror target · X reversed':(r?'XY twice, then YZ −90°':'XY +90°')+' · mirror matched';
 if(n===29)return r?(tick?'Turn rejected · red cell occupied':'Red cell blocks the way'):(tick?'Turn accepted':'Space above is clear');
 if(n===6)return tick?'Most links at one cell · '+Math.max(...m.degree):count+' cells';
 if(n===7)return tick?(r?'0 loops · all arms end':'2 loops · 1–2–4–3–1 and 1–5–7–6–1'):count+' cells';
 if([8,9,10,19].includes(n))return count+' cells · '+m.rank+' independent directions';
 if([3,4,5,13].includes(n))return count+' cells · '+m.edges.length+' links · '+m.components+(m.components===1?' group':' groups');
 if(n<=2)return count+(count===1?' cell':' cells')+' · '+s.note.split(' · ')[0];
 if(n===31)return '';
 if(n===40&&!tick)return 'Ready to check';
 if([32,33,36].includes(n)&&!tick)return count+' cells';
 if(n===35&&tick)return r?'Fixed target':tick===1?'Rotation · look at cells 3 and 4':'Reflection · all five cells match';
 if(n===35&&!tick)return 'Trace cells 1 → 5   '+s.note.split(' · ')[0];
 if(n===34)return !tick?'Orange X at +X · Y at +Y':r?'X at −X · Y at −Y':'X at −X · Y at +Y';
 if(n===38&&tick)return tick===2?'YW −90° · matched 5-0004':r?'XY +90° · aligned':'XY +180° · aligned';
 if(n===38&&!tick)return 'Original game coordinates';
 return s.note.replace('1 symmetries','1 symmetry').replace(/W counts \[([^\]]+)\]/,(_,counts)=>'Cells per layer · '+counts).replace(/^ · /,'')
}
