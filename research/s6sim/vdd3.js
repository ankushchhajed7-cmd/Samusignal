const T = { trailStep: 0.2, u2: true };
module.exports = [
  { name: '1 v10.94 ABHI', eng: 'U', cfg: Object.assign({}, T) },
  { name: '3 bachaav 2 palataav (sirf naye trade band)', eng: 'U', cfg: Object.assign({ defFlips: 2 }, T) },
  { name: '9 bachaav 2 palataav + TAALA (lot barabar)', eng: 'U', cfg: Object.assign({ defFlips: 2, defLock: true }, T) },
  { name: '10 bachaav 2 palataav + TAALA, todna $6', eng: 'U', cfg: Object.assign({ defFlips: 2, defLock: true, defBreak: 6 }, T) },
  { name: '11 bachaav 3 palataav + TAALA', eng: 'U', cfg: Object.assign({ defFlips: 3, defLock: true }, T) },
];
