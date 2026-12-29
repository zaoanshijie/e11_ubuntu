const {JSDOM}=require('jsdom'), assert=require('node:assert/strict')
const html=require('fs').readFileSync('e11panel/app/server/index.html','utf8')
let cfg={music:'Music',photo:'Photos/E11',video:'Videos/E11',mode:'顺序播放',step:3,answer:'拍照'}
let state={track:'',playing:false,volume:128,services:{},cfg},calls=[]
const dom=new JSDOM(html,{url:'http://localhost/',runScripts:'dangerously',beforeParse(w){
 w.HTMLDialogElement.prototype.showModal=function(){this.open=true}
 w.HTMLDialogElement.prototype.close=function(){this.open=false}
 w.URL.revokeObjectURL=()=>{}
 w.fetch=async (url,params)=>{
 const {op,value,kind}=JSON.parse(params.body);calls.push(op)
 if(op==='folder')cfg[kind]=value
 if(op==='play'){state.track=value;state.playing=true}
 if(op==='record')state.rec=1
 if(op==='finish')state.rec=0
 return {ok:true,json:async()=>structuredClone(op==='list'?{files:['测试.mp3','Second.wav'],dirs:['Music','子目录']}:op==='state'?state:{})}
 }
}})
const d=dom.window.document,id=i=>d.getElementById(i),wait=()=>new Promise(r=>setTimeout(r,35))
;(async()=>{
 id('pin').value='mock'
 id('login').requestSubmit()
 await wait()
 assert(!id('app').hidden)
 assert.equal(id('tracks').children.length,2)
 id('tracks').firstChild.click();await wait()
 assert.equal(id('title').textContent,'测试.mp3')
 id('tabcamera').click()
 assert(!id('camera').hidden)
 id('record').click();await wait()
 assert.equal(id('record').textContent,'停止录像')
 id('record').click();await wait()
 await dom.window.browse('photo')
 id('dirs').lastChild.click();await wait()
 id('newdir').value='照片';id('useDir').click();await wait()
 assert.equal(cfg.photo,'Photos/E11/子目录/照片')
 id('tabbuttons').click();assert.equal(id('services').children.length,6)
 id('answer').value='下一首';id('answer').onchange();await wait()
 assert(calls.includes('answer'))
 console.log('PASS',calls)
})().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>dom.window.close())
