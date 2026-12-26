// Checks the parts of the lab that need no page: geometry, set facts and the bot.
import {execFileSync} from 'node:child_process';
const read = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8');
const page = read('index.html');
const data = page.split('<script>')[1].split('</script>')[0];

test('the offline page is reproducible and includes all lessons', () => {
  const cwd = fileURLToPath(new URL('../', import.meta.url));
  const rendered = execFileSync(process.env.PYTHON_BIN || 'python3', ['-c', 'import build,sys;sys.stdout.write(build.render())'], {cwd, encoding:'utf8'});
  assert.equal(rendered, page);
  assert.doesNotMatch(page, /src="|href="http|@import|fetch\(|https:\/\//);
  assert.doesNotMatch(page.split('<script>')[0], /onclick=/);
  assert.equal(vm.runInNewContext(source('lesson_scenes').split('const lessonsByGroup')[0] + '\ntopics.length'), 43);
});
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {test} from 'node:test';
import vm from 'node:vm';

const source = name => readFileSync(fileURLToPath(new URL(`../src/${name}.js`, import.meta.url)), 'utf8');
const lab = vm.createContext({});
const stubs = `const dims=c=>[0,1,2,3].map(i=>1+Math.max(...c.map(v=>v[i]))),by=new Map(catalogue.map(p=>[p.id,p]));let settings={},bags={};`;
vm.runInContext([data, source('geometry'), stubs, source('set_facts'), source('bot')].join('\n'), lab);
const run = code => JSON.parse(vm.runInContext(`JSON.stringify(${code})`, lab));

test('the catalogue is complete and its facts are right', () => {
  assert.deepEqual(run('[4,5,6,7].map(n=>catalogue.filter(p=>p.cells.length===n).length)'), [7, 27, 52, 709]);
  assert.equal(run('pieces.length'), 765);
  assert.deepEqual(run('catalogue.filter(p=>p.cells.length<6).filter(p=>{const m=metrics(p.cells);return m.components!==1||m.rank!==p.span||proof(p.cells).poses!==p.orientations||shapeId(reflect(p.cells))!==p.mirror||m.edges.length!==p.edges}).map(p=>p.id)'), []);
});

test('a +90° turn moves cells as the game does', () => {
  // rotate_blocks_nd sends (a,b) to (b,-a): an X arm turns to -Y, which is up.
  assert.deepEqual(run("gameTurn([[0,0,0,0],[1,0,0,0]],'XY')"), [[0, 1, 0, 0], [0, 0, 0, 0]]);
  const up = run('projectGame(0,0)([0,-1,0])');
  assert.ok(up[1] < 0, 'negative Y is drawn towards the top of the screen');
});

test('broken and repeated pieces in the current set are reported', () => {
  const problems = run("inspectSet(GAME_DATA.sets.find(s=>s.id==='standard_4d_5')).problems");
  assert.equal(problems.length, 2);
  assert.match(problems[0], /TEE4, CORK4, FORK4 are in separate parts/);
  assert.match(problems[1], /STAIR4 is the same shape as SKEW4_B/);
  assert.deepEqual(run("inspectSet(GAME_DATA.sets.find(s=>s.id==='standard_4d_5')).rows.map(r=>r.span)"), [4, 4, 4, 4, 4, 4, 4]);
});

test('the candidate sets are sound and export what pieces/config holds', () => {
  for (const id of ['balanced_4d', 'five_cell_4d']) {
    assert.deepEqual(run(`inspectSet(GAME_DATA.sets.find(s=>s.id==='${id}')).problems`), []);
    const file = run(`gameExport(GAME_DATA.sets.find(s=>s.id==='${id}'))`);
    assert.equal(file.id, id);
    assert.deepEqual(Object.keys(file.pieces[0]), ['name', 'blocks', 'color_id']);
  }
});

test('the automatic spawn pose is flat whenever the shape allows it', () => {
  assert.deepEqual(run('catalogue.filter(p=>p.cells.length<6&&(dims(automaticSpawn(p))[1]===1)!==(p.span<4)).map(p=>p.id)'), []);
  assert.deepEqual(run('catalogue.filter(p=>p.cells.length<6&&shapeId(automaticSpawn(p))!==p.id).map(p=>p.id)'), []);
});

test('the bot reaches the poses the bench bot reaches', () => {
  // Counts from pieces/bench/playout.cpp on the compact and standard boards.
  const expected = JSON.parse(read('data/benchmark_results.json')).poses;
  for (const [board, sets] of Object.entries(expected)) for (const [id, counts] of Object.entries(sets)) {
    const dims = JSON.stringify(run('GAME_DATA.bench.boards').find(b => b.id === board).dims);
    assert.deepEqual(run(`GAME_DATA.sets.find(s=>s.id==='${id}').pieces.map(p=>botPoses(botBoard(${dims}),p.blocks).length)`), counts, `${board} ${id}`);
  }
});

test('the bot clears layers with the balanced set and not with the old default', () => {
  const cleared = id => run(`(()=>{const b=botBoard([4,8,3,3]),bag=GAME_DATA.sets.find(s=>s.id==='${id}').pieces.map(p=>({poses:botPoses(b,p.blocks,2)}));return [1,2,3,4].map(seed=>botGame(b,bag,{maxCells:600,attention:1,seed}).cleared).reduce((a,b)=>a+b)/4})()`);
  assert.ok(cleared('balanced_4d') > cleared('standard_4d_5') + 0.1);
});

test('named shapes and exported game sets agree with production records', () => {
  const {lists} = JSON.parse(read('data/production_sets.json'));
  const named = new Set(run('catalogue.flatMap(p=>p.catalogue_names)'));
  const keys = ['pieces_3d', 'pieces_4d_5', 'pieces_4d_6', 'pieces_4d_7',
    'pieces_4d_balanced', 'pieces_4d_five_cell'];
  const missing = keys.flatMap(k => lists[k].map(p => p.name)).filter(n => !named.has(n));
  assert.deepEqual([...new Set(missing)].sort(), ['CORK4', 'FORK4', 'FORK6', 'TEE4']);
  for (const [id, key] of Object.entries({
    balanced_4d: 'pieces_4d_balanced', five_cell_4d: 'pieces_4d_five_cell',
    standard_4d_5: 'pieces_4d_5', embedded_3d: 'pieces_3d'
  })) {
    const file = run(`gameExport(GAME_DATA.sets.find(s=>s.id==='${id}'))`);
    assert.equal(file.format, 'tet4d.piece-set.v1');
    assert.deepEqual(file.pieces, lists[key]);
  }
});

test('benchmark covers every reference and production set, board and player', () => {
  const {sets} = JSON.parse(read('data/production_sets.json'));
  const {results, boards, players} = run('GAME_DATA.bench');
  assert.deepEqual(Object.keys(results).sort(), Object.keys(sets).sort());
  for (const rows of Object.values(results)) {
    assert.deepEqual(Object.keys(rows).sort(), boards.map(b => b.id).sort());
    for (const row of Object.values(rows)) {
      assert.deepEqual(Object.keys(row).sort(), players.map(p => p.id).sort());
    }
  }
});
