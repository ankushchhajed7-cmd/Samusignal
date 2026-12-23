// 6 Dec: asli BTCUSDm spread 640 point = $6.40 (0.064). Sab mukhya variant.
const T = { trailStep: 0.2 };
module.exports = [
  { name: '0 v10.92', eng: 'U', cfg: Object.assign({}, T) },
  { name: '1 v10.94 ABHI', eng: 'U', cfg: Object.assign({ u2: true }, T) },
  { name: '3 bachaav 2 (sirf naye band)', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 2 }, T) },
  { name: '9 bachaav 2 + TAALA', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 2, defLock: true }, T) },
  { name: '10 bachaav 2 + TAALA, todna $6', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 2, defLock: true, defBreak: 6 }, T) },
  { name: '11 bachaav 3 + TAALA', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 3, defLock: true }, T) },
  { name: '5 samay nikaas 12h', eng: 'U', cfg: Object.assign({ u2: true, timeExitH: 12, timeExitUsd: 15 }, T) },
];
