// 6 Dec user: BUY taraf bhi SELL jaisa (main BUY + pehla SELL pakke, dono taraf $3 seedhi +$1 lock)
const T = { trailStep: 0.2 };
module.exports = [
  { name: '1 v10.94 ABHI', eng: 'U', cfg: Object.assign({ u2: true }, T) },
  { name: 'S aapka naya: dono taraf seedhi (sym)', eng: 'U', cfg: Object.assign({ sym: true }, T) },
];
