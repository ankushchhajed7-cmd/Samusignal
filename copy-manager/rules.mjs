/* SAMUSIGNAL AI — Copy Manager ke niyam (pure functions, test hote hain)
   SAMUCOPY_RULES_OK */
import crypto from 'node:crypto';

export const ROOT_FOLDER = 'SamuCopy2';
export const EA = {M: 'SamuSignal CopyTrade Reader v1.03', S: 'SamuSignal CopyTrade Executor v1.08'};
export const folderOf = (role, login) => (role === 'M' ? 'm_' : 's_') + login;

/* chaabi ki pehchaan — app (copyrules.js) me bhi bilkul yahi */
export function fingerprint(n){
  const h = crypto.createHash('sha256').update(String(n), 'utf8').digest('hex').slice(0, 16).toUpperCase();
  return h.match(/.{4}/g).join('-');
}

const num = (v, d, lo, hi) => { const x = Number(v); if(!isFinite(x)) return d; return Math.min(hi, Math.max(lo, x)) };
const str = (v, max = 200) => String(v == null ? '' : v).replace(/[\r\n"\\]/g, '').trim().slice(0, max);
const LOT = ['SAME', 'MULT', 'FIXED', 'RATIO'];
const SYM = ['ALL', 'ALLOW', 'BLOCK'];

export function normCfg(c = {}){
  return {
    lotMode: LOT.includes(String(c.lotMode).toUpperCase()) ? String(c.lotMode).toUpperCase() : 'SAME',
    mult: num(c.mult, 1, 0.01, 100), fixLot: num(c.fixLot, 0.01, 0.01, 100), maxLot: num(c.maxLot, 1, 0.01, 1000),
    reverse: c.reverse === true, sltp: c.sltp !== false, copyOld: c.copyOld === true, copyPend: c.copyPend !== false,
    maxDev: num(c.maxDev, 0, 0, 1e6), maxPos: Math.round(num(c.maxPos, 50, 1, 500)),
    ddUsd: num(c.ddUsd, 0, 0, 1e9), ddClose: c.ddClose === true,
    symMap: str(c.symMap, 500), suffix: str(c.suffix, 20),
    symMode: SYM.includes(String(c.symMode).toUpperCase()) ? String(c.symMode).toUpperCase() : 'ALL',
    symList: str(c.symList, 500)
  };
}

/* app ke /copy2/acc se: kaun se terminal chalne chahiye */
export function desired(acc){
  const out = {};
  for(const [k, v] of Object.entries(acc || {})){
    if(!v || typeof v !== 'object') continue;
    const login = String(v.login || k).trim();
    if(!/^\d{1,15}$/.test(login) || login !== k) continue;
    const role = v.role === 'M' ? 'M' : v.role === 'S' ? 'S' : '';
    const server = str(v.server, 120);
    const enc = String(v.enc || '').trim();
    if(!role || !server || !enc) continue;
    out[login] = {login, role, server, enc, on: v.on !== false, name: str(v.name, 40),
      master: role === 'S' ? String(v.master || '').trim() : '', chartSym: str(v.chartSym, 30),
      cfg: role === 'S' ? normCfg(v.cfg) : {}, cmd: str(v.cmd, 20).toUpperCase(), cmdId: Math.max(0, Math.floor(Number(v.cmdId) || 0))};
  }
  // v1.06: chart symbol ki list (pehla na chale to agla) — apna, master ka, phir aam naam.
  // Master badalne se slave restart NAHI hota (sig me sirf apna chartSym).
  for(const a of Object.values(out)){
    const sf0 = a.role === 'S' ? (a.cfg.suffix || '') : '';
    const sf = /^[._a-z0-9+#-]{1,4}$/i.test(sf0) ? sf0 : '';   // v1.07: galti se 'XAUUSDm' jaisa pura naam ho to chart me mat jodo
    const mc = a.role === 'S' && out[a.master] ? out[a.master].chartSym : '';
    a.chartCands = [...new Set([a.chartSym, mc, sf && 'XAUUSD' + sf, sf && 'EURUSD' + sf, 'XAUUSDm', 'XAUUSD', 'EURUSDm', 'EURUSD', 'GOLD', 'XAUUSD.', 'EURUSD.'].filter(Boolean))];
  }
  return out;
}

/* v1.05: naye MT5 ke apne log se login / EA na chalne ki asli wajah */
export function logDiag(lines, role){
  const t = (lines || []).join('\n').toLowerCase();
  const pw = role === 'M' ? 'INVESTOR ya MAIN password' : 'MAIN (trading) password';
  if(/authorization .*failed|invalid account|invalid password|account disabled/.test(t)) return {why: 'AUTH', txt: 'Broker ne login mana kiya — login number / ' + pw + ' galat. Edit karke dobara daalo'};
  if(/no connection|connection to .* lost|cannot connect|server not found|common error/.test(t)) return {why: 'NOCONN', txt: 'Broker server se connection nahi — Server ka naam jaancho (jaise Exness-MT5Trial6)'};
  if(/symbol .*not found|unknown symbol|cannot open .*chart|chart .*not/.test(t)) return {why: 'CHART', txt: 'Chart nahi khula — agla chart symbol aazma rahe hain (ya Advanced me sahi naam daalo)'};
  if(/(cannot load|loading failed|load failed|initialization failed|removed)/.test(t)) return {why: 'EA', txt: 'EA nahi chala — MT5 log dekho (app me "और")'};
  if(/authorized on/.test(t)) return {why: 'OKLOGIN', txt: 'Login ho gaya, par EA ki report nahi aa rahi — Chart symbol / Algo Trading jaancho'};
  return null;
}

export function sig(a){
  return crypto.createHash('sha1').update([a.role, a.server, a.enc, a.chartSym || ''].join('|')).digest('hex').slice(0, 16);
}
export const chartSymOf = (a, i = 0) => { const c = a.chartCands && a.chartCands.length ? a.chartCands : [a.chartSym || ('EURUSD' + (a.role === 'S' ? (a.cfg && a.cfg.suffix || '') : ''))]; return c[Math.abs(i) % c.length] };

/* EA ke inputs (.set) */
export function setFile(a){
  if(a.role === 'M')
    return ['InpFolder=' + ROOT_FOLDER + '\\' + folderOf('M', a.login), 'InpIntervalMs=200', 'InpRecorder=false', 'InpDumpHistory=false', ''].join('\n');
  return ['InpUseAppConfig=true', 'InpFolder=' + ROOT_FOLDER + '\\' + folderOf('S', a.login), 'InpMasterDir=' + ROOT_FOLDER, ''].join('\n');
}

/* MT5 start config (password isi me — 90 sec baad file mita di jaati hai) */
export function startIni(a, pw, chart){
  if(/[\r\n]/.test(pw)) throw new Error('password me nayi line');
  return ['[Common]', 'Login=' + a.login, 'Password=' + pw, 'Server=' + a.server, 'ProxyEnable=0', 'NewsEnable=0', 'CertInstall=0',
    '[Experts]', 'AllowLiveTrading=1', 'AllowDllImport=0', 'Enabled=1', 'Account=0', 'Profile=0',
    '[Charts]', 'ProfileLast=SamuCopy', 'MaxBars=5000',          // v1.08 halka: apna khaali profile (purane 4 chart nahi), kam bars
    '[StartUp]', 'Expert=SamuCopy2\\' + EA[a.role], 'ExpertParameters=samucopy2.set', 'Symbol=' + (chart || chartSymOf(a)), 'Period=H1', ''].join('\n');
}

/* Executor ka config.json (Bridge jaisa format) */
export function slaveConfig(a, want){
  const m = want[a.master];
  const ok = !!(m && m.role === 'M');
  return Object.assign({on: a.on && ok && m.on}, a.cfg, {srcLogin: ok ? a.master : '0', cmd: a.cmd, cmdId: a.cmdId, at: Date.now()});
}

/* master.txt (Reader) -> chhota status */
export function parseMaster(txt, ageSec){
  const r = {login: 0, server: '', bal: 0, eq: 0, conn: false, n: 0, np: 0, age: ageSec, pos: [], pend: []};
  if(!txt) return r;
  for(const ln of String(txt).split(/\r?\n/)){
    const f = ln.split('|');
    if(f[0] === 'H' && f.length >= 12){
      r.login = +f[3] || 0; r.server = f[4]; r.bal = +f[6] || 0; r.eq = +f[7] || 0; r.conn = f[8] === '1'; r.n = +f[10] || 0; r.np = +f[11] || 0;
    }else if(f[0] === 'P' && f.length >= 11 && r.pos.length < 40){
      r.pos.push({tk: +f[1], sym: f[2], t: f[3] === '0' ? 'BUY' : 'SELL', v: +f[4], p: +f[5], sl: +f[6], tp: +f[7], pl: +f[10]});
    }else if(f[0] === 'O' && f.length >= 9 && r.pend.length < 20){
      const PT = {2: 'BUY LIMIT', 3: 'SELL LIMIT', 4: 'BUY STOP', 5: 'SELL STOP', 6: 'BUY STOP LIMIT', 7: 'SELL STOP LIMIT'};
      r.pend.push({tk: +f[1], sym: f[2], t: PT[f[3]] || f[3], v: +f[4], p: +f[5]});
    }
  }
  return r;
}

/* Executor ka status.json -> app ke liye chhota */
export function slimSlave(j, nowMs){
  if(!j || typeof j !== 'object') return {login: 0, none: true};
  const d = j.dst || {}, s = j.src || {};
  return {login: +d.login || 0, server: d.server || '', bal: +d.bal || 0, eq: +d.eq || 0, cur: d.cur || '', n: +d.n || 0, np: +d.np || 0, pl: +d.pl || 0,
    on: !!j.on, dd: !!j.dd, algo: j.algo !== false, warn: j.warn || '', v: j.v || '', cmdDone: +j.cmdDone || 0,
    age: j.at ? Math.max(0, Math.round(nowMs / 1000 - j.at)) : -1,
    src: {ok: !!s.ok, login: +s.login || 0, n: +s.n || 0, age: s.age == null ? -1 : +s.age},
    rows: (Array.isArray(j.rows) ? j.rows : []).slice(0, 30).map(r => ({s: r.s, d: r.d, sym: r.sym, t: r.t, sv: r.sv, dv: r.dv, dp: r.dp, dsym: r.dsym, st: r.st})),
    log: (Array.isArray(j.log) ? j.log : []).slice(0, 12)};
}
