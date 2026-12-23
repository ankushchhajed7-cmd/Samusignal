// v10.94 chhota test: 100 -> 93.5 -> 103.5 -> 101.9 (ummeed: 94 SELL atka, 103 par BUY 0.02, main +2.2 trail par band, net ~ -13.5)
const U = require('./s6u.js');
const pts = [100, 93.5, 103.5, 101.9, 101.9];
const B = { T: [], O: [], H: [], L: [], C: [], n: 0 };
for (let i = 0; i < pts.length - 1; i++) { const a = pts[i], b = pts[i + 1]; B.T.push(i * 60); B.O.push(a); B.C.push(b); B.H.push(Math.max(a, b)); B.L.push(Math.min(a, b)); }
B.n = B.T.length;
const r = U.runCycle(B, 0, 1, Object.assign({}, U.BASE, { trailStep: 0.2, u2: true, maxHours: 1 }));
console.log(r.kind, 'net', r.pl.toFixed(2), 'worst net', r.minnet.toFixed(2), 'flips', r.flips);
