// aakhri jaanch: 15 lagataar-chain (BUY / SELL / palti x 5 shuruaat) x spread 0.18 / 0.25 ; floating aur BSL ginti
'use strict';
const SPS = (process.env.SPS || '0.18,0.25').split(',').map(Number);
const { fork } = require('child_process'), fs = require('fs');
if (process.argv[2] === 'worker') {
  const S = require('./s6.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
  process.on('message', v => {
    const out = {};
    for (const sp of SPS) {
      const cfg = Object.assign({}, S.BASE, v, { spread: sp }), ch = [];
      for (const mode of [1, -1, 'alt']) for (const off of [0, 3000, 7000, 11000, 15000]) {
        const L = S.chain(B, cfg, 0, B.n - 1, mode, off);
        let cum = 0, peak = 0, dd = 0, bsl = 0, f30 = 0, worstF = 0, n = 0, hrs = 0, mon = {};
        for (const r of L) {
          const eqMin = cum + Math.min(0, r.minnet); if (peak - eqMin > dd) dd = peak - eqMin;
          cum += r.pl; if (cum > peak) peak = cum; if (r.kind === 'BSL') bsl++; if (r.minf <= -30) f30++; if (r.minf < worstF) worstF = r.minf; n++;
          const m = new Date(r.t * 1000).toISOString().slice(0, 7); mon[m] = (mon[m] || 0) + r.pl;
        }
        ch.push({ net: cum, dd, bsl, f30, worstF, n, lossMonths: Object.values(mon).filter(x => x < 0).length, months: Object.keys(mon).length });
      }
      out[sp] = ch;
    }
    const cfg = Object.assign({}, S.BASE, v), I = [];
    for (let i = 0; i < B.n - 600; i += 360) for (const d of [1, -1]) { const r = S.runCycle(B, i, d, cfg); I.push([r.kind, r.pl, r.dur, r.used, r.minf]); }
    out.ind = I;
    process.send({ v, out });
  });
  return;
}
const V = require(require('path').resolve(process.argv[2])), OUT = process.argv[3];
const res = []; let next = 0, busy = 0;
for (let w = 0; w < 4; w++) {
  const c = fork(__filename, ['worker']); busy++;
  const go = () => { if (next >= V.length) { c.kill(); if (--busy === 0) { fs.writeFileSync(OUT, JSON.stringify(res)); report(); } return; } c.send(V[next++]); };
  c.on('message', m => { res.push(m); go(); }); go();
}
function report() {
  const q = (a, p) => { const s = a.slice().sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(s.length * p))]; };
  res.sort((a, b) => V.findIndex(v => v.name === a.v.name) - V.findIndex(v => v.name === b.v.name));
  for (const { v, out } of res) {
    const line = [v.name.padEnd(30)];
    for (const sp of SPS.map(String)) {
      const C = out[sp];
      line.push(`sp${sp}: net med ${Math.round(q(C.map(c => c.net), 0.5))} min ${Math.round(Math.min(...C.map(c => c.net)))} | DD med ${Math.round(q(C.map(c => c.dd), 0.5))} max ${Math.round(Math.max(...C.map(c => c.dd)))} | BSL/chain ${(C.reduce((a, c) => a + c.bsl, 0) / C.length).toFixed(1)} | float<=-30 /chain ${(C.reduce((a, c) => a + c.f30, 0) / C.length).toFixed(1)} | cycles ${Math.round(q(C.map(c => c.n), 0.5))} | ghate mahine ${(C.reduce((a, c) => a + c.lossMonths, 0) / C.length).toFixed(1)}/${C[0].months}`);
    }
    const I = out.ind, one = I.filter(x => x[3] === 1), avg = (a, k) => a.reduce((t, x) => t + x[k], 0) / Math.max(1, a.length);
    line.push(`alag cycle ${I.length}: avg $${avg(I, 1).toFixed(2)} | avg ${(avg(I, 2) / 3600).toFixed(1)}h | 24h+ ${I.filter(x => x[2] > 86400).length} | BSL ${I.filter(x => x[0] === 'BSL').length} | 1-SELL wale ${one.length}: avg $${avg(one, 1).toFixed(2)} ${(avg(one, 2) / 3600).toFixed(1)}h, 24h+ ${one.filter(x => x[2] > 86400).length}`);
    console.log(line.join('\n   '));
  }
}
