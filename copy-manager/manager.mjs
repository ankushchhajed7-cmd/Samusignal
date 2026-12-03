/* ==================================================================
   SAMUSIGNAL AI — VPS COPY MANAGER v1.09   (Ankush New Vision)
   ------------------------------------------------------------------
   KAAM (VPS pe hamesha chalta hai, Task Scheduler har 1 min jaanchta hai):
    1. SAMUSIGNAL AI app ke 🔁 COPY page se accounts padhta hai
       (Firebase /copy2/acc/<login>).
    2. Har account ke liye ek ALAG portable MT5 bana ke usi account me
       login karta hai:  C:\SamuCopy2\t\<login>\terminal64.exe /portable
         MASTER -> "SamuSignal CopyTrade Reader v1.03"   (trades padhta hai)
         SLAVE  -> "SamuSignal CopyTrade Executor v1.07" (wahi trades lagata hai)
       Account app se hata -> uska terminal band + folder saaf.
       VPS ke baaki MT5 (aapke 10 / 11 wale) ko KABHI nahi chhoota.
    3. Slave ki settings (lot, reverse, filter, kiska copy) Common\Files\
       SamuCopy2\s_<login>\config.json me — Executor wahi padhta hai.
    4. Status (master ke trades, slave ke copied trades, P/L, log) app tak:
       Firebase /copy2/st/<login>, VPS ki report /copy2/vpsl/<chaabi>.

   PASSWORD SURAKSHA:
    - Pehli baar VPS pe ek RSA chaabi banti hai (C:\SamuCopy2\key.pem).
      Iska PUBLIC hissa app ko jaata hai (/copy2/vpsl/<chaabi>/pub). App password
      isi se TAALE me band karke bhejta hai — Firebase me padhne layak
      password kabhi nahi. Kholne wali chaabi sirf is VPS pe.
    - MT5 ko login ke liye password ek start.ini file me chahiye — wo file
      terminal start hone ke 90 sec baad mita di jaati hai.

   SURAKSHA NIYAM:
    - Internet / Firebase na mile to koi terminal band NAHI hota (sirf ruk ke
      dobara koshish). Sirf app se account HATANE par band.
    - Slave hatane se uske khule copied trades broker ke paas rehte hain
      (SL/TP ke saath) — app pehle "SAB BAND" ka button deta hai.

   EK HI VPS KAAM KARE (v1.01):
    - Har VPS ka manager apni report /copy2/vpsl/<chaabi> me likhta hai.
    - App me "हाँ, यह मेरा VPS है" -> /copy2/pin = us VPS ki chaabi.
    - Sirf wahi VPS terminal chalata hai jiski chaabi pin hai. Baaki VPS
      (jaise purana VPS, jahan VPS Helper ne bhi manager rakh diya) chup —
      apne terminal bhi band kar dete hain, taaki koi trade DO BAAR copy na ho.
    - VPS Helper naya manager rakhe to restart.flag -> manager khud band,
      Task Scheduler 1 min me naya chalu.

   v1.02: FIX compile — EA ke naam me space ("SamuSignal CopyTrade Executor
          v1.07") MetaEditor ko /compile: me sahi nahi pahunchta tha -> "ex5 nahi
          bani". Ab compile bina space wale naam (SamuCopyReader / SamuCopyExecutor)
          se, phir ex5 asli naam se. SamuScanner ki config (adhoori JSON) se bhi
          fbAuth padhta hai. Firebase error log 1 min me ek baar.

   v1.03: DISK SURAKSHA — purane VPS ki C: bhar gayi (copy ke beech ENOSPC).
          Ab naya MT5 tabhi banta hai jab C: par kam se kam 3 GB khaali ho;
          sirf zaroori files copy (MetaEditor / Tester / Sounds / MQL5 nahi);
          copy poori hone ka nishaan (samu.copied) — adhoori copy mit jaati hai
          aur agli baar shuru se.

   v1.04: SERVER LIST — naya portable MT5 (jaise Doo ki copy) ko broker ka server
          (Exness-MT5Trial7) pata nahi hota tha -> login nahi. Ab start se pehle
          VPS ke us MT5 ka config\servers.dat daalta hai jisme us server ka data
          (bases\<server>) pehle se hai. Login 3 min tak na ho to terminal band karke
          dobara start (max 3 baar), phir app me saaf sandesh.

   v1.05: ASLI WAJAH APP ME — EA ki report na aaye to naye MT5 ke apne log
          (logs\*.log + MQL5\Logs\*.log) ki aakhri lines + pehchaan (password galat /
          server / chart / EA) app tak. Slave ka Chart symbol khaali ho to master wala.
          Slave ke sandesh me MAIN password (investor nahi).

   v1.06: CHART SYMBOL KHUD — master Real (XAUUSD) aur slave demo (XAUUSDm) jaise
          alag naam par EA nahi chalta tha. Ab EA 2.5 min tak report na de (login 0 ya
          status purana) to agla chart symbol (apna, master ka, XAUUSDm, XAUUSD,
          EURUSDm, EURUSD, GOLD...) aazma ke terminal dobara (max 10). Jo chala wahi
          yaad (samu.json ci). Master badalne par slave restart NAHI hota.

   v1.07: Executor v1.08 (pending bhar ke trade bane to nigrani na chhoote). Suffix me
          galti se pura naam (XAUUSDm) ho to chart symbol me nahi joda jaata.

   v1.08: HALKA MODE — Copy Manager ke MT5 VPS ki screen / taskbar par CHHUPE
          (app ke VPS tab se dikhao / chhupao: /copy2/opts/show). Har start par apna
          khaali profile "SamuCopy" (default ke 4 chart nahi, aur purane EA chart ki
          dobara copy nahi -> ek terminal me do EA kabhi nahi), MaxBars 5000.

   v1.09: RAM KAUN LE RAHA — VPS ke har MT5 (apne + Copy wale) ki RAM, broker ka
          folder, login / server (apne MT5 ke config\common.ini se) app ke VPS tab tak.

   Hatana ho to PowerShell me:
     Unregister-ScheduledTask -TaskName SamuCopyManager -Confirm:$false
   ================================================================== */
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import crypto from 'node:crypto';
import {spawn, execFile} from 'node:child_process';
import {pathToFileURL} from 'node:url';
import * as R from './rules.mjs';

export const VER = '1.09';
const BASE = process.env.SAMUCOPY_BASE || 'C:\\SamuCopy2';
const FAKE = process.env.SAMUCOPY_FAKE === '1';            // test: asli MT5 nahi
const IS_WIN = process.platform === 'win32';
const APPDATA = process.env.APPDATA || path.join(os.homedir(), 'AppData', 'Roaming');
const TERM_ROOT = process.env.SAMUCOPY_TERMROOT || path.join(APPDATA, 'MetaQuotes', 'Terminal');
const COMMON = process.env.SAMUCOPY_COMMON || path.join(TERM_ROOT, 'Common', 'Files');
const ROOTF = R.ROOT_FOLDER;                                 // Common\Files\SamuCopy2
const LOOP_MS = +(process.env.SAMUCOPY_LOOP_MS || 3000);
const INI_TTL = 90e3;                                        // start.ini (password) kitni der rahe
const P = {
  cfg: path.join(BASE, 'config.json'), key: path.join(BASE, 'key.pem'), log: path.join(BASE, 'manager.log'),
  lock: path.join(BASE, 'manager.lock'), flag: path.join(BASE, 'restart.flag'), ea: path.join(BASE, 'ea'), t: path.join(BASE, 't'), self: path.join(BASE, 'manager.mjs')
};

/* ---------------- log ---------------- */
export function log(m){
  const line = new Date().toISOString().replace('T', ' ').slice(0, 19) + '  ' + m;
  if(process.env.SAMUCOPY_QUIET !== '1') console.log(line);
  try{
    fs.mkdirSync(BASE, {recursive: true});
    if(fs.existsSync(P.log) && fs.statSync(P.log).size > 1e6) fs.renameSync(P.log, P.log + '.old');
    fs.appendFileSync(P.log, line + '\r\n');
  }catch(e){}
  LOGS.push(line.slice(11)); if(LOGS.length > 30) LOGS.shift();
}
const LOGS = [];

/* ---------------- config ---------------- */
function loadCfg(){
  let c = {};
  try{ c = JSON.parse(fs.readFileSync(P.cfg, 'utf8').replace(/^\uFEFF/, '')) }catch(e){}
  // fbUrl / fbAuth na ho to SamuScanner ki config se (wahi Firebase)
  if(!c.fbAuth || !c.fbUrl){
    try{ const t = fs.readFileSync('C:\\SamuScanner\\config.json', 'utf8').replace(/^\uFEFF/, '');
      // scanner ki config haath se likhi — quote chhoot jaaye to bhi key nikaal lo
      const pick = k => { const m = new RegExp('"' + k + '"\\s*:\\s*"?([^",}\\s]+)').exec(t); return m ? m[1] : '' };
      const u = pick('fbUrl'), a = pick('fbAuth');
      if(!c.fbUrl && /^https?:/.test(u)) c.fbUrl = u; if(!c.fbAuth && a && !/YAHAN/.test(a)) c.fbAuth = a }catch(e){}
  }
  if(process.env.SAMUCOPY_FB) c.fbUrl = process.env.SAMUCOPY_FB;
  if(!c.fbUrl) c.fbUrl = 'https://forexdiagnosis-default-rtdb.asia-southeast1.firebasedatabase.app';
  if(/YAHAN/.test(c.fbAuth || '')) c.fbAuth = '';
  c.branch = c.branch || 'main';
  return c;
}
let C = {};

/* ---------------- Firebase ---------------- */
const fbu = p => String(C.fbUrl).replace(/\/+$/, '') + '/' + p + '.json' + (C.fbAuth ? '?auth=' + encodeURIComponent(C.fbAuth) : '');
async function fb(method, p, body){
  const ctl = new AbortController(); const tm = setTimeout(() => ctl.abort(), 12000);
  try{
    const r = await fetch(fbu(p), {method, signal: ctl.signal, headers: {'Content-Type': 'application/json'},
      body: body === undefined ? undefined : JSON.stringify(body)});
    if(!r.ok) throw new Error('Firebase ' + method + ' ' + p + ' HTTP ' + r.status);
    return method === 'GET' ? r.json() : true;
  }finally{ clearTimeout(tm) }
}

/* ---------------- chaabi (RSA) ---------------- */
let KEY = null, PUB = null, FP = '';
export function loadKey(file = P.key){
  if(!fs.existsSync(file)){
    const {privateKey} = crypto.generateKeyPairSync('rsa', {modulusLength: 2048});
    fs.mkdirSync(path.dirname(file), {recursive: true});
    fs.writeFileSync(file, privateKey.export({type: 'pkcs8', format: 'pem'}), {mode: 0o600});
    log('Nayi password-chaabi bani (key.pem) — app me ek baar "VPS ki chaabi" pakki karni hogi');
  }
  KEY = crypto.createPrivateKey(fs.readFileSync(file));
  const j = crypto.createPublicKey(KEY).export({format: 'jwk'});
  PUB = {kty: 'RSA', n: j.n, e: j.e};
  FP = R.fingerprint(j.n);
  return {key: KEY, pub: PUB, fp: FP};
}
export function decryptPw(enc, key = KEY){
  return crypto.privateDecrypt({key, padding: crypto.constants.RSA_PKCS1_OAEP_PADDING, oaepHash: 'sha256'},
    Buffer.from(String(enc), 'base64')).toString('utf8');
}

/* ---------------- MT5 dhoondhna ---------------- */
function findMt5(){
  if(C.mt5Path && fs.existsSync(path.join(C.mt5Path, 'terminal64.exe'))) return C.mt5Path;
  if(FAKE) return C.mt5Path || '';
  const roots = [process.env.ProgramFiles || 'C:\\Program Files', process.env['ProgramFiles(x86)'] || 'C:\\Program Files (x86)'];
  const found = [];
  for(const r of roots){
    let ds = []; try{ ds = fs.readdirSync(r, {withFileTypes: true}) }catch(e){}
    for(const d of ds) if(d.isDirectory() && fs.existsSync(path.join(r, d.name, 'terminal64.exe'))) found.push(path.join(r, d.name));
  }
  // "MetaTrader 5" naam wala pehle
  found.sort((a, b) => (/metatrader 5$/i.test(b) ? 1 : 0) - (/metatrader 5$/i.test(a) ? 1 : 0));
  return found[0] || '';
}
// installed MT5 ka data folder (compile ke liye MQL5\Include yahan)
function dataDirOf(inst){
  let ds = []; try{ ds = fs.readdirSync(TERM_ROOT, {withFileTypes: true}) }catch(e){}
  for(const d of ds){
    if(!d.isDirectory() || !/^[0-9A-F]{32}$/i.test(d.name)) continue;
    try{
      let o = fs.readFileSync(path.join(TERM_ROOT, d.name, 'origin.txt'));
      o = (o[0] === 0xFF && o[1] === 0xFE ? o.slice(2).toString('utf16le') : o.toString('utf8')).trim();
      if(o.toLowerCase() === inst.toLowerCase() && fs.existsSync(path.join(TERM_ROOT, d.name, 'MQL5', 'Include'))) return path.join(TERM_ROOT, d.name);
    }catch(e){}
  }
  return '';
}

/* ---------------- EA download + compile ---------------- */
const EA_STATE = {ok: false, msg: '', checkedAt: 0, ver: {}};
async function ensureEAs(force){
  if(!force && EA_STATE.ok && Date.now() - EA_STATE.checkedAt < 6 * 3600e3) return EA_STATE.ok;
  if(!force && !EA_STATE.ok && Date.now() - EA_STATE.checkedAt < 5 * 60e3) return false;
  EA_STATE.checkedAt = Date.now();
  fs.mkdirSync(P.ea, {recursive: true});
  if(FAKE){
    for(const n of Object.values(R.EA)) fs.writeFileSync(path.join(P.ea, n + '.ex5'), 'fake');
    EA_STATE.ok = true; EA_STATE.msg = 'fake'; return true;
  }
  const inst = findMt5();
  if(!inst){ EA_STATE.ok = false; EA_STATE.msg = 'MT5 install nahi mila (C:\\Program Files me terminal64.exe). MT5 install karo ya config.json me mt5Path daalo.'; return false }
  const dd = dataDirOf(inst);
  if(!dd){ EA_STATE.ok = false; EA_STATE.msg = 'MT5 ek baar normal tarah khol ke band karo (MQL5 folder banne do): ' + inst; return false }
  const raw = 'https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/' + C.branch + '/copytrade-ea/';
  const dstDir = path.join(dd, 'MQL5', 'Experts', 'SamuCopy2');
  fs.mkdirSync(dstDir, {recursive: true});
  let allOk = true;
  for(const n of Object.values(R.EA)){
    const ex5 = path.join(P.ea, n + '.ex5');
    let src;
    try{
      const r = await fetch(raw + encodeURIComponent(n + '.mq5'), {cache: 'no-store'});
      if(!r.ok) throw new Error('HTTP ' + r.status);
      src = Buffer.from(await r.arrayBuffer());
      if(src.length < 2000 || !src.toString('latin1').includes('OnInit')) throw new Error('file adhoori');
    }catch(e){
      if(fs.existsSync(ex5)) continue;                       // purani ex5 se kaam chalega
      allOk = false; EA_STATE.msg = n + ' download nahi hua: ' + e.message; continue;
    }
    const h = crypto.createHash('sha1').update(src).digest('hex');
    if(EA_STATE.ver[n] === h && fs.existsSync(ex5)) continue;
    // v1.02: compile bina space wale naam se (MetaEditor /compile: me space wala path nahi chalta)
    const tag = n === R.EA.M ? 'SamuCopyReader' : 'SamuCopyExecutor';
    const mq5 = path.join(dstDir, tag + '.mq5');
    fs.writeFileSync(mq5, src);
    const res = await compile(inst, dd, mq5);
    if(!res.ok){ allOk = false; EA_STATE.msg = 'Compile ERROR ' + n + ': ' + res.msg; log(EA_STATE.msg); continue }
    fs.copyFileSync(path.join(dstDir, tag + '.ex5'), ex5);
    EA_STATE.ver[n] = h;
    log('EA taiyaar: ' + n);
    for(const t of T.values()) placeEAs(t.dir);              // chalu terminals me bhi naya (MT5 khud reload karta hai)
  }
  EA_STATE.ok = allOk && Object.values(R.EA).every(n => fs.existsSync(path.join(P.ea, n + '.ex5')));
  if(EA_STATE.ok) EA_STATE.msg = '';
  return EA_STATE.ok;
}
function compile(inst, dd, mq5){
  return new Promise(res => {
    const lg = path.join(BASE, 'compile.log');
    try{ fs.rmSync(lg, {force: true}) }catch(e){}
    const ex5 = mq5.replace(/\.mq5$/i, '.ex5');
    const before = fs.existsSync(ex5) ? fs.statSync(ex5).mtimeMs : 0;
    execFile(path.join(inst, 'metaeditor64.exe'), ['/compile:' + mq5, '/log:' + lg, '/inc:' + path.join(dd, 'MQL5')],
      {timeout: 180000, windowsHide: true}, () => {
        let t = ''; try{ const b = fs.readFileSync(lg); t = b[0] === 0xFF ? b.slice(2).toString('utf16le') : b.toString('utf8') }catch(e){}
        const after = fs.existsSync(ex5) ? fs.statSync(ex5).mtimeMs : 0;
        const m = /(\d+)\s+error/i.exec(t.split(/\r?\n/).filter(l => /result/i.test(l)).pop() || '');
        const ne = m ? +m[1] : 0;
        res({ok: ne === 0 && after > before, msg: ne ? t.split(/\r?\n/).filter(l => /\berror\b/i.test(l)).slice(0, 3).join(' | ').slice(0, 400)
          : (after > before ? '' : 'ex5 nahi bani' + (t ? ' — ' + t.split(/\r?\n/).filter(l => l.trim()).slice(-2).join(' | ').slice(0, 300) : ' (MetaEditor ka log bhi nahi bana)'))});
      });
  });
}

/* ---------------- terminals ---------------- */
const T = new Map();     // login -> {login, role, sig, dir, pid, startAt, tries, lastTry, msg, iniAt, zeroSince}
const termDir = login => path.join(P.t, String(login));

function placeEAs(dir){
  const ed = path.join(dir, 'MQL5', 'Experts', 'SamuCopy2');
  fs.mkdirSync(ed, {recursive: true});
  for(const n of Object.values(R.EA)){
    const s = path.join(P.ea, n + '.ex5');
    if(fs.existsSync(s)) try{ fs.copyFileSync(s, path.join(ed, n + '.ex5')) }catch(e){}
  }
}
const u16 = s => Buffer.concat([Buffer.from([0xFF, 0xFE]), Buffer.from(s.replace(/\r?\n/g, '\r\n'), 'utf16le')]);

/* C: (BASE wali drive) par kitni jagah khaali (GB); pata na chale to Infinity */
export function freeGB(p = BASE){
  try{ const st = fs.statfsSync(path.parse(path.resolve(p)).root); return st.bavail * st.bsize / 1073741824 }catch(e){ return Infinity }
}
export const MIN_FREE_GB = +(process.env.SAMUCOPY_MIN_GB || 3);
const SKIP_COPY = /^[\\/]?(MQL5|logs|Bases|Tester|Sounds|Help|metaeditor64\.exe|metatester64\.exe|uninstall\.exe)([\\/]|$)/i;
function prepare(a){
  const dir = termDir(a.login);
  const done = path.join(dir, 'samu.copied');
  if(!fs.existsSync(done)){
    const inst = FAKE ? 'fake' : findMt5();
    if(!inst) throw new Error('MT5 install nahi mila');
    const fg = freeGB();
    if(fg < MIN_FREE_GB) throw new Error('C: par jagah kam (' + fg.toFixed(1) + ' GB khaali) — naye MT5 ke liye ' + MIN_FREE_GB + ' GB chahiye. Pehle jagah khaali karo.');
    try{ fs.rmSync(dir, {recursive: true, force: true}) }catch(e){}           // adhoori purani copy
    log('Naya terminal ban raha hai: ' + a.login + ' (' + inst + ' ki copy, C: khaali ' + fg.toFixed(1) + ' GB)');
    fs.mkdirSync(dir, {recursive: true});
    try{
      if(!FAKE) fs.cpSync(inst, dir, {recursive: true, filter: s => !SKIP_COPY.test(s.slice(inst.length))});
      else fs.writeFileSync(path.join(dir, 'terminal64.exe'), 'fake');
      fs.writeFileSync(done, String(Date.now()));
    }catch(e){
      try{ fs.rmSync(dir, {recursive: true, force: true}) }catch(x){}       // adhoori copy jagah na ghere
      throw e;
    }
  }
  placeEAs(dir);
  fs.mkdirSync(path.join(dir, 'MQL5', 'Presets'), {recursive: true});
  fs.writeFileSync(path.join(dir, 'MQL5', 'Presets', 'samucopy2.set'), u16(R.setFile(a)));
  fs.writeFileSync(path.join(dir, 'samu.json'), JSON.stringify({login: a.login, role: a.role, sig: R.sig(a), ci: a._ci || 0, at: Date.now()}));
  return dir;
}

/* v1.04: broker server ki list (servers.dat) — VPS ke us MT5 se jo is server se pehle jud chuka hai */
export function findServersDat(server, root = TERM_ROOT){
  let best = null;
  let ds = []; try{ ds = fs.readdirSync(root, {withFileTypes: true}) }catch(e){}
  for(const d of ds){
    if(!d.isDirectory() || !/^[0-9A-F]{32}$/i.test(d.name)) continue;
    const f = path.join(root, d.name, 'config', 'servers.dat');
    let st; try{ st = fs.statSync(f) }catch(e){ continue }
    const known = fs.existsSync(path.join(root, d.name, 'bases', server));
    const sc = (known ? 2 : 1) * 1e13 + st.mtimeMs;
    if(!best || sc > best.sc) best = {f, sc, known};
  }
  return best;
}
function launch(a, t){
  const pw = decryptPw(a.enc);
  a._ci = t.ci || 0;
  const dir = prepare(a);
  fs.mkdirSync(path.join(dir, 'config'), {recursive: true});
  const sd = findServersDat(a.server);
  if(sd && (sd.known || !fs.existsSync(path.join(dir, 'config', 'servers.dat')))){
    try{ fs.copyFileSync(sd.f, path.join(dir, 'config', 'servers.dat')); if(sd.known) log(a.login + ': ' + a.server + ' ki server list daali') }catch(e){}
  }else if(!sd) log(a.login + ': VPS ke kisi MT5 me servers.dat nahi mila — MT5 khud server dhoondhega');
  const ini = path.join(dir, 'config', 'samu_start.ini');
  // v1.08: apna profile har baar khaali — sirf StartUp wala ek chart (ek EA)
  const prof = path.join(dir, 'MQL5', 'Profiles', 'Charts', 'SamuCopy');
  try{ fs.rmSync(prof, {recursive: true, force: true}) }catch(e){}
  fs.mkdirSync(prof, {recursive: true});
  const chart = R.chartSymOf(a, t.ci || 0);
  fs.writeFileSync(ini, u16(R.startIni(a, pw, chart)));
  t.chart = chart;
  t.iniAt = Date.now();
  if(FAKE){ t.pid = 100000 + (+a.login % 1000); FAKE_RUN.add(dir.toLowerCase()); }
  else{
    const p = spawn(path.join(dir, 'terminal64.exe'), ['/portable', '/config:' + ini], {cwd: dir, detached: true, stdio: 'ignore', windowsHide: false});
    p.unref(); t.pid = p.pid;
  }
  t.startAt = Date.now(); t.zeroSince = 0;
  log('START ' + (a.role === 'M' ? 'MASTER ' : 'SLAVE ') + a.login + ' @ ' + a.server + ' (pid ' + t.pid + ')');
}

/* chalu MT5 process (path ke saath) */
const FAKE_RUN = new Set();
let PROCS = {at: 0, list: []};
async function procs(){
  if(FAKE) return [...FAKE_RUN].map(d => ({pid: 1, path: path.join(d, 'terminal64.exe').toLowerCase()}));
  if(!IS_WIN) return [];
  if(Date.now() - PROCS.at < 8000) return PROCS.list;
  const list = await new Promise(res => execFile('powershell.exe', ['-NoProfile', '-Command',
    "Get-CimInstance Win32_Process -Filter \"Name='terminal64.exe'\" | Select-Object ProcessId,ExecutablePath,WorkingSetSize | ConvertTo-Json -Compress"],
    {timeout: 20000, windowsHide: true}, (e, out) => {
      if(e) return res(null);
      try{ let j = JSON.parse(out || '[]'); if(!Array.isArray(j)) j = [j];
        res(j.filter(x => x && x.ExecutablePath).map(x => ({pid: x.ProcessId, path: String(x.ExecutablePath).toLowerCase(), orig: String(x.ExecutablePath), mb: Math.round((+x.WorkingSetSize || 0) / 1048576)}))) }catch(x){ res([]) }
    }));
  if(list) PROCS = {at: Date.now(), list};
  return PROCS.list;
}
const runningPid = (list, dir) => { const d = path.join(dir, 'terminal64.exe').toLowerCase(); const p = list.find(x => x.path === d); return p ? p.pid : 0 };

function kill(pid, force){
  return new Promise(res => {
    if(FAKE || !pid) return res();
    execFile('taskkill', ['/PID', String(pid), '/T'].concat(force ? ['/F'] : []), {windowsHide: true}, () => res());
  });
}
async function stop(t, remove){
  log((remove ? 'HATAYA ' : 'BAND ') + t.login + (remove ? ' — terminal band + folder saaf' : ''));
  if(FAKE) FAKE_RUN.delete(t.dir.toLowerCase());
  else{
    let list = await procs(); let pid = runningPid(list, t.dir) || t.pid;
    await kill(pid, false);
    for(let i = 0; i < 10; i++){ await sleep(1000); PROCS.at = 0; list = await procs(); if(!runningPid(list, t.dir)) break }
    pid = runningPid(list, t.dir); if(pid) await kill(pid, true);
    PROCS.at = 0;
  }
  t.pid = 0;
  if(remove){
    for(let i = 0; i < 5; i++){ try{ fs.rmSync(t.dir, {recursive: true, force: true}); break }catch(e){ await sleep(2000) } }
    try{ fs.rmSync(path.join(COMMON, ROOTF, R.folderOf(t.role, t.login)), {recursive: true, force: true}) }catch(e){}
  }
}
const sleep = ms => new Promise(r => setTimeout(r, ms));

/* pichhle run ke chalu terminal apnao (manager restart par sab restart na ho) */
function adopt(){
  let ds = []; try{ ds = fs.readdirSync(P.t, {withFileTypes: true}) }catch(e){}
  for(const d of ds){
    if(!d.isDirectory() || !/^\d+$/.test(d.name)) continue;
    let m = {}; try{ m = JSON.parse(fs.readFileSync(path.join(P.t, d.name, 'samu.json'), 'utf8')) }catch(e){}
    try{ if(m.sig && !fs.existsSync(path.join(P.t, d.name, 'samu.copied')) && fs.existsSync(path.join(P.t, d.name, 'MQL5'))) fs.writeFileSync(path.join(P.t, d.name, 'samu.copied'), 'old') }catch(e){}
    T.set(d.name, {login: d.name, role: m.role || 'S', sig: m.sig || '', ci: +m.ci || 0, dir: termDir(d.name), pid: 0, startAt: 0, tries: 0, lastTry: 0, msg: '', iniAt: 0, zeroSince: 0});
  }
}

/* v1.09: VPS ke har MT5 ki RAM + pehchaan (app ke VPS tab ke liye) */
const ACC_OF = {};                                          // install folder -> {login, server, at}
function readText(f){ try{ const b = fs.readFileSync(f); return b[0] === 0xFF && b[1] === 0xFE ? b.slice(2).toString('utf16le') : b.toString('utf8') }catch(e){ return '' } }
function accOfInstall(inst){
  const k = inst.toLowerCase(), c = ACC_OF[k];
  if(c && Date.now() - c.at < 600e3) return c;
  const r = {login: '', server: '', at: Date.now()};
  let ds = []; try{ ds = fs.readdirSync(TERM_ROOT, {withFileTypes: true}) }catch(e){}
  for(const d of ds){
    if(!d.isDirectory() || !/^[0-9A-F]{32}$/i.test(d.name)) continue;
    if(readText(path.join(TERM_ROOT, d.name, 'origin.txt')).trim().toLowerCase() !== k) continue;
    const ini = readText(path.join(TERM_ROOT, d.name, 'config', 'common.ini'));
    const lg = /^\s*Login\s*=\s*(\d+)/m.exec(ini), sv = /^\s*Server\s*=\s*(.+?)\s*$/m.exec(ini);
    if(lg) r.login = lg[1]; if(sv) r.server = sv[1];
    break;
  }
  return (ACC_OF[k] = r);
}
function mt5Ram(list){
  const tl = P.t.toLowerCase();
  return list.map(p => {
    const dir = path.dirname(p.orig || p.path);
    if(dir.toLowerCase().startsWith(tl)){ const lg = path.basename(dir); const t = T.get(lg); return {copy: true, name: 'Copy ' + (t && t.role === 'M' ? 'MASTER' : 'SLAVE'), login: lg, mb: p.mb || 0} }
    const a = accOfInstall(dir);
    return {copy: false, name: path.basename(dir).slice(0, 40), login: a.login, server: a.server.slice(0, 40), mb: p.mb || 0};
  }).sort((a, b) => b.mb - a.mb).slice(0, 25);
}

/* v1.08: winshow.ps1 (isi folder me) se khidki chhupao (0) / dikhao (5) */
async function winSet(cmd, pids){
  const ps1 = path.join(BASE, 'winshow.ps1');
  if(!fs.existsSync(ps1)){                                   // pehli baar: GitHub se le lo
    try{ const r = await fetch('https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/' + C.branch + '/copy-manager/winshow.ps1', {cache: 'no-store'});
      const t = r.ok ? await r.text() : ''; if(t.includes('SamuWin')) fs.writeFileSync(ps1, t) }catch(e){}
  }
  return new Promise(res => {
    if(!fs.existsSync(ps1)) return res(0);
    execFile('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ps1, '-cmd', String(cmd), '-pids', pids.join(',')],
      {timeout: 30000, windowsHide: true}, (e, out) => { const n = parseInt(String(out || '').trim()) || 0; if(n) log('MT5 khidki ' + (cmd ? 'dikhai' : 'chhupai') + ': ' + n); res(n) });
  });
}

/* ---------------- har loop ---------------- */
let OPTS = {}, winAt = 0, winWant = null, winHidden = null;
let ACC = null, accOkAt = Date.now(), fbLogAt = 0, accErr = '', lastHb = 0, lastSt = {}, stSentAt = {}, lastCfgW = {}, ACTIVE = null;
export async function tick(){
  // 1) app ke accounts + kaun sa VPS chuna hai
  let pinRead = false;
  try{
    const [acc, pin, opts] = await Promise.all([fb('GET', 'copy2/acc'), fb('GET', 'copy2/pin'), fb('GET', 'copy2/opts')]);
    OPTS = opts || {};
    ACC = acc || {}; accOkAt = Date.now(); accErr = ''; pinRead = true;
    const act = pin === FP;
    if(act !== ACTIVE) log(act ? 'Ye VPS app me CHUNA hua hai — copy chalu' : 'Ye VPS app me chuna NAHI hai (chaabi ' + FP + ') — chup, koi terminal nahi');
    ACTIVE = act;
  }catch(e){ ACC = null; accErr = e.message; if(Date.now() - fbLogAt > 60e3){ fbLogAt = Date.now(); log('Firebase nahi mil raha: ' + e.message + ' (terminals waise hi chalu)') } }
  const list = await procs();

  // chuna nahi gaya -> apne chalu terminal band (folder rehta hai), kuch nahi karna
  if(pinRead && !ACTIVE){
    for(const t of T.values()) if(runningPid(list, t.dir) || (FAKE && t.pid)){ await stop(t, false) }
    for(const t of T.values()){ t.pid = 0; t.startAt = 0; t.tries = 0; t.lastTry = 0 }
  }
  const eaOk = ACTIVE ? await ensureEAs(false) : false;

  if(ACC && ACTIVE){
    const want = R.desired(ACC);
    // 2) hataye gaye
    for(const [login, t] of [...T]){
      if(want[login]) continue;
      await stop(t, true); T.delete(login);
    }
    // 3) naye / badle / band pade
    for(const [login, a] of Object.entries(want)){
      let t = T.get(login);
      if(!t){ t = {login, role: a.role, sig: '', dir: termDir(login), pid: 0, startAt: 0, tries: 0, lastTry: 0, msg: '', iniAt: 0, zeroSince: 0}; T.set(login, t) }
      const pid = runningPid(list, t.dir);
      const sg = R.sig(a);
      if(pid && t.sig && t.sig !== sg){ log('Account ' + login + ' ki login / server / role badli — restart'); await stop(t, a.role !== t.role); t.sig = ''; continue }
      if(pid){ t.pid = pid; if(!t.sig) t.sig = sg; t.role = a.role; if(!t.startAt) t.startAt = Date.now(); if(Date.now() - t.startAt > 300e3) t.tries = 0; continue }
      if(!eaOk){ t.msg = 'EA taiyaar nahi: ' + EA_STATE.msg; continue }
      const wait = Math.min(600e3, 30e3 * Math.pow(2, Math.max(0, t.tries - 1)));
      if(t.lastTry && Date.now() - t.lastTry < wait) continue;
      t.lastTry = Date.now(); t.tries++;
      try{ t.role = a.role; t.sig = sg; launch(a, t); t.msg = t.tries > 1 ? 'dobara start (' + t.tries + ')' : '' }
      catch(e){ t.msg = /decrypt|oaep/i.test(e.message) ? 'Password khul nahi raha — app me password dobara daalo (VPS ki chaabi badli?)'
        : /ENOSPC/i.test(e.message) ? 'C: drive bhar gayi — VPS par jagah khaali karo (adhoori copy mita di)' : 'Start nahi hua: ' + e.message; log(login + ': ' + t.msg) }
    }
    // 4) slave config
    for(const [login, a] of Object.entries(want)){
      if(a.role !== 'S') continue;
      const js = JSON.stringify(R.slaveConfig(a, want));
      if(lastCfgW[login] === js) continue;
      const dir = path.join(COMMON, ROOTF, R.folderOf('S', login));
      try{ fs.mkdirSync(dir, {recursive: true}); fs.writeFileSync(path.join(dir, 'config.tmp'), js); fs.renameSync(path.join(dir, 'config.tmp'), path.join(dir, 'config.json')); lastCfgW[login] = js }catch(e){}
    }
  }
  // 5) password wali ini mitao
  for(const t of T.values()){
    if(t.iniAt && Date.now() - t.iniAt > INI_TTL){ try{ fs.rmSync(path.join(t.dir, 'config', 'samu_start.ini'), {force: true}) }catch(e){} t.iniAt = 0 }
  }
  // 6) status -> app (sirf chuna hua VPS)
  for(const t of (ACTIVE ? T.values() : [])){
    const st = readStatus(t);
    if(st.login === 0 && t.pid){ t.zeroSince = t.zeroSince || Date.now() } else t.zeroSince = 0;
    // v1.06: EA chal raha hai? (login 0 ya report purani)
    const stale = !st.login || st.age < 0 || st.age > (t.role === 'M' ? 60 : 90);
    if(stale && t.pid){ t.badSince = t.badSince || Date.now() } else { t.badSince = 0; if(t.pid) t.relog = 0 }
    if(stale && t.pid && st.login && !st.whyTxt){ const tl = termLogTail(t.dir); if(tl.length){ st.tlog = tl; const d = R.logDiag(tl, t.role); if(d){ st.why = d.why; st.whyTxt = d.txt } } }
    if(t.chart) st.chart = t.chart;
    if(!st.login && t.pid){ const tl = termLogTail(t.dir); if(tl.length){ st.tlog = tl; const d = R.logDiag(tl, t.role); if(d){ st.why = d.why; st.whyTxt = d.txt } } }
    if(t.zeroSince && Date.now() - t.zeroSince > 120e3) st.warn = st.whyTxt || ('Login nahi hua 2 min se — login / ' + (t.role === 'M' ? 'password' : 'MAIN (trading) password') + ' / server jaancho');
    // v1.04/1.06: 2.5 min tak EA ki report nahi -> agla chart symbol + terminal dobara (max 10)
    const since = Math.max(t.badSince || 0, t.startAt || 0);
    if(ACTIVE && t.badSince && Date.now() - since > 150e3 && (t.relog || 0) < 10){
      t.relog = (t.relog || 0) + 1; t.ci = (t.ci || 0) + 1;
      log(t.login + ': EA ki report nahi (' + (t.chart || '?') + ') — agla chart symbol, terminal dobara (' + t.relog + '/10)');
      await stop(t, false); t.zeroSince = 0; t.badSince = 0; t.lastTry = 0; t.tries = 0; t.sig = ''; continue;
    }
    if(t.badSince && (t.relog || 0) >= 10) st.warn = st.whyTxt || ('Kai koshish ke baad bhi EA nahi chala — login / ' + (t.role === 'M' ? 'password' : 'MAIN (trading) password') + ' / server, aur Advanced me Chart symbol jaancho (Edit)');
    const key = JSON.stringify(Object.assign({}, st, {at: 0, age: 0}));
    if(lastSt[t.login] === key && Date.now() - (stSentAt[t.login] || 0) < 30e3) continue;
    if(Date.now() - (stSentAt[t.login] || 0) < 4000) continue;
    try{ await fb('PUT', 'copy2/st/' + t.login, st); lastSt[t.login] = key; stSentAt[t.login] = Date.now() }catch(e){}
  }
  // 6b) v1.08: MT5 khidki chhupao / dikhao
  if(IS_WIN && !FAKE && ACTIVE){
    const want = OPTS.show ? 5 : 0;
    const fresh = [...T.values()].some(t => t.pid && t.startAt && Date.now() - t.startAt < 180e3);
    if(want !== winWant || (fresh && Date.now() - winAt > 20e3) || Date.now() - winAt > 300e3){
      const pids = [...T.values()].map(t => t.pid).filter(Boolean);
      winAt = Date.now(); winWant = want;
      if(pids.length) await winSet(want, pids);
      winHidden = want === 0;
    }
  }
  // 7) VPS report
  if(Date.now() - lastHb > 15000){
    lastHb = Date.now();
    const terms = {};
    for(const t of T.values()) terms[t.login] = {role: t.role, run: !!t.pid, since: t.startAt || 0, tries: t.tries, msg: t.msg || ''};
    let ram = []; try{ ram = mt5Ram(await procs()) }catch(e){}
    const rep = {at: Date.now(), ver: VER, hidden: winHidden, mt5ram: ram, mgrMb: Math.round(process.memoryUsage().rss / 1048576), pub: PUB, fp: FP, host: os.hostname().slice(0, 40), active: !!ACTIVE, mt5: findMt5(), ea: EA_STATE.ok, eaMsg: EA_STATE.msg, accErr,
      ram: {free: Math.round(os.freemem() / 1048576), total: Math.round(os.totalmem() / 1048576)}, disk: isFinite(freeGB()) ? +freeGB().toFixed(2) : null, terms, log: LOGS.slice(-15)};
    try{ await fb('PUT', 'copy2/vpsl/' + FP, rep) }catch(e){}
  }
  try{ fs.writeFileSync(P.lock, String(process.pid)) }catch(e){}
  // VPS Helper ne naya manager rakha -> band (Task Scheduler 1 min me naya chalu)
  if(fs.existsSync(P.flag)){ try{ fs.rmSync(P.flag, {force: true}) }catch(e){} log('Naya version (VPS Helper) — restart'); RUN = false }
}

/* v1.05: portable MT5 ke apne log ki aakhri lines (MT5 log UTF-16 hota hai) */
function tailFile(dir, n){
  let fs1 = []; try{ fs1 = fs.readdirSync(dir).filter(f => /\.log$/i.test(f)).sort() }catch(e){ return [] }
  if(!fs1.length) return [];
  try{
    let b = fs.readFileSync(path.join(dir, fs1[fs1.length - 1]));
    if(b.length > 200000) b = b.slice(b.length - 200000);
    const txt = (b[0] === 0xFF && b[1] === 0xFE) || b.length > 1 && b[1] === 0 ? b.toString('utf16le') : b.toString('utf8');
    return txt.split(/\r?\n/).map(l => l.replace(/^\uFEFF/, '').replace(/\s+/g, ' ').trim()).filter(Boolean).slice(-n).map(l => l.slice(0, 180));
  }catch(e){ return [] }
}
function termLogTail(dir){ return tailFile(path.join(dir, 'logs'), 8).concat(tailFile(path.join(dir, 'MQL5', 'Logs'), 4)) }

function readStatus(t){
  const base = {role: t.role, run: !!t.pid, at: Date.now(), msg: t.msg || ''};
  const dir = path.join(COMMON, ROOTF, R.folderOf(t.role, t.login));
  if(t.role === 'M'){
    let txt = '', age = -1;
    try{ const f = path.join(dir, 'master.txt'); txt = fs.readFileSync(f, 'latin1'); age = Math.round((Date.now() - fs.statSync(f).mtimeMs) / 1000) }catch(e){}
    return Object.assign(base, R.parseMaster(txt, age));
  }
  let j = null; try{ j = JSON.parse(fs.readFileSync(path.join(dir, 'status.json'), 'utf8').replace(/^\uFEFF/, '')) }catch(e){}
  return Object.assign(base, R.slimSlave(j, Date.now()));
}

/* ---------------- self update (6 ghante) ---------------- */
let lastSelf = Date.now();
async function selfUpdate(){
  if(FAKE || Date.now() - lastSelf < 6 * 3600e3) return;
  lastSelf = Date.now();
  try{
    const raw = 'https://raw.githubusercontent.com/ankushchhajed7-cmd/samusignal/' + C.branch + '/copy-manager/';
    for(const f of ['rules.mjs', 'manager.mjs', 'winshow.ps1']){
      const r = await fetch(raw + f, {cache: 'no-store'}); if(!r.ok) return;
      const t = await r.text(); if(t.length < 500 || !t.includes('SAMUCOPY_RULES_OK') && f === 'rules.mjs' || !t.includes('VPS COPY MANAGER') && f === 'manager.mjs' || !t.includes('SamuWin') && f === 'winshow.ps1') return;
      const dst = path.join(BASE, f); let old = ''; try{ old = fs.readFileSync(dst, 'utf8') }catch(e){}
      if(old !== t){ fs.writeFileSync(dst + '.new', t); fs.renameSync(dst + '.new', dst); log('Naya ' + f + ' aaya — restart'); process.exitCode = 0; RUN = false }
    }
  }catch(e){}
}

/* ---------------- ek hi manager ---------------- */
function takeLock(){
  try{
    const pid = +fs.readFileSync(P.lock, 'utf8');
    const fresh = Date.now() - fs.statSync(P.lock).mtimeMs < 30e3;
    if(pid && pid !== process.pid && fresh){ try{ process.kill(pid, 0); return false }catch(e){} }
  }catch(e){}
  fs.mkdirSync(BASE, {recursive: true}); fs.writeFileSync(P.lock, String(process.pid)); return true;
}

let RUN = true;
export async function main(opts = {}){
  C = loadCfg();
  if(!opts.noLock && !takeLock()) return;               // doosra manager pehle se chalu
  fs.mkdirSync(P.t, {recursive: true});
  loadKey();
  adopt();
  log('Copy Manager v' + VER + ' chalu — chaabi ' + FP + ', MT5: ' + (findMt5() || 'NAHI MILA'));
  let n = 0;
  while(RUN){
    try{ await tick() }catch(e){ log('Loop error: ' + (e && e.stack || e)) }
    if(opts.loops && ++n >= opts.loops) break;
    await selfUpdate();
    await sleep(LOOP_MS);
  }
}
export const _test = {T, P, FAKE_RUN, setCfg: c => { C = c }};

if(import.meta.url === pathToFileURL(process.argv[1] || '').href){
  const loops = +(process.argv.find(a => /^--loops=/.test(a)) || '').split('=')[1] || 0;
  main({loops}).then(() => { if(loops) process.exit(0) });
}
