// 6 Dec gehri jaanch: asli spread, swap, har mahine ka nateeja, 6 alag chain (BUY / SELL / baari-baari x 2 shuruaat)
const S = require('./s6.js'), U = require('./s6u.js'), B = S.load(__dirname + '/btc_1m.csv.gz', 0.01);
const V = { 'v10.94 ABHI': { trailStep: 0.2, u2: true }, 'NAYA dono taraf seedhi': { trailStep: 0.2, sym: true } };
const mon = t => new Date(t * 1000).toISOString().slice(0, 7);
const med = a => a.slice().sort((x, y) => x - y)[Math.floor(a.length / 2)];
const CASES = process.argv[2] ? JSON.parse(process.argv[2]) : [[0.064, 0], [0.064, 0.15], [0.12, 0.15], [0.12, 0.3]];
for (const [sp, sw] of CASES) {
  console.log(`\n=== spread $${(sp * 100).toFixed(1)} BTC | swap $${sw}/din har 0.01 ===`);
  for (const [name, c] of Object.entries(V)) {
    const cfg = Object.assign({}, U.BASE, c, { spread: sp, swapDay: sw });
    const res = [], M = {};
    for (const [mode, off] of [[1, 0], [1, 7000], [-1, 0], [-1, 7000], ['alt', 0], ['alt', 7000]]) {
      const L = U.chain(B, cfg, 0, B.n - 1, mode, off);
      let cum = 0, peak = 0, dd = 0, bsl = 0, lng = 0;
      for (const r of L) {
        const e = cum + Math.min(0, r.minnet); if (peak - e > dd) dd = peak - e;
        cum += r.pl; if (cum > peak) peak = cum; if (r.kind === 'BSL') bsl++; if (r.dur > lng) lng = r.dur;
        const m = mon(r.t + r.dur); (M[m] = M[m] || []).push(r.pl);
      }
      res.push({ cum, dd, bsl, lng: lng / 86400 });
    }
    const months = Object.keys(M).sort(), mp = months.map(m => M[m].reduce((a, b) => a + b, 0) / 6);
    console.log(`${name.padEnd(24)} kamai med ${med(res.map(r => r.cum)).toFixed(0)} (sabse kam ${Math.min(...res.map(r => r.cum)).toFixed(0)}) | DD med ${med(res.map(r => r.dd)).toFixed(0)} max ${Math.max(...res.map(r => r.dd)).toFixed(0)} | Basket SL ${(res.reduce((a, r) => a + r.bsl, 0) / 6).toFixed(0)} | sabse lamba cycle ${Math.max(...res.map(r => r.lng)).toFixed(0)} din`);
    console.log('   mahina: ' + months.map((m, i) => m.slice(5) + ' ' + (mp[i] >= 0 ? '+' : '') + mp[i].toFixed(0)).join(' | ') + `  -> ghaate ke mahine ${mp.filter(x => x < 0).length}/${months.length}`);
  }
}
