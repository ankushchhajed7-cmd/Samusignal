// PERSONAL FX Strategy 6 (v10.8 niyam) — research/s6_bt2.py ka JS port (V104 raasta) + naye DD niyam
// Points = "gold jaisa point": BTC bhaav x 0.01 (0.01 lot = $1 per point). Depth D = main ke khilaaf points.
'use strict';
const fs = require('fs'), zlib = require('zlib');

function load(file, scale) {
  const txt = zlib.gunzipSync(fs.readFileSync(file)).toString().trim().split('\n');
  const T = new Float64Array(txt.length), O = new Float64Array(txt.length), H = new Float64Array(txt.length), L = new Float64Array(txt.length), C = new Float64Array(txt.length);
  txt.forEach((r, i) => { const a = r.split(','); T[i] = +a[0]; O[i] = a[1] * scale; H[i] = a[2] * scale; L[i] = a[3] * scale; C[i] = a[4] * scale; });
  return { T, O, H, L, C, n: txt.length };
}

const BASE = {
  spread: 0.18, gap: 3.0, tick: 0.1, space: 1.5, pairfill: 1.0, arm: 1.2, lock: 1.0, pairArm: 1.0, trail: null,
  mainlot: 1.0, b2: true, triple: true, allprofit: 0.0, ntrail: [2.0, 0.5, 1.5], bsl: 60, maxHours: 168,
  // naye niyam (default off)
  offset: null,      // {tgt, minH, after}: pakka + main (+b2) >= tgt -> main (aur b2) band; baaki hedge chalte
  offEnd: 0.5,       // main band hone ke baad: pakka + khule >= offEnd -> sab band
  offStop: true,     // main band ke baad naye pending band
  hlot: null,        // {loss, mult}: main ka ghata >= loss -> naya hedge mult guna lot
  keepMom: null,     // N: pichhle N min me bhaav hedge ki disha me -> sabse gehra lock band nahi (trend chalne do)
  decay: null,       // {hours, tgt}: cycle itne ghante purana -> pakka + khule >= tgt par band
  rec: null,         // {dd, tgt}: net kabhi <= -dd hua -> net >= tgt par band
  trim: null,        // pakka >= trim -> sabse ghate wala hedge kaato (agar ghata <= pakka x 0.5)
  bslAlways: false,  // BSL tab bhi jab koi hedge nahi (sirf main)
  mainCut: null,
  bank: null,        // {b, tgt}: pakka >= b aur net >= tgt -> band
  netSL: null,       // net (pakka + khule) <= -netSL -> band     // {k}: main ka ghata >= pakka + k -> sab band (pakke se zyada ghata na hone do)
};

function runCycle(B, start, d, cfg) {
  const s = cfg.spread, G = cfg.gap, lv = n => n * G;
  const mid0 = B.O[start], endT = B.T[start] + cfg.maxHours * 3600, t0 = B.T[start];
  let Hs = [], RS = new Map(), R = new Map(), banked = 0, pairId = null, tripId = null, minf = 0, minnet = 0, used = 0, uid = 0;
  let b2 = null, b2used = false, peaknet = null, prevD = s, lastMid = mid0, mainOn = true, mainClosedAt = 0, everNeg = 0;
  const setR = (h, D) => { if (D > lv(h.n)) R.set(h.n, Math.min(D, lv(h.n) + 0.5 * G)); };
  const res = (kind, pl, bi) => ({ kind, pl, minf, minnet, dur: B.T[Math.min(bi, B.n - 1)] - t0, used, mainCut: !mainOn });
  let bi = start;
  for (; bi < B.n; bi++) {
    if (B.T[bi] > endT) break;
    const o = B.O[bi], h = B.H[bi], l = B.L[bi], c = B.C[bi];
    const path = c >= o ? [o, l, h, c] : [o, h, l, c];
    let keep = false;
    if (cfg.keepMom && bi - 1 - cfg.keepMom >= 0) keep = d * (B.C[bi - 1] - B.C[bi - 1 - cfg.keepMom]) < 0;
    for (let pi = 0; pi < 4; pi++) {
      const target = path[pi], base = lastMid, dist = target - base;
      const steps = Math.max(1, Math.floor(Math.abs(dist) / cfg.tick));
      for (let k = 1; k <= steps; k++) {
        const mid = base + dist * k / steps;
        const D = s - d * (mid - mid0);
        Hs.sort((a, b) => a.o - b.o);
        const hpl = Hs.map(x => (D - x.o - s) * x.lot);
        const mainPL = mainOn ? -cfg.mainlot * D : 0;
        const had = Hs.length > 0 || used > 0;
        const b2T = s + (cfg.b2Off || 0);
        if (cfg.b2 && mainOn && b2 === null && !b2used && had && prevD > b2T && D <= b2T) { b2 = D; b2used = true; }
        const b2PL = b2 !== null ? (b2 - D - s) : 0;
        let sumH = 0; for (const p of hpl) sumH += p;
        const tot = mainPL + sumH + b2PL;
        if (tot < minf) minf = tot;
        const net = banked + tot;
        if (net < minnet) minnet = net;
        const dur = B.T[bi] - t0;
        // ---- band niyam ----
        if (cfg.rec && minnet <= -cfg.rec.dd && net >= cfg.rec.tgt) return res('REC', net, bi);
        if (cfg.ntrail) {
          peaknet = peaknet === null ? net : Math.max(peaknet, net);
          if (peaknet >= cfg.ntrail[0] && net <= Math.max(peaknet - cfg.ntrail[1], cfg.ntrail[2])) return res('TRAIL', net, bi);
        }
        if (cfg.decay && dur >= cfg.decay.hours * 3600 && net >= cfg.decay.tgt) return res('DECAY', net, bi);
        if (cfg.bank && banked >= cfg.bank.b && net >= cfg.bank.tgt) return res('BANK', net, bi);
        if (cfg.netSL && net <= -cfg.netSL) return res('NSL', net, bi);
        if (!mainOn && net >= cfg.offEnd) return res('OFFEND', net, bi);
        if (cfg.mainCut && mainOn && Hs.length && -mainPL >= banked + cfg.mainCut.k) return res('MCUT', net, bi);
        if ((Hs.length || cfg.bslAlways || !mainOn) && cfg.bsl && tot <= -cfg.bsl) return res('BSL', net, bi);
        if (!mainOn && !Hs.length) return res('OFFEND', net, bi);
        // pakke se main kaato
        if (cfg.offset && mainOn && mainPL < 0 && Hs.length >= (cfg.offset.minH || 1) && banked + mainPL + b2PL >= cfg.offset.tgt
            && (!cfg.offset.after || dur >= cfg.offset.after * 3600)) {
          banked += mainPL + b2PL; mainOn = false; b2 = null; mainClosedAt = dur; peaknet = null;
          prevD = D; continue;
        }
        if (cfg.trim && banked >= cfg.trim && Hs.length >= 2) {
          let wi = 0; for (let i = 1; i < Hs.length; i++) if (hpl[i] < hpl[wi]) wi = i;
          if (hpl[wi] < 0 && -hpl[wi] <= banked * 0.5) { banked += hpl[wi]; const w = Hs.splice(wi, 1)[0]; hpl.splice(wi, 1); setR(w, D); }
        }
        // hedge SL: ulta gaya hedge kaato (sirf jab khule hedge <= hSLmax)
        if (cfg.hSL && Hs.length && Hs.length <= (cfg.hSLmax || 99)) {
          for (let i = Hs.length - 1; i >= 0; i--) if (hpl[i] / Hs[i].lot <= -cfg.hSL) { if (cfg.hSLre) RS.set(Hs[i].n, lv(Hs[i].n) + cfg.hSLre); banked += hpl[i]; Hs.splice(i, 1); hpl.splice(i, 1); pairId = null; tripId = null; }
        }
        // ---- locks (sabse gehra pehle) ----
        for (let i = 0; i < Hs.length; i++) {
          const x = Hs[i], p = hpl[i] / x.lot;     // per 0.01
          if (p > x.peak) x.peak = p;
          if (!x.armed && (cfg.trail !== null ? p >= cfg.arm : p > cfg.arm)) x.armed = true;
        }
        let closed = false;
        if (Hs.length) {
          const b = Hs[Hs.length - 1], pb = hpl[hpl.length - 1], pbu = pb / b.lot;
          const floor = cfg.trail === null ? cfg.lock : Math.max(cfg.lock, b.peak - cfg.trail);
          if (b.armed) {
            if (pbu <= floor && !keep && !(cfg.keepFirst && b.n === 1)) { banked += pb; Hs.pop(); setR(b, D); closed = true; }
          } else if (Hs.length >= 2) {
            const a = Hs[Hs.length - 2], cb = hpl[hpl.length - 2] + pb;
            if (cb > cfg.pairArm) pairId = b.id;
            if (pairId === b.id && cb <= cfg.lock && !(cfg.keepFirst && a.n === 1)) { banked += cb; Hs.pop(); Hs.pop(); setR(b, D); setR(a, D); pairId = null; closed = true; }
            else if (cfg.triple && Hs.length >= 3 && pairId !== b.id) {
              const z = Hs[Hs.length - 3], c3 = hpl[hpl.length - 3] + cb;
              if (c3 > cfg.pairArm) tripId = b.id;
              if (tripId === b.id && c3 <= cfg.lock && !(cfg.keepFirst && z.n === 1)) { banked += c3; Hs.pop(); Hs.pop(); Hs.pop(); setR(b, D); setR(a, D); setR(z, D); tripId = null; closed = true; }
            }
          }
        }
        for (const n of [...R.keys()]) if (D < lv(n)) R.delete(n);
        // ---- pending (STOP) ----
        if (!closed && D > prevD && !(cfg.offStop && !mainOn)) {
          const occ = new Set(Hs.map(x => x.n)), nmax = Math.floor(D / G) + 2;
          for (let n = 1; n <= nmax; n++) {
            if (occ.has(n)) continue;
            const trig = RS.has(n) ? RS.get(n) : R.has(n) ? R.get(n) : lv(n);
            if (!(prevD < trig && trig <= D)) continue;
            if (cfg.space && Hs.some(x => Math.abs(x.o - trig) < cfg.space)) continue;
            if (cfg.allprofit !== null && Hs.some(x => (D - x.o - s) < cfg.allprofit)) continue;
            let deep = null; for (const x of Hs) if (deep === null || x.o > deep) deep = x.o;
            let lot = 1;
            if (cfg.hlot && mainOn && -mainPL >= cfg.hlot.loss) lot = cfg.hlot.mult;
            uid++; used++;
            Hs.push({ n, o: trig, armed: false, peak: -s, id: uid, lot }); occ.add(n); R.delete(n); RS.delete(n);
            if (cfg.pairfill !== null && deep !== null && trig > deep && (trig - deep) - 2 * s > cfg.pairfill) pairId = uid;
          }
        }
        prevD = D;
      }
      lastMid = target;
    }
  }
  const D = s - d * (lastMid - mid0);
  let tot = (mainOn ? -cfg.mainlot * D : 0) + (b2 !== null ? b2 - D - s : 0);
  for (const x of Hs) tot += (D - x.o - s) * x.lot;
  return res('OPEN', banked + tot, bi);
}

// cycles ek ke baad ek (user jaisa: pichhla band -> agla main), har START-samay se
function chain(B, cfg, from, to, dirMode, offsetMin) {
  const out = []; let i = from + (offsetMin || 0), dirFlip = 1;
  while (i < to) {
    const d = dirMode === 'alt' ? dirFlip : dirMode;
    const r = runCycle(B, i, d, Object.assign({}, cfg, { maxHours: 1e9 }));
    r.t = B.T[i]; r.d = d; out.push(r);
    let j = i + 1; const tEnd = B.T[i] + r.dur;
    while (j < B.n && B.T[j] <= tEnd) j++;
    i = j + 5; dirFlip = -dirFlip;
    if (r.kind === 'OPEN') break;
  }
  return out;
}

module.exports = { load, BASE, runCycle, chain };
