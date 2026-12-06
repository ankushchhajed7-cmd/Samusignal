// disha pehle ke bazaar ke saath (momentum) ya ulti? v10.94 niyam
const S = require('./s6.js'), U = require('./s6u.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
const cfg = Object.assign({}, U.BASE, { trailStep: 0.2, u2: true });
for (const H of [60, 240, 720]) {
  const g = { saath: [], ulta: [] };
  for (let i = 3000; i < B.n - 1500; i += 180) for (const d of [1, -1]) {
    const mv = B.C[i - 1] - B.O[i - H]; if (Math.abs(mv) < 3) continue;
    const r = U.runCycle(B, i, d, cfg); (Math.sign(mv) === d ? g.saath : g.ulta).push(r);
  }
  for (const k of ['saath', 'ulta']) { const a = g[k];
    console.log('pichhle ' + (H / 60) + 'h ki chaal ke ' + k.padEnd(5) + ': cycle ' + a.length + ' | bada DD ' + (a.filter(r => r.minf <= -30).length / a.length * 100).toFixed(0) + '% | BSL ' + (a.filter(r => r.kind === 'BSL').length / a.length * 100).toFixed(1) + '% | avg $' + (a.reduce((s, r) => s + r.pl, 0) / a.length).toFixed(2)); }
}
