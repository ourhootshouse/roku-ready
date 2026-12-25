export const QR_SOURCE = `/** Compact byte-mode QR encoder (versions 1–15, ECC M) for guest welcome links. */

const EXP = new Uint8Array(512);
const LOG = new Uint8Array(256);
(() => {
  let x = 1;
  for (let i = 0; i < 255; i++) {
    EXP[i] = x;
    LOG[x] = i;
    x <<= 1;
    if (x & 0x100) x ^= 0x11d;
  }
  for (let i = 255; i < 512; i++) EXP[i] = EXP[i - 255];
})();

function gfMul(a, b) {
  if (!a || !b) return 0;
  return EXP[LOG[a] + LOG[b]];
}

function rsGenerator(degree) {
  let poly = [1];
  for (let i = 0; i < degree; i++) {
    const next = new Array(poly.length + 1).fill(0);
    for (let j = 0; j < poly.length; j++) {
      next[j] ^= poly[j];
      next[j + 1] ^= gfMul(poly[j], EXP[i]);
    }
    poly = next;
  }
  return poly;
}

function rsEncode(data, eccLen) {
  const gen = rsGenerator(eccLen);
  const ecc = new Array(eccLen).fill(0);
  for (const byte of data) {
    const factor = byte ^ ecc[0];
    ecc.shift();
    ecc.push(0);
    if (!factor) continue;
    for (let i = 0; i < eccLen; i++) ecc[i] ^= gfMul(gen[i + 1], factor);
  }
  return ecc;
}

// version: [totalCodewords, eccPerBlock, group1Blocks, group1Data, group2Blocks, group2Data]
const VERSIONS = {
  1: [26, 10, 1, 16, 0, 0],
  2: [44, 16, 1, 28, 0, 0],
  3: [70, 26, 1, 44, 0, 0],
  4: [100, 18, 2, 32, 0, 0],
  5: [134, 24, 2, 43, 0, 0],
  6: [172, 16, 4, 27, 0, 0],
  7: [196, 18, 4, 31, 0, 0],
  8: [242, 22, 2, 38, 2, 39],
  9: [292, 22, 3, 36, 2, 37],
  10: [346, 26, 4, 43, 1, 44],
  11: [404, 30, 1, 50, 4, 51],
  12: [466, 22, 6, 36, 2, 37],
  13: [532, 22, 8, 37, 1, 38],
  14: [581, 24, 4, 40, 5, 41],
  15: [655, 24, 5, 41, 5, 42],
};

const ALIGN = {
  1: [],
  2: [6, 18],
  3: [6, 22],
  4: [6, 26],
  5: [6, 30],
  6: [6, 34],
  7: [6, 22, 38],
  8: [6, 24, 42],
  9: [6, 26, 46],
  10: [6, 28, 50],
  11: [6, 30, 54],
  12: [6, 32, 58],
  13: [6, 34, 62],
  14: [6, 26, 46, 66],
  15: [6, 26, 48, 70],
};

function dataCapacity(version) {
  const [, , g1, d1, g2, d2] = VERSIONS[version];
  return g1 * d1 + g2 * d2;
}

function chooseVersion(byteLen) {
  for (let v = 1; v <= 15; v++) {
    const header = v < 10 ? 2 : 3;
    if (byteLen + header <= dataCapacity(v)) return v;
  }
  throw new Error("QR payload too long");
}

function encodeData(bytes, version) {
  const capacity = dataCapacity(version);
  const bits = [];
  const push = (value, len) => {
    for (let i = len - 1; i >= 0; i--) bits.push((value >>> i) & 1);
  };
  push(0b0100, 4);
  push(bytes.length, version < 10 ? 8 : 16);
  for (const b of bytes) push(b, 8);
  const maxBits = capacity * 8;
  const remain = Math.min(4, maxBits - bits.length);
  for (let i = 0; i < remain; i++) bits.push(0);
  while (bits.length % 8) bits.push(0);
  const data = [];
  for (let i = 0; i < bits.length; i += 8) {
    let v = 0;
    for (let j = 0; j < 8; j++) v = (v << 1) | bits[i + j];
    data.push(v);
  }
  const pads = [0xec, 0x11];
  let p = 0;
  while (data.length < capacity) data.push(pads[p++ % 2]);
  return data;
}

function interleave(data, version) {
  const [, eccLen, g1, d1, g2, d2] = VERSIONS[version];
  const blocks = [];
  let offset = 0;
  for (let i = 0; i < g1; i++) {
    const block = data.slice(offset, offset + d1);
    offset += d1;
    blocks.push({ data: block, ecc: rsEncode(block, eccLen) });
  }
  for (let i = 0; i < g2; i++) {
    const block = data.slice(offset, offset + d2);
    offset += d2;
    blocks.push({ data: block, ecc: rsEncode(block, eccLen) });
  }
  const out = [];
  const maxData = Math.max(d1, d2);
  for (let i = 0; i < maxData; i++) {
    for (const block of blocks) if (i < block.data.length) out.push(block.data[i]);
  }
  for (let i = 0; i < eccLen; i++) {
    for (const block of blocks) out.push(block.ecc[i]);
  }
  return out;
}

function sizeOf(version) {
  return 21 + (version - 1) * 4;
}

function makeMatrix(version) {
  const n = sizeOf(version);
  const modules = Array.from({ length: n }, () => Array(n).fill(null));
  const reserved = Array.from({ length: n }, () => Array(n).fill(false));

  const set = (r, c, dark, reserve = true) => {
    if (r < 0 || c < 0 || r >= n || c >= n) return;
    modules[r][c] = dark;
    if (reserve) reserved[r][c] = true;
  };

  const finder = (r, c) => {
    for (let y = -1; y <= 7; y++) {
      for (let x = -1; x <= 7; x++) {
        const rr = r + y;
        const cc = c + x;
        if (rr < 0 || cc < 0 || rr >= n || cc >= n) continue;
        const on = x >= 0 && x <= 6 && y >= 0 && y <= 6 && (x === 0 || x === 6 || y === 0 || y === 6 || (x >= 2 && x <= 4 && y >= 2 && y <= 4));
        set(rr, cc, on);
      }
    }
  };
  finder(0, 0);
  finder(0, n - 7);
  finder(n - 7, 0);

  for (let i = 8; i < n - 8; i++) {
    set(6, i, i % 2 === 0);
    set(i, 6, i % 2 === 0);
  }

  for (const r of ALIGN[version]) {
    for (const c of ALIGN[version]) {
      if ((r === 6 && c === 6) || (r === 6 && c === n - 7) || (r === n - 7 && c === 6)) continue;
      for (let y = -2; y <= 2; y++) {
        for (let x = -2; x <= 2; x++) {
          const on = Math.max(Math.abs(x), Math.abs(y)) !== 1;
          set(r + y, c + x, on);
        }
      }
    }
  }

  set(n - 8, 8, true);

  for (let i = 0; i < 9; i++) {
    reserved[8][i] = true;
    reserved[i][8] = true;
  }
  for (let i = 0; i < 8; i++) {
    reserved[8][n - 1 - i] = true;
    reserved[n - 1 - i][8] = true;
  }
  if (version >= 7) {
    for (let i = 0; i < 6; i++) {
      for (let j = 0; j < 3; j++) {
        reserved[i][n - 11 + j] = true;
        reserved[n - 11 + j][i] = true;
      }
    }
  }

  return { modules, reserved, n };
}

function maskBit(mask, r, c) {
  switch (mask) {
    case 0: return (r + c) % 2 === 0;
    case 1: return r % 2 === 0;
    case 2: return c % 3 === 0;
    case 3: return (r + c) % 3 === 0;
    case 4: return (Math.floor(r / 2) + Math.floor(c / 3)) % 2 === 0;
    case 5: return ((r * c) % 2) + ((r * c) % 3) === 0;
    case 6: return (((r * c) % 2) + ((r * c) % 3)) % 2 === 0;
    default: return (((r + c) % 2) + ((r * c) % 3)) % 2 === 0;
  }
}

function placeData(modules, reserved, codewords, mask) {
  const n = modules.length;
  const bits = [];
  for (const cw of codewords) {
    for (let i = 7; i >= 0; i--) bits.push((cw >>> i) & 1);
  }
  let k = 0;
  let upward = true;
  for (let col = n - 1; col > 0; col -= 2) {
    if (col === 6) col--;
    for (let i = 0; i < n; i++) {
      const row = upward ? n - 1 - i : i;
      for (let dc = 0; dc < 2; dc++) {
        const c = col - dc;
        if (reserved[row][c]) continue;
        let bit = k < bits.length ? bits[k++] : 0;
        if (maskBit(mask, row, c)) bit ^= 1;
        modules[row][c] = bit === 1;
      }
    }
    upward = !upward;
  }
}

function formatBits(mask) {
  const data = (0b00 << 3) | mask; // ECC M = 00
  let bits = data << 10;
  const gen = 0b10100110111;
  for (let i = 14; i >= 10; i--) {
    if ((bits >>> i) & 1) bits ^= gen << (i - 10);
  }
  return ((data << 10) | bits) ^ 0b101010000010010;
}

function versionBits(version) {
  let bits = version << 12;
  const gen = 0b1111100100101;
  for (let i = 17; i >= 12; i--) {
    if ((bits >>> i) & 1) bits ^= gen << (i - 12);
  }
  return (version << 12) | bits;
}

function drawFormat(modules, mask) {
  const n = modules.length;
  const bits = formatBits(mask);
  const positionsA = [
    [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5], [8, 7], [8, 8],
    [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8],
  ];
  const positionsB = [
    [n - 1, 8], [n - 2, 8], [n - 3, 8], [n - 4, 8], [n - 5, 8], [n - 6, 8], [n - 7, 8],
    [8, n - 8], [8, n - 7], [8, n - 6], [8, n - 5], [8, n - 4], [8, n - 3], [8, n - 2], [8, n - 1],
  ];
  for (let i = 0; i < 15; i++) {
    const dark = ((bits >>> (14 - i)) & 1) === 1;
    modules[positionsA[i][0]][positionsA[i][1]] = dark;
    modules[positionsB[i][0]][positionsB[i][1]] = dark;
  }
}

function drawVersion(modules, version) {
  if (version < 7) return;
  const n = modules.length;
  const bits = versionBits(version);
  for (let i = 0; i < 18; i++) {
    const dark = ((bits >>> i) & 1) === 1;
    const r = Math.floor(i / 3);
    const c = i % 3;
    modules[r][n - 11 + c] = dark;
    modules[n - 11 + c][r] = dark;
  }
}

function penalty(modules) {
  const n = modules.length;
  let score = 0;
  const runScore = (line) => {
    let run = 1;
    let s = 0;
    for (let i = 1; i < line.length; i++) {
      if (line[i] === line[i - 1]) run++;
      else {
        if (run >= 5) s += 3 + (run - 5);
        run = 1;
      }
    }
    if (run >= 5) s += 3 + (run - 5);
    return s;
  };
  for (let r = 0; r < n; r++) score += runScore(modules[r]);
  for (let c = 0; c < n; c++) score += runScore(modules.map((row) => row[c]));
  for (let r = 0; r < n - 1; r++) {
    for (let c = 0; c < n - 1; c++) {
      const v = modules[r][c];
      if (v === modules[r][c + 1] && v === modules[r + 1][c] && v === modules[r + 1][c + 1]) score += 3;
    }
  }
  const finder = [true, false, true, true, true, false, true, false, false, false, false];
  const finderRev = [...finder].reverse();
  const hasFinder = (line, i, pat) => pat.every((v, k) => line[i + k] === v);
  for (let r = 0; r < n; r++) {
    for (let c = 0; c <= n - 11; c++) {
      if (hasFinder(modules[r], c, finder) || hasFinder(modules[r], c, finderRev)) score += 40;
    }
  }
  for (let c = 0; c < n; c++) {
    const col = modules.map((row) => row[c]);
    for (let r = 0; r <= n - 11; r++) {
      if (hasFinder(col, r, finder) || hasFinder(col, r, finderRev)) score += 40;
    }
  }
  let dark = 0;
  for (const row of modules) for (const cell of row) if (cell) dark++;
  const percent = (dark * 100) / (n * n);
  score += Math.floor(Math.abs(percent - 50) / 5) * 10;
  return score;
}

function qrMatrix(text) {
  const bytes = Array.from(new TextEncoder().encode(String(text)));
  const version = chooseVersion(bytes.length);
  const data = encodeData(bytes, version);
  const codewords = interleave(data, version);
  let best = null;
  let bestScore = Infinity;
  for (let mask = 0; mask < 8; mask++) {
    const { modules, reserved } = makeMatrix(version);
    placeData(modules, reserved, codewords, mask);
    drawFormat(modules, mask);
    drawVersion(modules, version);
    const score = penalty(modules);
    if (score < bestScore) {
      bestScore = score;
      best = modules;
    }
  }
  return best;
}

function qrSvg(text, options = {}) {
  const matrix = qrMatrix(text);
  const n = matrix.length;
  const quiet = options.quiet ?? 2;
  const dim = n + quiet * 2;
  const dark = options.dark || "#140c22";
  const light = options.light || "#ffffff";
  let path = "";
  for (let r = 0; r < n; r++) {
    for (let c = 0; c < n; c++) {
      if (matrix[r][c]) path += \`M\${c + quiet} \${r + quiet}h1v1h-1z\`;
    }
  }
  return \`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \${dim} \${dim}" role="img" aria-label="QR code" shape-rendering="crispEdges"><rect width="\${dim}" height="\${dim}" fill="\${light}"/><path fill="\${dark}" d="\${path}"/></svg>\`;
}
`;
