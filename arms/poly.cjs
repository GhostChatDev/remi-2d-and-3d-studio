// curves to points, once, for the painter
const {A,RAMPS}=require('./arms.js'),fs=require('fs');
const flat=(d)=>{const t=d.match(/[MLCZ]|-?\d+(\.\d+)?/g),out=[];let i=0,c='',p=[0,0];const n=()=>+t[i++];while(i<t.length){if(/[MLCZ]/.test(t[i]))c=t[i++];if(c==='Z')break;if(c==='M'||c==='L'){p=[n(),n()];out.push(p);if(c==='M')c='L'}else{const a=[n(),n()],b=[n(),n()],e=[n(),n()];for(let k=1;k<=10;k++){const u=k/10,v=1-u;out.push([0,1].map(q=>v*v*v*p[q]+3*v*v*u*a[q]+3*v*u*u*b[q]+u*u*u*e[q]))}p=e}}return out};
const o={};for(const k in A)o[k]={name:A[k].name,who:A[k].who,parts:A[k].parts.map(p=>({r:p.r,p:flat(p.d).map(q=>q.map(v=>+v.toFixed(2))),line:(p.line||[]).map(d=>flat(d).map(q=>q.map(v=>+v.toFixed(2))))}))};
fs.writeFileSync('arms.json',JSON.stringify({arms:o,ramps:RAMPS}));
