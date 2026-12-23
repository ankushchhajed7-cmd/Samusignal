// sym niyam chhota test: 100 -> 96.5 -> 104.5 -> 103.9 -> 100 (spread 0)
const U = require('./s6u.js');
function mk(pr){const n=pr.length,T=[],O=[],H=[],L=[],C=[];let p=pr[0];pr.forEach((x,i)=>{T.push(i*60);O.push(p);C.push(x);H.push(Math.max(p,x));L.push(Math.min(p,x));p=x});return{T,O,H,L,C,n}}
const path=[100,96.5,104.5,103.9,100];
for(let k=2;k<=path.length;k++){const r=U.runCycle(mk(path.slice(0,k)),0,1,Object.assign({},U.BASE,{spread:0,sym:true,trailStep:0.2,maxHours:1}));console.log('bhaav',path[k-1],r.kind,'net',r.pl.toFixed(2),'trades',r.used)}
