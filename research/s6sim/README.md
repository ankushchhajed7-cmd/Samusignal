# S6 simulator (JS) — PERSONAL FX Strategy 6 backtest

Data: `btc_1m.csv.gz` = Binance BTCUSDT 1m, 1 Apr – 3 Dec 2026 (public data). `dec4_5m.txt` = Twelve Data 30-min bars of 4 Dec.
Units: BTC price x 0.01 = "point"; 0.01 lot = $1 per point; spread 0.18 (≈ $18 BTC).

| File | Kya |
|---|---|
| `s6.js` | v10.8 niyam (hedge ladder, lock 1.2→1, jodi / tikdi, b2, net trail, BSL 60). `runCycle(B, i, dir, cfg)`, `chain(...)`, `load(path, mult)` |
| `s6u.js` | User ka niyam (v10.9): pehla SELL pakka, ladder SELL, upar +$3 naya BUY + pichhle par $2 lock (trail $0.20 kadam **nahi** — EA me v10.91 me hai), fixed +$2, BSL 60. `lotMatch` = 0.02 wala option |
| `run_u.js` | Engines ki tulna: `node run_u.js vu1.js` (variants file) — chain net / DD / BSL / cycles, spread 0.18 + 0.25 |
| `val2.js` | Alag-alag cycle stats (v10.8 engine) |
| `kal.js` | 3 Dec BUY @54906 ka replay: `node kal.js <UTC hour> <minute>` |
| `t_u2.js` | User niyam par chhota synthetic test |

Pichhle nateeje (S6_HANDOVER.md sec 24): user niyam chain net +65 (0.02 ke saath −96) vs v10.8 975; DD 186/310 vs 98/121.
