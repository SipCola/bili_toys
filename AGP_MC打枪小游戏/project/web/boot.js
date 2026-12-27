'use strict';
let percent=0;
function progress(n){
  percent=Math.max(percent,n);
  $('fill').style.width=percent+'%';
  $('percent').textContent='正在装配防线　'+percent+'%';
}
function failure(err){
  console.error(err);
  $('percent').textContent='加载失败，请检查网络和 WebGL 支持';
  const retry=document.createElement('button');
  retry.textContent='重新加载';
  retry.onclick=()=>location.reload();
  $('load').firstElementChild.append(retry);
}
async function run(){
  const config=CONFIG_JSON;
  const engine=new Engine(config);
  const start=engine.startGame({canvas:$('canvas'),onProgress:(n,t)=>{if(t>0)progress(Math.min(96,Math.floor(96*n/t)))}});
  const loaded=Promise.race([new Promise(resolve=>{
    if(window.toy) resolve();
    else {
      const script=document.querySelector('script[async]');
      script.addEventListener('load',()=>{setupSDK();resolve()});
      script.addEventListener('error',resolve);
    }
  }), wait(3500)]).then(setupSDK);
  await Promise.all([timed(start,90000),loaded]);
  for(let i=0;i<200&&!mode;i++) await wait(50);
  if(!mode) throw Error('启动超时');
  progress(100);
  await wait(180);
  $('load').hidden=true;
  boot();
}
run().catch(failure);
