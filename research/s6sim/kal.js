// 3-4 Dec: BUY @54906 (3 Dec 16:03 UTC) — purana EA v10.8 vs user ka naya niyam, asli bhaav par
'use strict';
const fs = require('fs'), zlib = require('zlib'), S = require('./s6.js'), U = require('./s6u.js');
const rows = zlib.gunzipSync(fs.readFileSync(__dirname + '/btc_1m.csv.gz')).toString().trim().split('\n').map(r => r.split(',').map(Number));
const t0 = Date.UTC(2026, 11, 3, +process.argv[2], +process.argv[3]) / 1000;
const bars = rows.filter(r => r[0] >= t0);
const tw = fs.readFileSync(__dirname + '/dec4_5m.txt', 'utf8').trim().split('\n').slice(1).map(l => l.split(';')).map(a => [Date.parse(a[0].replace(' ', 'T') + 'Z') / 1000, +a[1], +a[2], +a[3], +a[4]]).sort((a, b) => a[0] - b[0]);
for (const b of tw) if (b[0] > bars[bars.length - 1][0]) bars.push(b);
const n = bars.length, B = { T: new Float64Array(n), O: new Float64Array(n), H: new Float64Array(n), L: new Float64Array(n), C: new Float64Array(n), n };
bars.forEach((b, i) => { B.T[i] = b[0]; B.O[i] = b[1] / 100; B.H[i] = b[2] / 100; B.L[i] = b[3] / 100; B.C[i] = b[4] / 100; });
B.O[0] = 549.0646;
const show = (nm, r) => console.log(nm.padEnd(34), r.kind, 'P/L $' + r.pl.toFixed(2), '| sabse bura floating $' + r.minf.toFixed(1), '| band', new Date((t0 + r.dur) * 1000).toISOString().slice(0, 16), 'UTC | trades', r.used);
show('Purana EA v10.8', S.runCycle(B, 0, 1, Object.assign({}, S.BASE, { maxHours: 1e9 })));
show('Aapka naya niyam (0.02 ke bina)', U.runCycle(B, 0, 1, Object.assign({}, U.BASE, { maxHours: 1e9, lotMatch: false })));
show('Naya niyam, BSL band (sirf dekhne)', U.runCycle(B, 0, 1, Object.assign({}, U.BASE, { maxHours: 1e9, lotMatch: false, bsl: 1e9 })));
