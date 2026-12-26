// Sets tab: the game's piece sets and the user's bags, side by side.
let chosenSet = 'balanced_4d', trialToken = 0;
const text = (tag, content, cls = '') => {
  const el = document.createElement(tag);
  el.textContent = content;
  el.className = cls;
  return el;
};
const percent = value => value === undefined ? '–' : Math.round(value * 100) + '%';
const roles = [['default', 'Default in the game'], ['game', 'Other sets in the game'], ['bag', 'My bags'], ['reference', 'Tested and not chosen']];

function renderSets() {
  if ($('sets').hidden) return;
  const sets = allSets(), set = sets.find(s => s.id === chosenSet) || sets[0], {rows, problems, facts} = inspectSet(set);
  chosenSet = set.id;
  $('setList').replaceChildren(...roles.flatMap(([role, heading]) => {
    const group = sets.filter(s => s.role === role);
    return group.length ? [text('h3', heading), ...group.map(s => button(s.label, () => {
      chosenSet = s.id;
      trialToken++;
      $('trialResult').replaceChildren();
      $('trialStatus').textContent = '';
      renderSets();
      $('setView').scrollTop = 0;
    }, s.id === chosenSet ? 'active' : ''))] : [];
  }));
  $('setTitle').textContent = set.label;
  $('setNote').textContent = set.note;
  $('setFlags').className = problems.length ? 'problems' : 'fine';
  $('setFlags').replaceChildren(...(problems.length ? problems : ['Every piece is connected, and no shape appears twice.']).map(p => text('p', p)));
  $('setFacts').replaceChildren(...facts.map(([name, value]) => {
    const box = document.createElement('div');
    box.append(text('small', name), text('b', String(value)));
    return box;
  }));
  $('setPieces').replaceChildren(...rows.map(row => {
    const card = document.createElement('div'), canvas = document.createElement('canvas');
    card.className = 'piece' + (row.parts > 1 || row.twin ? ' broken' : '');
    const state = row.parts > 1 ? row.parts + ' separate parts' : row.twin ? 'Same as ' + row.twin : row.span < 4 ? 'Lies flat' : 'Spans all four axes';
    card.append(canvas, text('b', row.name), text('small', row.blocks.length + ' cells · ' + state));
    if (by.has(row.id)) card.append(button('Open in Lab', () => {
      returnLab(by.get(row.id));
      change(s => s.p.id === row.id ? normalize(row.blocks) : s.c);
    }));
    return card;
  }));
  rows.forEach((row, i) => {
    const colour = GAME_DATA.colours[row.color_id] || GAME_DATA.colours[0];
    draw($('setPieces').children[i].firstChild, normalize(row.blocks), true, {colors: row.blocks.map(() => colour)});
  });
  $('setExport').disabled = problems.length > 0;
  $('setExport').title = problems.length ? 'Fix the problems below first' : 'A file with the names, cells and colours that pieces/config uses';
  $('setExport').onclick = () => save(gameExport(set), gameExport(set).id + '.piece-set.json');
  $('setCopy').disabled = !rows.length || rows.some(r => !by.has(r.id));
  $('setCopy').title = $('setCopy').disabled ? 'A set with broken pieces cannot be copied' : '';
  $('setCopy').onclick = async () => {
    const name = await newBag(new Set(rows.map(r => r.id)), (set.label + ' copy').slice(0, 32));
    if (name) {
      chosenSet = 'bag:' + name;
      renderSets();
    }
  };
  renderScores(set);
}

function scoreTable(head, lines) {
  const table = document.createElement('table'), row = (cells, tag, cls) => {
    const tr = document.createElement('tr');
    tr.className = cls;
    tr.append(...cells.map(c => text(tag, c)));
    return tr;
  };
  table.append(row(head, 'th', ''), ...lines.map(([cells, cls]) => row(cells, 'td', cls || '')));
  return table;
}
function renderScores(set) {
  $('benchGames').textContent = GAME_DATA.bench.games;
  const {boards, players, results} = GAME_DATA.bench, usual = GAME_DATA.sets.find(s => s.role === 'default');
  const own = results[set.id];
  if (!own) {
    $('setScores').replaceChildren(text('p', 'Not part of the recorded benchmark. Use the trial below.', 'mut'));
    return;
  }
  const lines = players.map(player => [[player.label, ...boards.map(board => {
    const theirs = percent(results[usual.id][board.id]?.[player.id].cleared), mine = percent(own[board.id]?.[player.id].cleared);
    return set === usual ? mine : mine + ' (default ' + theirs + ')';
  })]]);
  $('setScores').replaceChildren(scoreTable(['Player', ...boards.map(b => b.label)], lines));
}

for (const b of GAME_DATA.bench.boards) $('trialBoard').add(new Option(b.label, b.id));
for (const p of GAME_DATA.bench.players.filter(p => p.max_turns <= 3)) $('trialPlayer').add(new Option(p.label, p.id));
$('trialRun').onclick = async () => {
  const token = ++trialToken, games = 40, chosen = allSets().find(s => s.id === chosenSet);
  const board = GAME_DATA.bench.boards.find(b => b.id === $('trialBoard').value), player = GAME_DATA.bench.players.find(p => p.id === $('trialPlayer').value);
  const compared = [chosen, ...GAME_DATA.sets.filter(s => s !== chosen && (s.role === 'default' || s.id === 'standard_4d_5'))].filter(s => s.pieces.length);
  const field = botBoard(board.dims), lines = [];
  for (const set of compared) {
    const bag = set.pieces.map(p => ({poses: botPoses(field, p.blocks, player.max_turns)}));
    if (bag.some(p => !p.poses.length)) {
      lines.push([[set.label, 'A piece does not fit this board', '', '']]);
      continue;
    }
    const played = [];
    for (let game = 0; game < games; game++) {
      $('trialStatus').textContent = set.label + ' · game ' + (game + 1) + ' of ' + games;
      await new Promise(done => setTimeout(done));
      if (token !== trialToken) return;
      played.push(botGame(field, bag, {maxCells: board.max_cells, attention: player.attention, seed: 1 + game}));
    }
    const mean = key => played.reduce((sum, g) => sum + g[key], 0) / games;
    lines.push([[set.label, percent(mean('cleared')), String(Math.round(mean('dealt'))), played.filter(g => g.finished).length + ' of ' + games], set === chosen ? 'mine' : '']);
    $('trialResult').replaceChildren(scoreTable(['Set', 'Cleared', 'Pieces per game', 'Reached the end'], lines));
  }
  $('trialStatus').textContent = 'Done';
};
let setsWidth = 0;
new ResizeObserver(([entry]) => {
  if (Math.round(entry.contentRect.width) === setsWidth) return;
  setsWidth = Math.round(entry.contentRect.width);
  renderSets();
}).observe($('setView'));
