// har kadam par haalat: user ka niyam, spread 0
const U = require('./s6u.js');
function mk(prices) {
  const n = prices.length, T = new Float64Array(n), O = new Float64Array(n), H = new Float64Array(n), L = new Float64Array(n), C = new Float64Array(n);
  let prev = prices[0]; prices.forEach((p, i) => { T[i] = i * 60; O[i] = prev; C[i] = p; H[i] = Math.max(prev, p); L[i] = Math.min(prev, p); prev = p; }); return { T, O, H, L, C, n };
}
const cfg = Object.assign({}, U.BASE, { spread: 0, lotMatch: true, tgt: 1e9, bsl: 1e9 });
const path = [100, 97, 100, 103, 101.9, 103, 106, 104.9, 106, 109, 107.9, 104, 100, 97, 95];
for (let k = 2; k <= path.length; k++) {
  const r = U.runCycle(mk(path.slice(0, k)), 0, 1, cfg);
  console.log('bhaav ' + String(path[k - 1]).padEnd(6) + ' net ' + r.pl.toFixed(2).padStart(7) + '  trades ' + r.used);
}
