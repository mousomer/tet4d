// What the Sets tab knows about a set: spawn poses, names, faults and the file
// the game reads. No page access here, so tests/lab.test.mjs can run it.
// `GAME_DATA` comes from pieces/config and pieces/bench through build.py.
const poseCache = new Map(), idByShape = new Map();
const canonical = c => rotations.map(r => signature(transform(c, r))).reduce((a, b) => a < b ? a : b);
const shapeId = c => {
  const key = canonical(c);
  if (!idByShape.size) for (const p of catalogue) idByShape.set(p.cells.length + '|' + canonical(p.cells), p.id);
  return idByShape.get(c.length + '|' + key);
};
const gameSpawns = new Map(GAME_DATA.sets.filter(s => ['balanced_4d', 'five_cell_4d'].includes(s.id)).flatMap(s => s.pieces.map(p => [p.id, p.blocks])));

// Lie flat if possible, stay in one W slice if possible, then rest on the most cells.
function automaticSpawn(piece) {
  if (!poseCache.has(piece.id)) {
    const poses = new Map(rotations.map(r => normalize(transform(piece.cells, r))).map(c => [signature(c), c]));
    const rank = c => {
      const [, y, z, w] = dims(c);
      return [y, w, -c.filter(v => v[1] === y - 1).length, -c.filter(v => !v[3]).length, z];
    };
    const order = (a, b) => a.key.map((v, i) => v - b.key[i]).find(Boolean) || (a.id < b.id ? -1 : 1);
    const best = [...poses].map(([id, c]) => ({id, c, key: rank(c)})).sort(order)[0];
    poseCache.set(piece.id, best.id.split(';').map(v => v.split(',').map(Number)));
  }
  return poseCache.get(piece.id);
}
const spawnPose = p => settings[p.id]?.spawn || gameSpawns.get(p.id) || automaticSpawn(p);
const gameName = p => settings[p.id]?.name || p.catalogue_names[0] || 'P' + p.id.replace('-', '_');

function bagSet(name) {
  const pieces = bags[name].map((id, i) => ({id, name: gameName(by.get(id)), blocks: spawnPose(by.get(id)), color_id: i % (GAME_DATA.colours.length - 1) + 1}));
  return {id: 'bag:' + name, label: name, role: 'bag', note: 'Your bag. Change its pieces in the Lab.', pieces};
}
const allSets = () => [...GAME_DATA.sets, ...Object.keys(bags).map(bagSet)];

// Facts about a set that decide how it feels to play.
function inspectSet(set) {
  const seen = new Map();
  const rows = set.pieces.map(p => {
    const {components} = metrics(p.blocks), size = dims(normalize(p.blocks)), key = canonical(p.blocks), twin = seen.get(key);
    if (!twin) seen.set(key, p.name);
    return {...p, id: p.id || shapeId(p.blocks), parts: components, span: size.filter(n => n > 1).length, twin};
  });
  const names = rows.map(r => r.name), list = found => found.map(r => r.name).join(', ');
  const split = rows.filter(r => r.parts > 1), repeats = rows.filter(r => r.twin), upright = rows.filter(r => r.span === 4);
  const problems = [];
  if (split.length) problems.push(list(split) + (split.length === 1 ? ' is' : ' are') + ' in separate parts. The pieces of a set should each be one connected shape.');
  for (const r of repeats) problems.push(r.name + ' is the same shape as ' + r.twin + ', turned.');
  const doubled = [...new Set(names.filter((n, i) => names.indexOf(n) !== i))];
  if (doubled.length) problems.push('Two pieces share the name ' + doubled.join(', ') + '.');
  if (!rows.length) problems.push('This bag has no pieces yet.');
  const cells = rows.reduce((sum, r) => sum + r.blocks.length, 0);
  return {rows, problems, facts: [
    ['Pieces', rows.length], ['Different shapes', rows.length - repeats.length],
    ['Cells per piece', rows.length ? (cells / rows.length).toFixed(1) : '–'],
    ['Can lie flat', rows.length - upright.length], ['Span all four axes', upright.length],
  ]};
}

function gameExport(set) {
  const id = set.id.replace(/^bag:/, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '') || 'set';
  return {format: 'tet4d.piece-set.v1', id, label: set.label, pieces: set.pieces.map(({name, blocks, color_id}) => ({name, blocks, color_id}))};
}
