// cycle kitne lambe: akela main (+2) vs SELL khula; v10.94 vs naya (spread 0.064)
const S = require('./s6.js'), U = require('./s6u.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
for (const [nm, c] of [['v10.94', { trailStep: 0.2, u2: true }], ['naya', { trailStep: 0.2, sym: true }]]) {
  const cfg = Object.assign({}, U.BASE, c, { spread: 0.064, maxHours: 24 * 60 }), A = [];
  for (let i = 3000; i < B.n - 90000; i += 360) for (const d of [1, -1]) A.push(U.runCycle(B, i, d, cfg));
  const single = A.filter(r => r.used === 0), multi = A.filter(r => r.used > 0), h = r => r.dur / 3600;
  const q = (a, p) => a.map(h).sort((x, y) => x - y)[Math.floor(a.length * p)];
  console.log(nm + ': kul ' + A.length + ' | akela main band ' + (single.length / A.length * 100).toFixed(0) + '% (aadha ' + q(single, 0.5).toFixed(1) + 'h)'
    + ' | SELL khula ' + (multi.length / A.length * 100).toFixed(0) + '%: aadha ' + q(multi, 0.5).toFixed(1) + 'h, 90% ' + q(multi, 0.9).toFixed(0) + 'h, 1 din+ ' + (multi.filter(r => h(r) > 24).length / A.length * 100).toFixed(1) + '%, 7 din+ ' + (multi.filter(r => h(r) > 168).length / A.length * 100).toFixed(1) + '%'
    + ' | BSL ' + (A.filter(r => r.kind === 'BSL').length / A.length * 100).toFixed(1) + '%');
}
