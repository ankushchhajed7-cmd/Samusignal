// User ka naya S6 niyam (5 Dec):
// 1) main BUY @P. $G neeche -> SELL-1 (kabhi akele band nahi).
// 2) SELL-1 se har $G neeche ladder SELL; +armUsd chhoo kar +lockUsd par band (pakka); naya SELL tabhi jab sab SELL profit me;
//    ladder jodi (do ladder SELL milke > +1 phir <= +1) band. Ladder SELL band -> wahi level dobara tab khule jab bhaav upar jaakar phir neeche aaye.
// 3) bhaav anchor BUY + $G -> naya BUY; purane BUY par +$2 lock (wapas +2 par band). Naya BUY ab anchor.
// 4) cycle net (pakka + khule) >= tgt -> sab band. Khule ka jod <= -bsl -> sab band (BSL).
'use strict';
const BASE = { spread: 0.18, G: 3, tick: 0.1, arm: 1.2, lock: 1.0, pairArm: 1.0, buyLock: 2.0, tgt: 2.0, bsl: 60, ladderSL: null, maxHours: 168, upGap: null, trailStep: 0, trailGap: 1.0, u2: false, defFlips: 0, defBreak: null, timeExitH: 0, timeExitUsd: 0, exitFlip: 0, defLock: false, sym: false, swapDay: 0 };
// swapDay = har khule 0.01 lot par roz ka swap kharch $ (BUY aur SELL dono par), cycle ke net me ghatta hai.
// sym (user 6 Dec): BUY taraf bhi SELL jaisa - main BUY pakka (akela band nahi), main + $G, +2G... par BUY seedhi:
// +arm chhoo kar +lock par band, jodi, naya tabhi jab sab BUY profit me; purana 'upar BUY + $2 lock' niyam band.
// defLock = bachaav mode chalu hote hi BUY lot = SELL lot karne wala ek 'taala' trade (k 'Q'), DD wahin ruke.
// exitFlip = n: jis trade se n-va palataav banta, use kholne ki jagah poora cycle band (chhota ghaata pakka).
// v10.94 ke liye (6 Dec): trailStep 0.2 = EA v10.91 trail; u2 = v10.93 (2 SELL khule -> naya BUY 0.02);
// defFlips = bachaav mode (itne palataav ke baad naye trade band jab tak range +defBreak se na toote);
// timeExitH = cycle itne ghante se zyada aur net < 0 aur BUY lot = SELL lot -> net >= -timeExitUsd par sab band.
function runCycle(B, start, d, cfg) {
  const s = cfg.spread, G = cfg.G, UG = cfg.upGap || G, t0 = B.T[start], endT = t0 + cfg.maxHours * 3600;
  // sab bhaav "d disha" me: x = d*(mid - mid0)  (main ke paksh me +)
  const mid0 = B.O[start];
  let P = [{ side: 1, o: 0, k: 'M', lockOn: false }];  // side: +1 = main disha, -1 = ulta (hedge)
  let anchor = P[0], s1 = null, banked = 0, minf = 0, minnet = 0, used = 0, uid = 0, last = 0;
  const lvlState = new Map(); // ladder level k -> 'free' | 'used' | 'need_up'
  const lvlB = new Map(); let pairOnB = null;
  let needLock = false, pairOn = null, lastSide = 0, flips = 0, def = false, rHi = 0, rLo = 0, balSince = null, balMax = 0;
  const DB = cfg.defBreak == null ? G : cfg.defBreak;
  const flipX = side => cfg.exitFlip && lastSide && side !== lastSide && flips + 1 >= cfg.exitFlip;
  const opened = side => { if (lastSide && side !== lastSide) flips++; lastSide = side; if (cfg.defFlips && flips >= cfg.defFlips && !def) { def = true; needLock = cfg.defLock; } };
  const res0 = (kind, bi) => { let tot = 0; for (const q of P) tot += (q.lot || 1) * (q.side * (last - q.o) - s); return { kind, pl: banked + (kind === 'OPEN' ? tot : 0) + (kind !== 'OPEN' ? closeTot : 0), minf, minnet, dur: B.T[Math.min(bi, B.n - 1)] - t0, used, flips, balMax }; };
  const res = (kind, bi) => res0(kind, bi);
  let closeTot = 0, bi = start, lastMid = mid0, rHiD = 0, rLoD = 0;
  for (; bi < B.n; bi++) {
    if (B.T[bi] > endT) break;
    if (cfg.swapDay && bi > start) { let lots = 0; for (const q of P) lots += (q.lot || 1); banked -= lots * cfg.swapDay * (B.T[bi] - B.T[bi - 1]) / 86400; }
    const o = B.O[bi], h = B.H[bi], l = B.L[bi], c = B.C[bi], path = c >= o ? [o, l, h, c] : [o, h, l, c];
    for (let pi = 0; pi < 4; pi++) {
      const base = lastMid, dist = path[pi] - base, steps = Math.max(1, Math.floor(Math.abs(dist) / cfg.tick));
      for (let k = 1; k <= steps; k++) {
        const mid = base + dist * k / steps, x = d * (mid - mid0); last = x;
        const pl = q => (q.lot || 1) * (q.side * (x - q.o) - s);
        let tot = 0; for (const q of P) tot += pl(q);
        if (tot < minf) minf = tot;
        const net = banked + tot; if (net < minnet) minnet = net;
        if (net >= cfg.tgt) { closeTot = tot; return res('TGT', bi); }
        if (cfg.bsl && tot <= -cfg.bsl) { closeTot = tot; return res('BSL', bi); }
        if (needLock) { needLock = false; let bl = 0, sl = 0; for (const q of P) { if (q.side === 1) bl += (q.lot || 1); else sl += (q.lot || 1); }
          if (bl !== sl) { P.push({ side: bl > sl ? -1 : 1, o: x, k: 'Q', lot: Math.abs(bl - sl), id: ++uid }); used++; } }
        if (x > rHi) rHi = x; if (x < rLo) rLo = x;
        if (def && (x > rHi - 1e-9 && x >= rHiD + DB || x <= rLoD - DB)) { def = false; flips = 0; }
        if (!def) { rHiD = rHi; rLoD = rLo; }
        { let bl = 0, sl = 0; for (const q of P) { if (q.side === 1) bl += (q.lot || 1); else sl += (q.lot || 1); }
          if (bl === sl && net < 0) { if (balSince == null) balSince = B.T[bi]; const h = (B.T[bi] - balSince) / 3600; if (h > balMax) balMax = h;
            if (cfg.timeExitH && h >= cfg.timeExitH && net >= -cfg.timeExitUsd) { closeTot = tot; return res('TEX', bi); } }
          else balSince = null; }
        // ---- BUY lock (+2) ----
        for (let i = P.length - 1; i >= 0; i--) { const q = P[i]; if (q.side !== 1 || !q.lockOn) continue; const f = q.lot || 1, v = pl(q);
          if (!cfg.trailStep) { if (v <= cfg.buyLock * f) { banked += v; P.splice(i, 1); } continue; }
          if (!q.bArm) { if (v > cfg.buyLock * f) { q.bArm = true; q.bPk = v; } continue; }
          if (v > q.bPk) q.bPk = v;
          let t = q.bPk / f - cfg.trailGap; t = Math.floor(t / cfg.trailStep + 1e-6) * cfg.trailStep;
          if (v <= Math.max(cfg.buyLock, t) * f) { banked += v; P.splice(i, 1); } }
        // ---- ladder SELL ----
        const lad = P.filter(q => q.k === 'L');
        for (const q of lad) { const v = pl(q); if (v > q.peak) q.peak = v; if (v >= cfg.arm) q.armed = true; }
        if (cfg.ladderSL) for (const q of lad) if (pl(q) <= -cfg.ladderSL) { banked += pl(q); P.splice(P.indexOf(q), 1); lvlState.set(q.n, 'need_up'); }
        const L2 = P.filter(q => q.k === 'L').sort((a, b) => b.o - a.o); // gehra (x chhota) aakhir me
        if (L2.length) {
          const b = L2[L2.length - 1], vb = pl(b);
          if (b.armed && vb <= cfg.lock) { banked += vb; P.splice(P.indexOf(b), 1); lvlState.set(b.n, 'need_up'); }
          else if (!b.armed && L2.length >= 2) {
            const a = L2[L2.length - 2], cb = pl(a) + vb;
            if (cb > cfg.pairArm) pairOn = b.id;
            if (pairOn === b.id && cb <= cfg.lock) { banked += cb; P.splice(P.indexOf(b), 1); P.splice(P.indexOf(a), 1); lvlState.set(b.n, 'need_up'); lvlState.set(a.n, 'need_up'); pairOn = null; }
          }
        }
        // ---- sym: BUY seedhi (SELL seedhi ka ulta) ----
        if (cfg.sym) {
          const LB = P.filter(q => q.k === 'LB');
          for (const q of LB) { const v = pl(q); if (v >= cfg.arm) q.armed = true; }
          const L3 = LB.slice().sort((a, b) => a.o - b.o);   // sabse upar wala aakhir me
          if (L3.length) {
            const b = L3[L3.length - 1], vb = pl(b);
            if (b.armed && vb <= cfg.lock) { banked += vb; P.splice(P.indexOf(b), 1); lvlB.set(b.n, 'need_dn'); }
            else if (!b.armed && L3.length >= 2) {
              const a = L3[L3.length - 2], cb = pl(a) + vb;
              if (cb > cfg.pairArm) pairOnB = b.id;
              if (pairOnB === b.id && cb <= cfg.lock) { banked += cb; P.splice(P.indexOf(b), 1); P.splice(P.indexOf(a), 1); lvlB.set(b.n, 'need_dn'); lvlB.set(a.n, 'need_dn'); pairOnB = null; }
            }
          }
          if (s1) {
            const mo = P[0] && P[0].k === 'M' ? P[0].o : 0;
            for (const [n, st] of lvlB) if (st === 'need_dn' && x < mo + n * G) lvlB.set(n, 'free');
            const n = Math.floor((x - mo) / G);
            if (n >= 1 && !P.some(q => q.k === 'LB' && q.n === n) && (lvlB.get(n) || 'free') === 'free' && x >= mo + n * G
                && P.filter(q => q.side === 1).every(q => pl(q) >= 0)) { P.push({ side: 1, o: x, k: 'LB', n, id: ++uid, armed: false }); lvlB.set(n, 'used'); used++; opened(1); }
          }
        }
        // ---- SELL-1 ----
        if (!s1 && x <= anchor.o - G && flipX(-1)) { closeTot = tot; return res('FLX', bi); }
        if (!s1 && x <= anchor.o - G) { s1 = { side: -1, o: x, k: 'S1', id: ++uid }; P.push(s1); used++; opened(-1); }
        // ---- ladder SELL kholo ----
        if (s1) {
          for (const [n, st] of lvlState) if (st === 'need_up' && x > s1.o - n * G) lvlState.set(n, 'free');
          const n = Math.floor((s1.o - x) / G);
          if (!def && n >= 1 && flipX(-1) && !P.some(q => q.k === 'L' && q.n === n) && (lvlState.get(n) || 'free') === 'free' && x <= s1.o - n * G
              && P.filter(q => q.side === -1).every(q => pl(q) >= 0)) { closeTot = tot; return res('FLX', bi); }
          if (!def && n >= 1 && !P.some(q => q.k === 'L' && q.n === n) && (lvlState.get(n) || 'free') === 'free' && x <= s1.o - n * G
              && P.filter(q => q.side === -1).every(q => pl(q) >= 0)) {
            P.push({ side: -1, o: x, k: 'L', n, id: ++uid, armed: false, peak: -s }); lvlState.set(n, 'used'); used++; opened(-1);
          }
        }
        // ---- upar: anchor + UG -> naya BUY, purane par +2 lock ----
        if (!cfg.sym && !def && s1 && P.includes(anchor) && x >= anchor.o + UG && flipX(1)) { closeTot = tot; return res('FLX', bi); }
        if (!cfg.sym && !def && s1 && P.includes(anchor) && x >= anchor.o + UG) {
          anchor.lockOn = true; const nb = { side: 1, o: x, k: 'B', lockOn: false, id: ++uid, lot: cfg.lotMatch ? Math.max(1, P.filter(q => q.side === -1).length) : cfg.u2 ? (P.filter(q => q.side === -1).length >= 2 ? 2 : 1) : 1 }; P.push(nb); anchor = nb; used++; opened(1);
        } else if (!cfg.sym && s1 && !P.includes(anchor)) {
          // anchor band ho chuka (lock) -> sabse naya BUY anchor
          const bs = P.filter(q => q.side === 1); if (bs.length) anchor = bs[bs.length - 1];
        }
      }
      lastMid = path[pi];
    }
  }
  return res('OPEN', bi);
}
function chain(B, cfg, from, to, dirMode, offsetMin) {
  const out = []; let i = from + (offsetMin || 0), flip = 1;
  while (i < to) {
    const d = dirMode === 'alt' ? flip : dirMode;
    const r = runCycle(B, i, d, Object.assign({}, cfg, { maxHours: 1e9 })); r.t = B.T[i]; out.push(r);
    let j = i + 1; const tEnd = B.T[i] + r.dur; while (j < B.n && B.T[j] <= tEnd) j++;
    i = j + 5; flip = -flip; if (r.kind === 'OPEN') break;
  }
  return out;
}
module.exports = { BASE, runCycle, chain };
