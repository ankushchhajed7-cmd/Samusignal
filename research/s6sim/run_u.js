'use strict';
const { fork } = require('child_process');
if (process.argv[2] === 'w') {
  const S = require('./s6.js'), U = require('./s6u.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
  process.on('message', v => {
    const M = v.eng === 'U' ? U : S, out = { ch: {}, ind: [] };
    for (const sp of (process.env.SPREADS ? process.env.SPREADS.split(',').map(Number) : [0.18, 0.25])) {
      const cfg = Object.assign({}, M.BASE, v.cfg, { spread: sp }), C = [];
      for (const [mode, off] of [[1, 0], [1, 7000], [-1, 0], [-1, 7000], ['alt', 0], ['alt', 7000]]) {
        const L = M.chain(B, cfg, 0, B.n - 1, mode, off); let cum = 0, peak = 0, dd = 0, bsl = 0, longest = 0, worstF = 0;
        for (const r of L) { const e = cum + Math.min(0, r.minnet); if (peak - e > dd) dd = peak - e; cum += r.pl; if (cum > peak) peak = cum; if (r.kind === 'BSL') bsl++; if (r.dur > longest) longest = r.dur; if (r.minf < worstF) worstF = r.minf; }
        C.push({ net: cum, dd, bsl, n: L.length, longest: longest / 86400, worstF });
      }
      out.ch[sp] = C;
    }
    const cfg = Object.assign({}, M.BASE, v.cfg);
    for (let i = 3000; i < B.n - 600; i += 360) for (const d of [1, -1]) { const r = M.runCycle(B, i, d, cfg); out.ind.push([r.kind, r.pl, r.minf, r.dur]); }
    process.send({ v, out });
  });
  return;
}
const V = require(require('path').resolve(process.argv[2]));
let next = 0, busy = 0; const R = [];
for (let w = 0; w < Math.min(4, V.length); w++) { const c = fork(__filename, ['w']); busy++; const go = () => { if (next >= V.length) { c.kill(); if (--busy === 0) rep(); return; } c.send(V[next++]); }; c.on('message', m => { R.push(m); go(); }); go(); }
function rep() {
  const med = a => a.slice().sort((x, y) => x - y)[Math.floor(a.length / 2)];
  for (const v of V) {
    const { out } = R.find(r => r.v.name === v.name); console.log('\n' + v.name);
    for (const sp of Object.keys(out.ch)) {
      const C = out.ch[sp];
      console.log('  spread ' + sp + ': kamai med ' + med(C.map(c => c.net)).toFixed(0) + ' min ' + Math.min(...C.map(c => c.net)).toFixed(0) +
        ' | DD med ' + med(C.map(c => c.dd)).toFixed(0) + ' max ' + Math.max(...C.map(c => c.dd)).toFixed(0) +
        ' | BSL/chain ' + (C.reduce((a, c) => a + c.bsl, 0) / 6).toFixed(1) + ' | cycles med ' + med(C.map(c => c.n)) +
        ' | sabse lamba ' + Math.max(...C.map(c => c.longest)).toFixed(0) + ' din | sabse bura floating ' + Math.min(...C.map(c => c.worstF)).toFixed(0));
    }
    const I = out.ind, f = I.map(x => x[2]).sort((a, b) => a - b), du = I.map(x => x[3]).sort((a, b) => a - b);
    console.log('  alag ' + I.length + ' cycle: avg $' + (I.reduce((a, x) => a + x[1], 0) / I.length).toFixed(2) + ' | BSL ' + I.filter(x => x[0] === 'BSL').length +
      ' | 7 din baad khule ' + I.filter(x => x[0] === 'OPEN').length + ' | floating 5% ' + f[Math.floor(f.length * .05)].toFixed(1) + ' 1% ' + f[Math.floor(f.length * .01)].toFixed(1) +
      ' | -3.4 se neeche ' + (f.filter(x => x < -3.4).length / f.length * 100).toFixed(0) + '% | aadha cycle ' + (du[Math.floor(du.length / 2)] / 3600).toFixed(1) + 'h');
  }
}
