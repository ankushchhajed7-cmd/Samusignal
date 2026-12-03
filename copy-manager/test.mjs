/* node --test copy-manager/test.mjs  — nakli Firebase + nakli MT5 (SAMUCOPY_FAKE) */
import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'samucopy-'));
const DB = {};
const get = p => p.split('/').filter(Boolean).reduce((o, k) => o == null ? null : o[k], DB) ?? null;
const put = (p, v) => { const ks = p.split('/').filter(Boolean); let o = DB; for(const k of ks.slice(0, -1)) o = o[k] = o[k] || {}; if(v === null) delete o[ks.at(-1)]; else o[ks.at(-1)] = v };
const srv = http.createServer((q, r) => {
  const p = decodeURIComponent(q.url.split('?')[0].replace(/\.json$/, ''));
  let b = ''; q.on('data', d => b += d); q.on('end', () => {
    if(q.method === 'GET'){ r.end(JSON.stringify(get(p))); return }
    if(q.method === 'PUT'){ put(p, JSON.parse(b)); r.end(b); return }
    if(q.method === 'DELETE'){ put(p, null); r.end('null'); return }
    r.statusCode = 400; r.end();
  });
});
await new Promise(r => srv.listen(0, r));
Object.assign(process.env, {SAMUCOPY_BASE: path.join(tmp, 'base'), SAMUCOPY_FAKE: '1', SAMUCOPY_COMMON: path.join(tmp, 'common'),
  SAMUCOPY_TERMROOT: path.join(tmp, 'term'), SAMUCOPY_FB: 'http://127.0.0.1:' + srv.address().port, SAMUCOPY_LOOP_MS: '10', SAMUCOPY_QUIET: '1'});
const M = await import('./manager.mjs');
const R = await import('./rules.mjs');

const enc = (pub, pw) => crypto.publicEncrypt({key: crypto.createPublicKey({key: pub, format: 'jwk'}), padding: crypto.constants.RSA_PKCS1_OAEP_PADDING, oaepHash: 'sha256'}, Buffer.from(pw)).toString('base64');

test('rules: desired filters bad accounts, slave config follows master', () => {
  const w = R.desired({
    '14': {login: '14', role: 'M', server: 'Ex-Real', enc: 'x'},
    '15': {login: '15', role: 'S', server: 'Ex-Real', enc: 'y', master: '14', cfg: {lotMode: 'mult', mult: 2, symMode: 'allow', symList: 'XAUUSD'}},
    '16': {login: '16', role: 'S', server: '', enc: 'z'},
    'ab': {login: 'ab', role: 'M', server: 's', enc: 'e'}
  });
  assert.deepEqual(Object.keys(w).sort(), ['14', '15']);
  const c = R.slaveConfig(w['15'], w);
  assert.equal(c.on, true); assert.equal(c.srcLogin, '14'); assert.equal(c.lotMode, 'MULT'); assert.equal(c.mult, 2); assert.equal(c.symMode, 'ALLOW');
  w['14'].on = false; assert.equal(R.slaveConfig(w['15'], w).on, false);
  delete w['14']; const c2 = R.slaveConfig(w['15'], w); assert.equal(c2.on, false); assert.equal(c2.srcLogin, '0');
});

test('rules: ini / set files', () => {
  const a = R.desired({'15': {login: '15', role: 'S', server: 'Ex-Real', enc: 'y', master: '14', cfg: {suffix: 'm'}}})['15'];
  const ini = R.startIni(a, 'p@ss');
  assert.match(ini, /Login=15\nPassword=p@ss\nServer=Ex-Real/);
  assert.match(ini, /ProfileLast=SamuCopy/); assert.match(ini, /Expert=SamuCopy2\\SamuSignal CopyTrade Executor v1\.08/);
  assert.match(ini, /Symbol=XAUUSDm/);
  assert.match(R.setFile(a), /InpFolder=SamuCopy2\\s_15\nInpMasterDir=SamuCopy2/);
  assert.throws(() => R.startIni(a, 'a\nb'));
});

test('rules: parse master.txt', () => {
  const t = 'H|5|1700000000|14|Ex-Real|1700000000|1000.00|990.50|1|1|1|1\r\nP|111|XAUUSD|1|0.100|2650.10|0|0|1700000000|0|-9.50\r\nO|222|EURUSD|2|0.010|1.05000|0|0|1700000000|0|0\r\nE|1|5\r\n';
  const r = R.parseMaster(t, 1);
  assert.equal(r.login, 14); assert.equal(r.eq, 990.5); assert.equal(r.pos[0].t, 'SELL'); assert.equal(r.pend[0].t, 'BUY LIMIT');
});

test('manager: start, config, status, remove', async () => {
  // pehla loop: chaabi bane + VPS report
  await M.main({loops: 1, noLock: true});
  const fp = Object.keys(DB.copy2.vpsl)[0];
  const pub = DB.copy2.vpsl[fp].pub;
  assert.ok(pub && pub.n); assert.equal(fp, R.fingerprint(pub.n)); assert.equal(DB.copy2.vpsl[fp].active, false);
  // chuna nahi -> account hone par bhi terminal nahi
  put('copy2/acc/14', {login: '14', role: 'M', server: 'Ex-Real', enc: enc(pub, 'masterPw'), on: true});
  await M.main({loops: 1, noLock: true});
  assert.ok(!fs.existsSync(path.join(process.env.SAMUCOPY_BASE, 't', '14')));
  put('copy2/pin', fp);

  put('copy2/acc/14', {login: '14', role: 'M', server: 'Ex-Real', enc: enc(pub, 'masterPw'), on: true});
  put('copy2/acc/15', {login: '15', role: 'S', server: 'Ex-Real', enc: enc(pub, 'slavePw'), on: true, master: '14', cfg: {lotMode: 'FIXED', fixLot: 0.05}});
  await M.main({loops: 2, noLock: true});
  const base = process.env.SAMUCOPY_BASE;
  assert.ok(fs.existsSync(path.join(base, 't', '14', 'MQL5', 'Experts', 'SamuCopy2', R.EA.M + '.ex5')));
  const ini = fs.readFileSync(path.join(base, 't', '15', 'config', 'samu_start.ini')).slice(2).toString('utf16le');
  assert.match(ini, /Password=slavePw/);
  const cfg = JSON.parse(fs.readFileSync(path.join(tmp, 'common', 'SamuCopy2', 's_15', 'config.json'), 'utf8'));
  assert.equal(cfg.on, true); assert.equal(cfg.srcLogin, '14'); assert.equal(cfg.fixLot, 0.05);
  assert.ok(M._test.T.get('15').pid > 0);

  // Executor status aaya -> app tak
  fs.writeFileSync(path.join(tmp, 'common', 'SamuCopy2', 's_15', 'status.json'),
    JSON.stringify({v: '1.07', at: Math.floor(Date.now() / 1000), on: true, src: {ok: true, login: 14, n: 1}, dst: {login: 15, bal: 500, eq: 498, n: 1, pl: -2}, rows: [{s: 111, sym: 'XAUUSD', t: 'SELL', sv: 0.1, dv: 0.05, dp: -2, st: 'COPY'}], log: ['ok']}));
  await M.main({loops: 1, noLock: true});
  // status har 4 sec me ek baar — seedha check
  assert.ok(DB.copy2.st['15']);

  // slave hataya -> terminal folder saaf
  put('copy2/acc/15', null);
  await M.main({loops: 1, noLock: true});
  assert.ok(!fs.existsSync(path.join(base, 't', '15')));
  assert.ok(fs.existsSync(path.join(base, 't', '14'))); assert.ok(!M._test.T.has('15'));
  // doosra VPS chuna -> ye wala apne terminal band (folder rehta)
  put('copy2/pin', 'OTHER-VPS');
  await M.main({loops: 1, noLock: true});
  assert.equal(M._test.FAKE_RUN.size, 0);
  assert.ok(fs.existsSync(path.join(base, 't', '14')));
  put('copy2/pin', fp);
  await M.main({loops: 1, noLock: true});
  assert.equal(M._test.FAKE_RUN.size, 1);
});

test('manager: Firebase band ho to terminal band nahi', async () => {
  const before = fs.existsSync(path.join(process.env.SAMUCOPY_BASE, 't', '14'));
  srv.close();
  await M.main({loops: 1, noLock: true});
  assert.equal(fs.existsSync(path.join(process.env.SAMUCOPY_BASE, 't', '14')), before);
});

test('servers.dat: us MT5 se jisme server ka data hai', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'samuterm-'));
  const mk = (id, server) => { const d = path.join(root, id); fs.mkdirSync(path.join(d, 'config'), {recursive: true}); fs.writeFileSync(path.join(d, 'config', 'servers.dat'), id); if(server) fs.mkdirSync(path.join(d, 'bases', server), {recursive: true}) };
  mk('A'.repeat(32), 'Vantage-Live'); mk('B'.repeat(32), 'Exness-MT5Trial7'); mk('C'.repeat(32), null);
  const r = M.findServersDat('Exness-MT5Trial7', root);
  assert.equal(r.known, true); assert.ok(r.f.includes('B'.repeat(32)));
  assert.equal(M.findServersDat('Nahi-Hai', root).known, false);
});

test('logDiag + slave chart symbol master se', () => {
  assert.equal(R.logDiag(["'414627008': authorization on Exness-MT5Trial6 failed (Invalid account)"], 'S').why, 'AUTH');
  assert.match(R.logDiag(['authorization failed'], 'S').txt, /MAIN/);
  assert.equal(R.logDiag(["'1': no connection to Exness-MT5Trial6"], 'S').why, 'NOCONN');
  assert.equal(R.logDiag(['nothing here'], 'S'), null);
  const w = R.desired({'1': {login: '1', role: 'M', server: 's', enc: 'e', chartSym: 'XAUUSDm'}, '2': {login: '2', role: 'S', server: 's', enc: 'e', master: '1'}});
  assert.equal(R.chartSymOf(w['2']), 'XAUUSDm');
});

test('chart symbol list + master badle to slave restart nahi', () => {
  const acc = {'1': {login: '1', role: 'M', server: 's', enc: 'e', chartSym: 'XAUUSD'}, '2': {login: '2', role: 'S', server: 's2', enc: 'e2', master: '1'}};
  const w = R.desired(acc);
  assert.deepEqual(w['2'].chartCands.slice(0, 3), ['XAUUSD', 'XAUUSDm', 'EURUSDm']);
  assert.equal(R.chartSymOf(w['2'], 1), 'XAUUSDm');
  const s1 = R.sig(w['2']);
  acc['3'] = {login: '3', role: 'M', server: 'x', enc: 'y', chartSym: 'XAUUSDm'}; acc['2'].master = '3';
  assert.equal(R.sig(R.desired(acc)['2']), s1);
  assert.match(R.startIni(w['2'], 'p', 'GOLD'), /Symbol=GOLD/);
});

test('suffix me galti se pura naam ho to chart me nahi', () => {
  const w = R.desired({'1': {login: '1', role: 'M', server: 's', enc: 'e', chartSym: 'XAUUSDc'}, '2': {login: '2', role: 'S', server: 's', enc: 'e', master: '1', cfg: {suffix: 'XAUUSDm'}}});
  assert.ok(!w['2'].chartCands.some(c => /XAUUSDXAUUSD|EURUSDXAUUSD/.test(c)));
  assert.ok(w['2'].chartCands.includes('XAUUSDm'));
});
