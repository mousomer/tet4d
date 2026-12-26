// A small copy of pieces/bench/playout.cpp for the Sets tab: the same rules and
// the same cost terms, with one fixed set of weights instead of tuned ones.
// No page access here, so tests/lab.test.mjs runs this file on its own.
const BOT_WEIGHTS = {height: 0.35, holes: 2.5, bump: 0.35, peak: 0.3, cleared: -4, contact: -0.5};
const GRAVITY = 1;
const extents = cells => [0, 1, 2, 3].map(i => 1 + Math.max(...cells.map(v => v[i])));

function botBoard(dims) {
  const [X, , Z, W] = dims, columns = X * Z * W, column = (x, z, w) => x + X * (z + Z * w);
  const beside = new Int32Array(columns * 6).fill(columns); // `columns` stands for a wall
  for (let w = 0; w < W; w++) for (let z = 0; z < Z; z++) for (let x = 0; x < X; x++) {
    const near = [[x - 1, z, w], [x + 1, z, w], [x, z - 1, w], [x, z + 1, w], [x, z, w - 1], [x, z, w + 1]];
    near.forEach(([a, b, c], side) => {
      if (a >= 0 && a < X && b >= 0 && b < Z && c >= 0 && c < W) beside[column(x, z, w) * 6 + side] = column(a, b, c);
    });
  }
  return {dims, columns, column, beside};
}

// Every pose the player can reach on this board, fewest quarter-turns first.
function botPoses(board, shape, maxTurns = Infinity) {
  const fits = c => extents(c).every((n, i) => i === GRAVITY || n <= board.dims[i]);
  const start = normalize(shape), found = new Map(), poses = [];
  if (!fits(start)) return poses;
  let layer = [start];
  found.set(signature(start), 0);
  for (let turns = 0; layer.length && turns <= maxTurns; turns++) {
    const next = [];
    for (const cells of layer) {
      poses.push(botPose(board, cells, turns));
      for (const plane of ['XY', 'XZ', 'YZ', 'XW', 'YW', 'ZW']) for (const d of [1, -1]) {
        const turned = gameTurn(cells, plane, d), id = signature(turned);
        if (!found.has(id) && fits(turned)) {
          found.set(id, turns + 1);
          next.push(turned);
        }
      }
    }
    layer = next;
  }
  return poses;
}

function botPose(board, cells, turns) {
  const [X, Y, Z, W] = extents(cells), columns = new Map();
  for (const [x, y, z, w] of cells) {
    const key = [x, z, w].join();
    // Y grows downwards in the game; count upwards from the piece's base.
    columns.set(key, [...(columns.get(key) || []), Y - 1 - y].sort((a, b) => a - b));
  }
  const keys = [...columns.keys()], at = keys.map(k => k.split(',').map(Number));
  const steps = [[-1, 0, 0], [1, 0, 0], [0, -1, 0], [0, 1, 0], [0, 0, -1], [0, 0, 1]];
  const beside = at.map(p => steps.map(s => keys.indexOf(p.map((v, i) => v + s[i]).join())));
  const places = [];
  for (let w = 0; w + W <= board.dims[3]; w++) for (let z = 0; z + Z <= board.dims[2]; z++) for (let x = 0; x + X <= board.dims[0]; x++)
    places.push(at.map(([a, b, c]) => board.column(x + a, z + b, w + c)));
  const ups = keys.map(k => columns.get(k));
  return {turns, height: Y, ups, offset: ups.map(u => u[0]), top: ups.map(u => u[u.length - 1]), beside, places};
}

function botRandom(seed) { // mulberry32
  return () => {
    seed = seed + 0x6D2B79F5 | 0;
    let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

// Play one game and return the share of `maxCells` that was cleared.
function botGame(board, bag, {maxCells, attention, seed}) {
  const random = botRandom(seed), {columns, dims} = board, width = columns + 1, levels = dims[GRAVITY] + 1, K = BOT_WEIGHTS;
  const filled = new Uint8Array(levels * width), count = new Int32Array(levels), top = new Int32Array(columns), added = new Int32Array(levels);
  for (let level = 0; level < levels; level++) filled[level * width + columns] = 1;
  let queue = [], placed = 0, cleared = 0, dealt = 0;
  while (placed < maxCells) {
    if (!queue.length) {
      queue = bag.map((_, i) => i);
      for (let i = queue.length - 1; i > 0; i--) {
        const j = Math.floor(random() * (i + 1));
        [queue[i], queue[j]] = [queue[j], queue[i]];
      }
    }
    const piece = bag[queue.pop()];
    let best = Infinity, choice = null;
    for (const pose of piece.poses) {
      // A casual player overlooks poses, but never the one in hand.
      if (pose.turns && attention < 1 && random() > attention) continue;
      for (const place of pose.places) {
        let base = 0;
        for (let i = 0; i < place.length; i++) base = Math.max(base, top[place[i]] - pose.offset[i]);
        if (base + pose.height > dims[GRAVITY]) continue;
        let height = 0, holes = 0, bump = 0, contact = 0, peak = 0, full = 0;
        for (let i = 0; i < place.length; i++) {
          const here = place[i], newTop = base + pose.top[i] + 1;
          peak = Math.max(peak, newTop);
          holes += newTop - top[here] - pose.ups[i].length;
          for (const up of pose.ups[i]) {
            const level = base + up, row = level * width;
            height += level;
            added[level]++;
            if (!level || filled[row - width + here]) contact++;
            for (let side = 0; side < 6; side++) contact += filled[row + board.beside[here * 6 + side]];
          }
          for (let side = 0; side < 6; side++) {
            const next = board.beside[here * 6 + side];
            if (next === columns) continue;
            const before = Math.abs(top[next] - top[here]), other = pose.beside[i][side];
            // Both columns visit an inner pair, so each counts half.
            bump += other < 0 ? Math.abs(top[next] - newTop) - before : 0.5 * (Math.abs(base + pose.top[other] + 1 - newTop) - before);
          }
        }
        for (let level = base; level < base + pose.height; level++) {
          if (count[level] + added[level] === columns) full++;
          added[level] = 0;
        }
        const cost = K.height * height + K.holes * holes + K.bump * bump + K.peak * peak + K.cleared * full + K.contact * contact;
        if (cost < best) {
          best = cost;
          choice = [pose, place, base];
        }
      }
    }
    if (!choice) break; // topped out
    const [pose, place, base] = choice;
    place.forEach((column, i) => pose.ups[i].forEach(up => {
      filled[(base + up) * width + column] = 1;
      count[base + up]++;
      placed++;
    }));
    dealt++;
    let write = 0;
    for (let read = 0; read < levels; read++) {
      if (count[read] === columns) {
        cleared += columns;
        continue;
      }
      if (write !== read) {
        filled.copyWithin(write * width, read * width, (read + 1) * width);
        count[write] = count[read];
      }
      write++;
    }
    for (; write < levels; write++) {
      filled.fill(0, write * width, write * width + columns);
      count[write] = 0;
    }
    for (let column = 0; column < columns; column++) {
      let height = levels;
      while (height && !filled[(height - 1) * width + column]) height--;
      top[column] = height;
    }
  }
  return {cleared: cleared / maxCells, dealt, finished: placed >= maxCells};
}
