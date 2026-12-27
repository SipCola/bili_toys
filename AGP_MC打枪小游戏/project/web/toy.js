'use strict';
const $ = id => document.getElementById(id);
const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
const safe = $('safe'), panel = $('panel'), bar = $('bar'), portrait = $('portrait');
const key = 'blockgunner_v2_' + location.pathname.replace(/index\.html$/, '');
const defaults = {best:0, muted:false, skin:0, rainbow:false, shared:false, triple:false, sensitivity:1, assist:true};
const charge = {minPrice:600};
let sdk, mode='', page='', ready=false, app=false, immersed=false, exited=false;
let uncertain=false, paid=false, profile, target, busy=false, generation=0, noticeTimer, local, syncing=false, pending=false;
let score=0, mult=1, submitted=false, rankVersion=0;
function notice(msg){
  $('toast').textContent=msg; $('toast').hidden=false;
  clearTimeout(noticeTimer);
  noticeTimer=setTimeout(()=> $('toast').hidden=true,3200);
}
function clean(d){
  const copy={...defaults};
  for(const k of Object.keys(copy)) if(typeof d?.[k]===typeof copy[k]) copy[k]=d[k];
  if(![0,1,2].includes(copy.skin) || (copy.skin===1&&!copy.rainbow)) copy.skin=0;
  return copy;
}
try{
  local=JSON.parse(localStorage.getItem(key));
  pending=!!local && localStorage.getItem(key+'_pending')==='1';
}catch{}
let data=clean(local);
const bridge=window.farmToy={
  cssWidth:innerWidth,cssHeight:innerHeight,safeLeft:0,safeTop:0,safeRight:0,safeBottom:0,
  touch:navigator.maxTouchPoints>0 || matchMedia('(pointer:coarse)').matches,
  blocked:true, command:'', pauseRequested:false, dirty:true,
  saveGame(best,muted){data.best=best; data.muted=muted; save()},
  scene(next,points,factor){
    mode=next; score=points; mult=factor;
    if(next==='END') submitted=false;
    if(!ready) return;
    home();
  }
};
// One horizontal strip shared by the HTML menu and the Godot HUD.
// Toy exposes safe insets but no capsule width. Keep a conservative corner clear.
function layoutStrip(){
  const width=innerWidth-bridge.safeLeft-bridge.safeRight;
  const height=innerHeight-bridge.safeTop-bridge.safeBottom;
  const unit=Math.max(.1,Math.min(width/1280,height/720));
  const gap=Math.round(Math.max(6,Math.min(14,unit*16)));
  const margin=Math.round(unit*24);
  const reserve=(app||bridge.touch)&&innerWidth>innerHeight?Math.max(0,132-bridge.safeRight):0;
  const top=innerWidth>innerHeight?gap:bridge.safeTop+gap;
  const clearance=reserve?Math.max(0,46-bridge.safeTop):0;
  panel.style.setProperty('--clearance',clearance+'px');
  const stripWidth=Math.max(1,width-2*margin-reserve);
  const stripHeight=Math.min(Math.max(34,unit*74),stripWidth/10.6,62);
  Object.assign(bridge,{stripLeft:bridge.safeLeft+margin,stripTop:top,stripWidth,stripHeight,stripGap:gap,dirty:true});
  Object.assign(bar.style,{left:margin+'px',top:(top-bridge.safeTop)+'px',width:stripWidth+'px',
    height:stripHeight+'px',gap:gap+'px',fontSize:Math.min(stripHeight*.39,stripWidth/23)+'px'});
}
layoutStrip();
function publish(){
  if(mode==="TITLE"&&!page&&bar.children.length) bar.lastElementChild.outerHTML=soundIcon();
  Object.assign(bridge,data,{skin:data.skin===2&&!paid?0:data.skin,dirty:true});
}
publish();
function save(){
  publish();
  try{localStorage.setItem(key,JSON.stringify(data));localStorage.setItem(key+'_pending','1')}catch{notice('本地空间不足，请保留当前页面')}
  pending=true;
  sync();
}
async function sync(){
  if(!pending || syncing || !sdk) return;
  syncing=true;
  while(pending){
    pending=false;
    try{await timed(sdk.setCloudStorage({farmV2:JSON.stringify(data)}))}
    catch{pending=true;break}
    if(!pending){try{localStorage.removeItem(key+'_pending')}catch{}}
  }
  syncing=false;
}
setInterval(sync,60000);
addEventListener('online',sync);
function timed(p,ms=9000){
  let timer;
  return Promise.race([p,new Promise((_,reject)=>timer=setTimeout(()=>reject(Error('连接超时')),ms))]).finally(()=>clearTimeout(timer));
}
function errorText(e){
  const code=e?.type || e?.code || e?.status || e?.message;
  return ({unsupported:'请在 B 站 App 正式版中使用',unauthorized:'请先登录 B 站',anonymous:'请先登录 B 站',denied:'请允许读取互动状态',video:'暂无活动视频',offline:'请在 B 站内打开',timeout:'连接超时'})[code] || '暂时无法获取，请重试';
}
function ok(r){if(r?.status!=='ok') throw r;return r.data}
function check(){if(!sdk) throw Error('offline')}
function btn(text,id,style=''){return '<button class="'+style+'" data-act="'+id+'">'+text+'</button>'}
function esc(value){
  const el=document.createElement('div'); el.textContent=String(value??'');return el.innerHTML;
}
function avatar(url){
  return /^((https:)?\/\/)([\w.-]+\.)?(hdslb\.com|bilibili\.com)\/[\w.@%/?=&-]+$/.test(url) ? '<img alt="" src="'+url+'">' : '<img alt="" src="./face.png">';
}
function show(id,title,body,close=true){
  bridge.canResume=id==="pause"&&portrait.hidden;page=id;panel.dataset.page=id;bridge.blocked=true;panel.hidden=false;
  panel.innerHTML='<article><header><h2>'+title+'</h2>'+(close?btn('关闭','close'):'')+'</header>'+body+'</article>';
  bar.hidden=true;
  panel.scrollTop=0;
}
function soundIcon(){
  const waves=data.muted?'M16 9l6 6m0-6-6 6':'M15 8q4 4 0 8M18 5q7 7 0 14';
  return '<button class="square" data-act="sound" aria-label="切换音效" aria-pressed="'+!data.muted+'"><svg viewBox="0 0 24 24"><path fill="currentColor" stroke="none" d="M2 8h4l6-5v18l-6-5H2z"/><path d="'+waves+'"/></svg></button>';
}
function home(){
  $('toast').hidden=true;
  generation++;
  page='';bar.hidden=false;panel.hidden=true;panel.replaceChildren();bar.innerHTML='';
  bridge.blocked=!portrait.hidden;
  const exit=(immersed||uncertain)?btn('退出沉浸','exit'):'';
  if(mode==='TITLE'){
    bar.innerHTML=btn(avatar(profile?.avatar)+'枪皮','skins')+btn('活动','events','gold')+btn('榜单','rank')+
      (exit?'<button class="square" data-act="exit" aria-label="退出沉浸" title="退出沉浸"><svg viewBox="0 0 24 24"><path d="M2 9h7V2M15 2v7h7M22 15h-7v7M9 22v-7H2"/></svg></button>':'')+soundIcon();
  }else if(mode==='PAUSE'){
    show('pause','已暂停','<div class="center">战斗已暂停，农场不会受到伤害</div><footer>'+btn('继续游戏','resume','gold')+btn('操作设置','settings')+'</footer><footer>'+btn('重新开始','start')+btn('返回主菜单','home')+exit+'</footer>',false);
  }else if(mode==='END'){
    show('end',bridge.won?'农场守住了！':'防线被突破',
      '<div class="center"><small>基础分 '+score/mult+' × '+mult+'</small><div class="score">'+score+'</div><div class="stats">'+
      [['最高分',data.best],['击退',bridge.kills],['爆头',bridge.heads],['生命',bridge.hp]].map(([label,n])=>'<div><small>'+label+'</small>'+n+'</div>').join('')+'</div>'+
      '<p>'+(submitted?'已提交本局成绩':'是否将本局成绩提交到总榜？')+'</p></div><footer>'+
      (submitted?btn('查看榜单','rank','gold'):btn('登上榜单','submit','gold')+btn('暂不上榜','skip'))+'</footer><footer>'+btn('再来一局','start')+btn('返回主菜单','home')+exit+'</footer>',false);
  }else if(!bridge.blocked) $('canvas').focus();
}
function pause(){
  if(mode==='BUILD'||mode==='FPS'){bridge.pauseRequested=true;bridge.dirty=true}
}
let screenState=null;
function renderScreenState(){
  const readout=$('screenState');
  if(!readout) return;
  if(!screenState){
    readout.textContent='尚未收到 B 站 App 的屏幕状态';
    return;
  }
  const {orientation,immersive,safeArea={}}=screenState;
  const direction={landscape:'横屏',portrait:'竖屏'}[orientation]||'方向未知';
  const modeText=immersive===true?'已开启':immersive===false?'已关闭':'未确认';
  readout.textContent=direction+' · 沉浸'+modeText+'　安全区 上 '+(safeArea.top??'—')+' / 下 '+(safeArea.bottom??'—')+' px';
}
async function readScreen(){
  const before=screenState;
  try{
    const result=await timed(sdk.getContainerState(),3000);
    if(before===screenState) container(result);
  }catch{
    if(before===screenState && $('screenState')) $('screenState').textContent='屏幕状态读取失败，请重试';
  }
}
function container(state){
  screenState=state;
  renderScreenState();
  app=true;
  const {top=0,left=0,right=0,bottom=0}=state.safeArea||{};
  Object.assign(bridge,{safeLeft:left,safeTop:top,safeRight:right,safeBottom:bottom,dirty:true});
  const insets=[top,right,bottom,left];
  layoutStrip();
  safe.style.inset=insets.map(n=>n+'px').join(' ');
  safe.style.setProperty('--insets',safe.style.inset);
  safe.style.setProperty('--safe-top',top+'px');
  safe.style.setProperty('--bleed',insets.map(n=>-n+'px').join(' '));
  if((immersed||uncertain)&&!state.immersive&&state.orientation==='portrait') exited=true;
  if(state.immersive) uncertain=false;
  immersed=!!state.immersive;
  if(immersed && state.orientation==='landscape') exited=false;
  if(exited) uncertain=false;
  portrait.hidden=!exited;
  if(exited){pause();bridge.blocked=true}
  else if(ready&&!page) bridge.blocked=false;
  if(ready&&['','pause','end'].includes(page)) home();
}
async function switchMode(on){
  try{
    await timed(sdk.setContainerMode({orientation:on?'landscape':'portrait',immersive:on}),4000);
    await wait(750);
    const matches=()=>immersed===on && screenState?.orientation===(on?'landscape':'portrait');
    if(!matches()||uncertain) await readScreen();
    if(!matches()) throw Error('timeout');
  }catch{
    if(on&&!immersed){uncertain=true;if(ready&&!page) home()}
    notice('未确认切换成功，可重试或使用系统导航')
  }
}
async function setupContainer(){
  if(!sdk) return;
  try{
    if(!await timed(sdk.isSupport('setContainerMode'),2500)) return;
    sdk.onContainerChange(container);
    container(await timed(sdk.getContainerState()));
    if(!exited&&(!immersed||screenState.orientation!=='landscape')) switchMode(true);
  }catch{}
}
$('back').onclick=()=>switchMode(true);
function boot(){
  ready=true;home();
  if(!local && sdk) askImport();
  else events();
}
function askImport(message='本机没有记录，是否恢复云端枪皮和最高分？'){
  show('import','欢迎来到农场','<p>'+message+'</p><footer>'+btn('导入云存档','import','gold')+btn('开新档','new')+'</footer>',false);
}
async function restore(){
  show('import','正在读取存档…','',false);
  try{
    const r=await timed(sdk.getCloudStorage(['farmV2']));
    if(r.farmV2) data=clean(JSON.parse(r.farmV2));
    save(); events();
  }catch(e){askImport(errorText(e)+'，可以重试或开新档。')}
}
async function findVideo(){
  if(target) return target;
  const end=Math.floor(Date.now()/1000);
  let start=end-365*86400;
  const videos=new Map();
  while(true){
    const r=await sdk.getAuthorVideoRange({start,end});
    for(const v of r.items) videos.set(v.bvid,v);
    if(!r.hasMore) break;
    const next=r.items.at(-1)?.publishTime;
    if(!(next>start)) throw Error('pagination');
    start=next;
  }
  const sorted=[...videos.values()].sort((a,b)=>b.publishTime-a.publishTime);
  for(let i=0;i<sorted.length;i+=50){
    const batch=sorted.slice(i,i+50);
    const {items}=await sdk.getAuthorVideos({videos:batch.map(({bvid})=>({bvid}))});
    for(const v of batch){
      const item=items.find(x=>(x.bvid||x.ref?.bvid||x.data?.bvid)===v.bvid);
      if(item?.status==='not_found') continue;
      const info=ok(item);
      const desc=info.desc??info.description;
      if(typeof desc!=='string') throw Error('description');
      if(desc.includes('【方块枪手】')) return target=v.bvid;
    }
  }
  throw Error('video');
}
async function triple(){
  const bvid=await findVideo();
  const r=await sdk.getVideoUserActions({videos:[{bvid}]});
  const entry=r.items.find(x=>x.bvid===bvid);
  if(entry?.status!=='ok') throw entry;
  return entry.liked===true && entry.coinCount>=1 && entry.favorited===true;
}
function grant(name){
  if(data[name]) return;
  data[name]=true;
  if(name==='rainbow') data.skin=1;
  save();
}
async function query(name){
  if(data[name]) return true;
  check();
  if(name==='rainbow'){
    const following=ok(await sdk.getAuthorRelation()).isFollowing;
    if(typeof following!=='boolean') throw Error('relation');
    return following;
  }
  if(name==='shared') {if(!await sdk.isSupport('share')) throw Error('unsupported');return false}
  if(name==='triple') return triple();
  return ok(await sdk.getChargeUnlock(charge)).unlocked===true;
}
const items=[
 ['rainbow','关注 UP 主','炫彩枪皮 · 自动装备','去关注'],
 ['shared','分享游戏','打开分享面板，每局阳光 +200','去分享'],
 ['triple','一键三连','同一活动视频点赞、投币、收藏，得分 ×3','去三连'],
 ['paid','包月充电','月档 ≥ 6 元有效期内可用熔岩枪皮','去充电']
];
let querying;
async function events(){
  const ticket=++generation;
  show('events','农场活动','<p class="wait">正在核对奖励…</p>');
  querying ??= Promise.allSettled(items.map(([name])=>timed(query(name))));
  const results=await querying;
  querying=null;
  if(ticket!==generation && page==='events') return;
  const rows=items.map(([name,title,desc,action],i)=>{
    const r=results[i], failed=r.status==='rejected';
    if(name==='paid'){paid=r.value===true;publish()}
    else if(r.value) grant(name);
    const button=r.value?'<button disabled>'+(i===3?'已解锁':'已领取')+'</button>':btn(failed?'重试':action,failed?'events':name,failed?'':'gold');
    return '<div class="row"><div>'+title+'<small>'+desc+(failed?' · '+errorText(r.reason):'')+'</small></div>'+button+'</div>';
  });
  if(page==='events'&&ticket===generation) show('events','农场活动',rows.join('')+'<footer>'+btn('刷新状态','events')+btn('管理枪皮','skins')+btn('返回菜单','close','gold')+'</footer>');
}

function skins(){
  const rows=['原装 · 冰蓝','炫彩 · 流光','熔岩 · 余烬'].map((name,i)=>{
    const locked=[false,!data.rainbow,!paid][i];
    return '<div class="row"><i class="swatch s'+i+'"></i><div>'+name+'</div>'+
      (locked?btn('去活动','events'):i===bridge.skin?'<button disabled>装备中</button>':btn('装备','skin'+i,'gold'))+'</div>';
  });
  show('skins','枪皮管理',rows.join('')+'<footer>'+(profile?avatar(profile.avatar)+esc(profile.nickname):btn('授权显示头像昵称','profile'))+'</footer>');
}
function settings(){
  show('settings','操作设置','<div class="row"><div>滑动灵敏度</div>'+btn('−','minus')+Math.round(data.sensitivity*100)+'%'+btn('＋','plus')+'</div><footer>'+btn('辅助瞄准 '+(data.assist?'开':'关'),'assist')+btn('音效 '+(data.muted?'关':'开'),'mute')+'</footer>'+
    (app?'<footer><small id="screenState" aria-live="polite"></small>'+btn('刷新','readScreen')+'</footer>':''));
  if(app){renderScreenState();readScreen()}
}
async function ranks(expected){
  const id=++rankVersion;
  show('rank','守卫总榜','<p class="wait">正在获取排名…</p>');
  try{
    check();
    const [list,mine]=await timed(Promise.all([sdk.getRankList({board:1,period:'all',limit:50}),sdk.getMyRank({board:1,period:'all'})]));
    if(page!=='rank'||id!==rankVersion) return;
    if(expected!=null&&(!mine.ranked||mine.score<expected)) throw Error('cache');
    const rows=list.map(r=>'<div class="row"><b>#'+Number(r.rank)+'</b>'+avatar(r.avatar)+'<div>'+esc(r.nickname)+'</div>'+Number(r.score)+'</div>');
    show('rank','守卫总榜 · 前 50','<div class="ranks">'+(rows.join('')||'还没有玩家上榜')+'</div><footer>我的排名　'+(mine.ranked?'#'+mine.rank+'　'+mine.score+' 分':'暂未上榜')+btn('刷新','rank')+'</footer>');
  }catch(e){
    if(page==='rank'&&id===rankVersion) show('rank','守卫总榜','<p>'+(e?.message==='cache'?'成绩同步中，请稍后刷新':errorText(e))+'</p>'+btn('重新加载','rank'));
  }
}
async function submit(){
  check();
  if(submitted) return;
  show('sending','正在提交成绩…','',false);
  let result;
  try{result=await timed(sdk.submitScore({board:1,score}),30000)}
  catch(e){home();throw e}
  submitted=true;
  show('sent','上榜成功','<p>历史最高 '+result.score+' 分，正在更新榜单…</p>');
  setTimeout(()=>{if(page==='sent') ranks(result.score)},5100);
}
async function action(id){
  if(id==='close'){home();return}
  if(id==='sound'){bridge.command='sound';bridge.dirty=true;return}
  if(id==='exit'){pause();switchMode(false);return}
  if(id==='rank'){ranks();return}
  if(busy) return;
  if(['resume','home','start'].includes(id)){
    bridge.command=id;bridge.dirty=true;return;
  }
  if(id==='skip'){show('done','本局得分 '+score,'<footer>'+btn('再来一局','start','gold')+btn('返回主菜单','home')+'</footer>');return}
  if(id==='settings'){settings();return}
  if(id==='readScreen'){readScreen();return}
  if(['assist','mute','plus','minus'].includes(id)){
    if(id==='assist') data.assist=!data.assist;
    else if(id==='mute') data.muted=!data.muted;
    else data.sensitivity=Math.max(.4,Math.min(2,data.sensitivity+(id==='plus' ? 0.1 : -0.1)));
    save();settings();return;
  }
  if(id==='new'){save();events();return}
  if(id==='import'){restore();return}
  if(id==='events'){events();return}
  if(id==='skins'){skins();return}
  if(/^skin[012]$/.test(id)){
    const index=+id.at(-1);
    if([true,data.rainbow,paid][index]){data.skin=index;save();skins()}
    return;
  }
  busy=true;
  try{
    check();
    if(id==='submit') await submit();
    if(id==='profile'){profile=await timed(sdk.getUserProfile(),30000);if(page==='skins') skins()}
    if(id==='rainbow') await timed(sdk.navigate({type:'space',id:'317332005'}));
    if(id==='triple'&&target) await timed(sdk.navigate({type:'video',id:target}));
    if(id==='shared'&&!data.shared){
      await timed(sdk.share({path:'index.html'}));
      grant('shared');notice('已打开分享面板，每局额外 200 阳光已领取');
      if(page==='events') events();
    }
    if(id==='paid') await timed(sdk.openChargePanel(charge));
  }catch(e){notice(errorText(e))}
  finally{busy=false}
}
safe.addEventListener('click',e=>{
  const id=e.target.closest('[data-act]')?.dataset.act;
  if(id) action(id);
});
document.addEventListener('visibilitychange',()=>{
  if(document.hidden){pause();return}
  sync();
  if(page==='events') events();
  else if(paid) query('paid').then(value=>{paid=value;publish()}).catch(()=>{paid=false;publish()});
  if(app) sdk.getContainerState().then(container).catch(()=>{});
});
window.addEventListener('blur',pause);
window.addEventListener('resize',()=>{
  Object.assign(bridge,{cssWidth:innerWidth,cssHeight:innerHeight,dirty:true});
  layoutStrip();
  if(app) sdk.getContainerState().then(container).catch(()=>{});
});
function setupSDK(){
  if(sdk || !window.toy) return;
  sdk=window.toy;
  sync();
  if(!ready) setupContainer();
  if(ready&&page==='events') events();
  try{
    sdk?.onChargeUnlockChange(r=>{
      paid=r.status==='ok'&&r.data.unlocked===true;
      publish();
      if(page==='events') events();
      if(page==='skins') skins();
    });
  }catch{}
}

