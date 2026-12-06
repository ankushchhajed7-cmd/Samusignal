// User ka naya S6 niyam (5 Dec):
// 1) main BUY @P. $G neeche -> SELL-1 (kabhi akele band nahi).
// 2) SELL-1 se har $G neeche ladder SELL; +armUsd chhoo kar +lockUsd par band (pakka); naya SELL tabhi jab sab SELL profit me;
//    ladder jodi (do ladder SELL milke > +1 phir <= +1) band. Ladder SELL band -> wahi level dobara tab khule jab bhaav upar jaakar phir neeche aaye.
// 3) bhaav anchor BUY + $G -> naya BUY; purane BUY par +$2 lock (wapas +2 par band). Naya BUY ab anchor.
// 4) cycle net (pakka + khule) >= tgt -> sab band. Khule ka jod <= -bsl -> sab band (BSL).
'use strict';
const BASE = { spread: 0.18, G: 3, tick: 0.1, arm: 1.2, lock: 1.0, pairArm: 1.0, buyLock: 2.0, tgt: 2.0, bsl: 60, ladderSL: null, maxHours: 168, upGap: null };
function runCycle(B, start, d, cfg) {
  const s = cfg.spread, G = cfg.G, UG = cfg.upGap || G, t0 = B.T[start], endT = t0 + cfg.maxHours * 3600;
  // sab bhaav "d disha" me: x = d*(mid - mid0)  (main ke paksh me +)
  const mid0 = B.O[start];
  let P = [{ side: 1, o: 0, k: 'M', lockOn: false }];  // side: +1 = main disha, -1 = ulta (hedge)
  let anchor = P[0], s1 = null, banked = 0, minf = 0, minnet = 0, used = 0, uid = 0, last = 0;
  const lvlState = new Map(); // ladder level k -> 'free' | 'used' | 'need_up'
  let pairOn = null;
  const res = (kind, bi) => { let tot = 0; for (const q of P) tot += (q.lot || 1) * (q.side * (last - q.o) - s); return { kind, pl: banked + (kind === 'OPEN' ? tot : 0) + (kind !== 'OPEN' ? closeTot : 0), minf, minnet, dur: B.T[Math.min(bi, B.n - 1)] - t0, used }; };
  let closeTot = 0, bi = start, lastMid = mid0;
  for (; bi < B.n; bi++) {
    if (B.T[bi] > endT) break;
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
        // ---- BUY lock (+2) ----
        for (let i = P.length - 1; i >= 0; i--) { const q = P[i]; if (q.side === 1 && q.lockOn && pl(q) <= cfg.buyLock * (q.lot || 1)) { banked += pl(q); P.splice(i, 1); } }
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
        // ---- SELL-1 ----
        if (!s1 && x <= anchor.o - G) { s1 = { side: -1, o: x, k: 'S1', id: ++uid }; P.push(s1); used++; }
        // ---- ladder SELL kholo ----
        if (s1) {
          for (const [n, st] of lvlState) if (st === 'need_up' && x > s1.o - n * G) lvlState.set(n, 'free');
          const n = Math.floor((s1.o - x) / G);
          if (n >= 1 && !P.some(q => q.k === 'L' && q.n === n) && (lvlState.get(n) || 'free') === 'free' && x <= s1.o - n * G
              && P.filter(q => q.side === -1).every(q => pl(q) >= 0)) {
            P.push({ side: -1, o: x, k: 'L', n, id: ++uid, armed: false, peak: -s }); lvlState.set(n, 'used'); used++;
          }
        }
        // ---- upar: anchor + UG -> naya BUY, purane par +2 lock ----
        if (s1 && P.includes(anchor) && x >= anchor.o + UG) {
          anchor.lockOn = true; const nb = { side: 1, o: x, k: 'B', lockOn: false, id: ++uid, lot: cfg.lotMatch ? Math.max(1, P.filter(q => q.side === -1).length) : 1 }; P.push(nb); anchor = nb; used++;
        } else if (s1 && !P.includes(anchor)) {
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
