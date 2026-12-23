// 6 Dec: DD control tulna (user: DD sabse pehle). Sab "U" engine, EA v10.91 trail $0.20 ke saath.
const T = { trailStep: 0.2 };
module.exports = [
  { name: '0 v10.92 (bina 0.02)', eng: 'U', cfg: Object.assign({}, T) },
  { name: '1 v10.94 ABHI (2 SELL -> BUY 0.02)', eng: 'U', cfg: Object.assign({ u2: true }, T) },
  { name: '2 v10.94 + Basket SL -30', eng: 'U', cfg: Object.assign({ u2: true, bsl: 30 }, T) },
  { name: '3 v10.94 + bachaav 2 palataav', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 2 }, T) },
  { name: '4 v10.94 + bachaav 3 palataav', eng: 'U', cfg: Object.assign({ u2: true, defFlips: 3 }, T) },
  { name: '5 v10.94 + samay nikaas 12h (net >= -15)', eng: 'U', cfg: Object.assign({ u2: true, timeExitH: 12, timeExitUsd: 15 }, T) },
];
