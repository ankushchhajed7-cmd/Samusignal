// 6 Dec: bade DD wale cycle kahan se aate hain? (v10.94 niyam) - baad ka bazaar (trend / sideways), pehle ka bazaar, IST ghanta, din
const S = require('./s6.js'), U = require('./s6u.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
const cfg = Object.assign({}, U.BASE, { trailStep: 0.2, u2: true });
const er = (a, b) => { let hi = -1e9, lo = 1e9, p = 0; for (let i = a; i < b; i++) { if (B.H[i] > hi) hi = B.H[i]; if (B.L[i] < lo) lo = B.L[i]; p += Math.abs(B.C[i] - B.O[i]); }
  return { er: Math.abs(B.C[b - 1] - B.O[a]) / (hi - lo || 1e-9), rng: hi - lo }; };
const R = [];
for (let i = 3000; i < B.n - 1500; i += 180) for (const d of [1, -1]) {
  const r = U.runCycle(B, i, d, cfg), pre = er(i - 360, i), post = er(i, i + 720);
  const t = new Date((B.T[i] + 19800) * 1000);
  R.push({ k: r.kind, pl: r.pl, f: r.minf, fl: r.flips, preEr: pre.er, preR: pre.rng, postEr: post.er, h: t.getUTCHours(), wd: t.getUTCDay() });
}
const big = x => x.f <= -30;
function tab(name, keyf, labels) {
  console.log('\n' + name); const g = new Map();
  for (const x of R) { const k = keyf(x); if (!g.has(k)) g.set(k, []); g.get(k).push(x); }
  for (const k of [...g.keys()].sort((a, b) => a - b)) { const a = g.get(k);
    console.log('  ' + String(labels ? labels[k] : k).padEnd(16) + ' cycle ' + String(a.length).padStart(4) + ' | bada DD(<=-30) ' + (a.filter(big).length / a.length * 100).toFixed(0).padStart(3) + '% | BSL ' + (a.filter(x => x.k === 'BSL').length / a.length * 100).toFixed(1).padStart(4) + '% | avg $' + (a.reduce((s, x) => s + x.pl, 0) / a.length).toFixed(2)); }
}
const q5 = (v, cuts) => cuts.findIndex(c => v < c) < 0 ? cuts.length : cuts.findIndex(c => v < c);
const qs = arr => { const s = arr.slice().sort((a, b) => a - b); return [0.2, 0.4, 0.6, 0.8].map(p => s[Math.floor(s.length * p)]); };
console.log('kul cycle ' + R.length + ' | bada DD ' + (R.filter(big).length / R.length * 100).toFixed(0) + '% | BSL ' + (R.filter(x => x.k === 'BSL').length / R.length * 100).toFixed(1) + '%');
const cPost = qs(R.map(x => x.postEr)), cPre = qs(R.map(x => x.preEr)), cPreR = qs(R.map(x => x.preR));
tab('BAAD ke 12 ghante ka bazaar (0 = sabse sideways ... 4 = sabse trend)', x => q5(x.postEr, cPost));
tab('PEHLE ke 6 ghante ka bazaar (0 = sideways ... 4 = trend)', x => q5(x.preEr, cPre));
tab('PEHLE ke 6 ghante ki range (0 = shaant ... 4 = sabse tez)', x => q5(x.preR, cPreR));
tab('Palataav (flips) cycle me', x => Math.min(x.fl, 4), ['0', '1', '2', '3', '4+']);
tab('IST ghanta (shuru)', x => Math.floor(x.h / 3) * 3, Object.fromEntries([0, 3, 6, 9, 12, 15, 18, 21].map(h => [h, h + '-' + (h + 3) + ' IST'])));
tab('Din (IST)', x => x.wd, ['Ravi', 'Som', 'Mangal', 'Budh', 'Guru', 'Shukra', 'Shani']);
console.log('\ncuts post ' + cPost.map(v => v.toFixed(2)) + ' | pre ' + cPre.map(v => v.toFixed(2)) + ' | preRange ' + cPreR.map(v => v.toFixed(1)));
