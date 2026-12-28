// only the 3D page, for trying: node three_build.cjs <repo> <out> <work>
const [,,repo,out,work]=process.argv; process.argv=[process.argv[0],process.argv[1],'--out',out,'--work',work]; const fs=require('fs'),path=require('path');fs.mkdirSync(work,{recursive:true});fs.mkdirSync(out,{recursive:true});
const b=require(path.join(repo,'web/remi/tools/build.js')); b.makeThree(); fs.cpSync(path.join(repo,'web/remi/page'),out,{recursive:true}); b.layThree(); console.log('done');
