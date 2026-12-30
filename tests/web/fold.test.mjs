// The hero story carried through every way of holding a foldable, in the middle of a battle.  node fold.test.mjs <url> <shots dir>
import pp from './quiet_browser.mjs'; import {mkdtempSync,rmSync} from 'node:fs'; import {tmpdir} from 'node:os';
const [url,out]=process.argv.slice(2), prof=mkdtempSync(tmpdir() + '/pg-fold-'), wait=ms=>new Promise(r=>setTimeout(r,ms));
const b=await pp.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,userDataDir:prof,args:['--use-angle=metal','--no-first-run']});
const p=await b.newPage(); let W=669,H=951; const set=async(w,h)=>{W=w;H=h;await p.setViewport({width:w,height:h,deviceScaleFactor:1,isMobile:true,hasTouch:true});await wait(1500)}; await set(W,H);
const st=()=>p.evaluate(()=>PG.state?JSON.parse(PG.state):{}), press=async k=>{for(let i=0;i<30;i++){const q=((await st()).buttons||{})[k];if(q){await p.touchscreen.tap(q[0]*W,q[1]*H);await wait(700);return}await wait(150)}console.log('missing',k)};
await p.goto(url + '?probe=1&all=1&sw=0');await p.waitForFunction('window.__ready===true',{timeout:90000});await wait(900);
await press('將星傳');await press('守夜人');await press('迎戰');await wait(2500);for(let i=0;i<8&&(await st()).talk;i++){await p.touchscreen.tap(W*.4,H*.4);await wait(250)}
let c=0,fails=0;for(const [w,h,t] of [[669,951,'inner'],[951,669,'inner-side'],[678,466,'outer-side'],[466,678,'outer'],[669,951,'inner-again']]){await set(w,h);const s=await st(),on=q=>q[0]>.02&&q[0]<.98&&q[1]>.02&&q[1]<.98;const good=s.screen==='REALM_PLAY'&&s.clock>=c&&s.skills.every(k=>on(k.slice(1)))&&on(s.home)&&on(s.purse)&&on(s.pause);fails+=!good;console.log(good?'PASS':'FAIL',t,s.screen,s.clock);c=s.clock;await p.screenshot({path:`${out}/tale-${t}.png`})}
console.log('FAILED',fails);await b.close();rmSync(prof,{recursive:true,force:true});process.exit(+(fails>0));
