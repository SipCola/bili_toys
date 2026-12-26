'use strict';
const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'})[c]);
const icons = {
 folder:'M3 6a2 2 0 0 1 2-2h5l3 3h6a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM3 10h18',
 search:'M21 21l-5-5 M18 10.5a7.5 7.5 0 1 1-15 0 7.5 7.5 0 1 1 15 0',
 filter:'M4 7h9m4 0h3M4 17h3m4 0h9M17 7a2 2 0 1 1-4 0 2 2 0 1 1 4 0M11 17a2 2 0 1 1-4 0 2 2 0 1 1 4 0',
 plus:'M5 12h14M12 5v14',x:'M6 6l12 12M18 6 6 18',list:'M4 6h1m4 0h11M4 12h1m4 0h11M4 18h1m4 0h11',
 grid:'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
 settings:'M12 2 4 6v12l8 4 8-4V6z M16 12a4 4 0 1 1-8 0 4 4 0 1 1 8 0',
 approved:'M3 8h18v12H3zM2 4h20v4H2zM9 12h6',
 pending:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0M12 7v5l3 2',
 review:'M8 5H4v16h16V5h-4M8 3h8v4H8zM8 14l3 3 5-6',
 failed:'M12 3 2 20h20zM12 9v4m0 3v.3',trash:'M3 6h18M6 6l1 15h10l1-15M10 3h4m-4 7v7m4-7v7',
 refresh:'M20 10a8 8 0 0 0-14-4L3 9m0-6v6h6M4 14a8 8 0 0 0 14 4l3-3m0 6v-6h-6',
 images:'M3 4h18v16H3zM3 16l5-5 6 6 3-3 4 4M16 8h.2',
 videos:'M3 5h13v14H3zM16 10l5-3v10l-5-3',
 music:'M9 17V6l11-3v12M9 17a3 3 0 1 1-6 0 3 3 0 1 1 6 0M20 15a3 3 0 1 1-6 0 3 3 0 1 1 6 0',
 audio:'M3 10v4m4-8v12m5-15v18m5-15v12m4-8v4', models:'M12 2 3 7v10l9 5 9-5V7zM3 7l9 5 9-5m-9 5v10'
};
function icon(name,size=18){
 return `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="${icons[name]}"/></svg>`;
}
$$('[data-i]').forEach(el=>el.innerHTML=icon(el.dataset.i));
icons.rejected=icons.x;
const names={approved:'已入库',pending:'待预标记',review:'待审核',rejected:'未通过',failed:'识别失败',trash:'回收站'};
const types={'':'全部',images:'图片',videos:'视频',audio:'音效',music:'音乐',models:'模型'};
const hints={
 pending:'在仓库根目录让 Harness 执行 .\\assets_library\\agent_assets.cmd --start 识别素材。提交草稿后到「待审核」确认。',
 review:'点击素材预览和修改资料，或勾选多条确认。通过后才会进入项目检索结果。',
 failed:'点击查看原因，修正资料或重新送交 Harness 识别。',
 trash:'回收站保留原文件与资料。恢复后将回到移入前的状态。'
};
let status='approved',kind='',offset=0,items=[],total=0,summary={},stamp,active,job=false,version=0;
let selected=new Set(),timer,searchTimer;
const limit=24;
const drawer=$('#drawer'),modal=$('#modal');
function toast(message,error=false){
 clearTimeout(timer);
 const el=$('#toast');
 (document.querySelector('dialog[open]')||document.body).append(el);
 el.textContent=message;el.classList.toggle('error',error);el.hidden=false;
 timer=setTimeout(()=>el.hidden=true,error?9000:3600);
}
async function api(url,payload){
 const opts=payload===undefined?{}:{method:'POST',headers:{'X-Library':'review'}};
 if(payload instanceof FormData) opts.body=payload;
 else if(payload!==undefined){opts.headers['Content-Type']='application/json';opts.body=JSON.stringify(payload)}
 const res=await fetch('/api/'+url,opts);
 const data=await res.json();
 if(!res.ok)throw new Error(data.error||'请求失败，请核对资料或检查本地服务');
 return data;
}
async function task(fn){
 if(job)return;
 job=true;
 try{await fn()}catch(e){toast(e.message,true)}finally{job=false}
}
function side(k){
 return `<button class="side ${status===k?'active':''}" data-state="${k}">${icon(k)}${names[k]}<span>${summary.counts?.[k]??0}</span></button>`;
}
function menus(){
 $('#queues').innerHTML='<h3>素材库</h3>'+side('approved')+'<h3>处理队列</h3>'+['pending','review','rejected','failed'].map(side).join('')+'<h3>其他</h3>'+side('trash');
 $('#types').innerHTML=Object.keys(types).map(k=>`<button data-kind="${k}" class="${kind===k?'active':''}">${k?icon(k,16):''}${types[k]}</button>`).join('');
 $('#title').textContent=names[status];
 $('#query').placeholder=status==='approved'?'描述想找的画面、声音或情绪…':'搜索文件名、标题或标签…';
 $('#model').textContent=summary.model?'本地模型 · 已就绪':'本地模型未安装';
 $('.health').classList.toggle('off',!summary.model);
 $('#queueTip').textContent=hints[status]||'';
 $('#queueTip').hidden=!hints[status];
 $('#files').accept=summary.formats?.join(',')||'';
}
function reset(){offset=0;$('#query').value=$('#tag').value=$('#emotion').value='';kind='';$('#filters').hidden=true;$('#filter').classList.remove('active')}
function go(k){status=k;reset();load()}
$('#queues').onclick=e=>{const b=e.target.closest('button');if(b)go(b.dataset.state)};
$('#types').onclick=e=>{const b=e.target.closest('button');if(b){kind=b.dataset.kind;offset=0;load()}};
async function load(){
 const rev=++version;
 selected.clear();
 const params=new URLSearchParams({status,kind,q:$('#query').value,tag:$('#tag').value,emotion:$('#emotion').value,offset,limit});
 try{
  const [state,data]=await Promise.all([api('stats'),api('items?'+params)]);
  if(rev!==version)return;
  summary=state;stamp=state.updated;items=data.items;total=data.total;
  if(!items.length&&offset>0){offset=Math.max(0,offset-limit);return load()}
  menus();render();workflow();
 }catch(e){toast(e.message,true)}
}
function duration(sec){return Math.floor(sec/60)+':'+String(Math.floor(sec%60)).padStart(2,'0')}
function bytes(n){return n>1048576?(n/1048576).toFixed(1)+' MB':Math.ceil(n/1024)+' KB'}
function media(x){return [types[x.kind],x.width&&x.width+' × '+x.height,x.duration&&duration(x.duration),bytes(x.size)].filter(Boolean)}
function card(x){
 const cover=x.previews.find(p=>p.startsWith('cover.'));
 const tags=[...x.emotion,...x.tags].slice(0,4).map((v,i)=>`<span class="${i<x.emotion.length?'mood':''}">${esc(v)}</span>`).join('');
 return `<article class="card" tabindex="0" data-id="${x.id}">
 <input type="checkbox" aria-label="选择 ${esc(x.name)}">
 <div class="preview ${x.kind}">${cover?`<img loading="lazy" alt="" src="/file/${x.id}/${cover}">`:icon(x.kind,38)}<b>${x.duration?duration(x.duration):types[x.kind]}</b></div>
 <div class="caption"><strong title="${esc(x.name)}">${esc(x.name)}</strong><small>${esc(x.error||media(x).join(' · '))}</small>
 ${tags?`<div class="chips">${tags}</div>`:''}</div></article>`
}

function render(){
 $('#count').textContent=total+' 项';
 $('#cards').innerHTML=items.map(card).join('');
 $('#empty').hidden=!!total;
 if(!total){
  const filtered=kind||$('#query').value||$('#tag').value||$('#emotion').value;
  const queue=summary.counts.review?'review':summary.counts.pending?'pending':null;
  const empty=status==='approved'&&!summary.counts.total;
  $('#empty h2').textContent=filtered?'没有匹配的素材':empty?'把素材拖到这里':'暂无'+names[status]+'素材';
  $('#empty p').textContent=filtered?'试试其他描述，或减少筛选条件。':empty?'可同时拖入多个文件夹，自动筛选图片、视频、声音和模型。':status==='approved'?'审核通过的素材会出现在这里。':'可以拖入新素材，或切换到其他队列。';
  const b=$('#empty button');
  b.className='primary';
  b.textContent=filtered?'清除筛选':status==='approved'&&queue?'查看'+names[queue]:'选择文件';
  b.onclick=()=>filtered?go(status):status==='approved'&&queue?go(queue):pick();
 }
 $('#pages').innerHTML=total>limit?`<button id="back" ${offset===0?'disabled':''}>上一页</button>${1+offset/limit} / ${Math.ceil(total/limit)}<button id="next" ${offset+limit>=total?'disabled':''}>下一页</button>`:'';
 if($('#back')){
  $('#back').onclick=()=>{offset-=limit;load();scrollTo(0,0)};
  $('#next').onclick=()=>{offset+=limit;load();scrollTo(0,0)};
 }
 batch();
}
function batch(){
 const n=selected.size;
 $('#batch').hidden=!items.length;
 const operation=status==='review'?'<button data-do="retry">退回识别</button><button class="primary" data-do="approve">批量通过</button>':status==='failed'?'<button data-do="retry">重新识别</button>':'';
 $('#batch').innerHTML=`<label class="row"><input id="all" type="checkbox" ${n&&n===items.length?'checked':''}>${n?'已选 '+n+' 项':'选择本页'}</label>
 <div class="row">${n?(status==='trash'?'<button data-do="restore">恢复</button>':'<button data-do="trash" class="danger">移入回收站</button>'+operation):''}</div>`;
 $('#all').indeterminate=n>0&&n<items.length;
 $('#all').onchange=e=>{selected=new Set(e.target.checked?items.map(i=>i.id):[]);batch()};
 $$('.card').forEach(el=>{
  const yes=selected.has(el.dataset.id);
  el.querySelector('input').checked=yes;el.classList.toggle('selected',yes);
 });
}
$('#cards').onclick=e=>{
 const card=e.target.closest('.card');if(!card)return;
 const id=card.dataset.id;
 if(e.target.type==='checkbox'){if(selected.has(id))selected.delete(id);else selected.add(id);batch()}
 else task(()=>openItem(id));
};
$('#cards').onkeydown=e=>{if(e.key==='Enter'&&e.target.dataset.id)task(()=>openItem(e.target.dataset.id))};
const rowRef=x=>({id:x.id,version:x.version});
async function change(action,rows){
 if(rows.length>1&&action==='approve'&&!confirm('确认将所选 '+rows.length+' 条草稿正式入库？'))return;
 const result=await api('edit/'+action,rows);
 if(result.results.length){
  if(drawer.open)drawer.close();
  await load();
 }
 if(result.errors.length)toast('成功 '+result.results.length+' 条，失败 '+result.errors.length+' 条\n'+result.errors.slice(0,4).join('\n'),true);
 else toast('已'+({approve:'审核入库',trash:'移入回收站',restore:'恢复',retry:'退回待识别队列',update:'保存至待审核'})[action]+' · '+rows.length+' 项');
}
$('#batch').onclick=e=>{
 const op=e.target.dataset.do;
 if(op)task(()=>change(op,items.filter(x=>selected.has(x.id)).map(rowRef)));
};
function field(name,title,value){
 return `<label>${title}<input name="${name}" value="${esc(value)}"></label>`
}
async function openItem(id){
 active=await api('item/'+id);
 const x=active, base='/file/'+id+'/', file=base+'original', cover=x.previews.find(p=>p.startsWith('cover.'));
 const listen=x.previews.includes('listen.mp3');
 const trashed=x.status==='trash';
 const editable=x.kind==='audio'||x.kind==='music';
 let content=cover?`<img src="${base+cover}" alt="预览">`:icon(x.kind,64);
 if(x.kind==='videos')content=`<video src="${file}" poster="${cover?base+cover:''}" controls preload="metadata"></video>`;
 if(editable)content+=`<audio controls src="${file}" preload="metadata"></audio>`;
 const actions=trashed?'<button class="primary" data-do="restore">恢复素材</button>':
  '<button data-do="trash" class="danger">移入回收站</button>'+
  (['review','failed','rejected'].includes(x.status)?'<button data-do="retry">重新识别</button>':'')+
  (x.status!=='approved'?'<button data-do="update">存草稿</button>':'')+
  '<button data-do="approve" class="primary">'+(x.status==='approved'?'保存更改':'审核通过')+'</button>';
 $('#details').innerHTML=`<figure>${content}</figure>
 ${listen?`<details><summary>试听音轨（前 45 秒）</summary><audio controls src="${base}listen.mp3"></audio></details>`:''}
 <div class="meta">${[x.id,names[x.status],...media(x)].map(v=>`<span class="pill">${esc(v)}</span>`).join('')}</div>
 <p>原文件　<a href="${file}" target="_blank" rel="noopener">${esc(x.original)}</a></p>
 ${x.error||x.preview_warning?`<p class="warning">${esc(x.error||x.preview_warning)}</p>`:''}
 <form id="fields"><fieldset style="border:0;margin:0;padding:0;min-width:0" ${trashed?'disabled':''}>
 <div class="row">${field('name','名称',x.name)}<label style="flex:0 0 105px">类型<select name="kind">${(editable?['audio','music']:[x.kind]).map(k=>`<option value="${k}" ${k===x.kind?'selected':''}>${types[k]}</option>`).join('')}</select></label></div>
 <label>内容说明<textarea rows="3" name="description" placeholder="描述画面、声音、动作和适用场景">${esc(x.description)}</textarea></label>
 ${field('emotion','情绪 · 多项用逗号分隔',x.emotion.join('，'))}
 ${field('tags','标签 · 多项用逗号分隔',x.tags.join('，'))}
 <div class="row">${field('source','来源（可选）',x.source)}${field('license','授权信息（可选）',x.license)}</div>
 </fieldset></form>
 <details><summary>本地文件与使用记录（${x.uses.length}）</summary><p>${esc(x.file)}</p>${x.uses.map(u=>`<p>${esc(u.project)} · ${esc(u.target)}<br>${esc(u.created)}</p>`).join('')}</details>
 <div class="actions">${session?reviewActions():actions}</div>`;
 $('#fields').onsubmit=e=>e.preventDefault();
 $('#details .actions').onclick=e=>{
   if(!e.target.dataset.do)return;
   const payload={...rowRef(x),...Object.fromEntries(new FormData($('#fields')))};
   task(()=>session?decide(e.target.dataset.do,payload):change(e.target.dataset.do,[payload]));
 };
 drawer.classList.toggle('reviewMode',!!session);
 setupCard(x);
 if(!drawer.open)drawer.showModal();
 drawer.scrollTop=0;
}
drawer.onclose=()=>{if(drawer.open)return;$('#details').replaceChildren();active=null;if(session){session=null;load()}};
$$('.close').forEach(b=>b.onclick=()=>b.closest('dialog').close());

function pick(){if(!job)$('#files').click()}
$('#add').onclick=pick;
$('#addFolder').onclick=()=>{if(!job)$('#folders').click()};
for(const field of [$('#files'),$('#folders')]){
 field.onchange=()=>{prepare([...field.files].map(file=>({file,path:file.webkitRelativePath||file.name})));field.value=''};
}

function skipPart(name){
 return (summary.skip_prefixes||['.','~$']).some(prefix=>name.startsWith(prefix)) ||
        (summary.skip_dirs||[]).includes(name.toLowerCase());
}
async function readEntry(entry,batch){
 if(skipPart(entry.name)){batch.skipped++;return}
 try{
  if(entry.isFile){
   const file=await new Promise((ok,fail)=>entry.file(ok,fail));
   batch.files.push({file,path:entry.fullPath});
  }else if(entry.isDirectory){
   const reader=entry.createReader();
   // Chromium may return only 100 children per read.
   while(true){
    const chunk=await new Promise((ok,fail)=>reader.readEntries(ok,fail));
    if(!chunk.length)break;
    for(const child of chunk)await readEntry(child,batch);
   }
  }
 }catch(e){batch.errors.push(entry.fullPath+' · '+e.message)}
}
async function prepare(files,skipped=0,errors=[]){
 if(job)return;
 let formats;
 try{
  const response=await fetch('/formats.json',{cache:'no-store'});
  if(!response.ok)throw new Error();
  formats=await response.json();
 }catch{toast('无法加载文件类型，请重新打开素材库。',true);return}
 const byExtension=new Map();
 for(const [type,extensions] of Object.entries(formats)){
  for(const ext of extensions)byExtension.set('.'+ext,type);
 }
 const keep=[];
 for(const {file,path} of files){
  const ext=file.name.slice(file.name.lastIndexOf('.')).toLowerCase();
  const type=byExtension.get(ext);
  if(file.size>0&&type&&!path.split('/').some(skipPart))keep.push({file,path,type,ext});
 }
 skipped+=files.length-keep.length;
 modal.showModal();
 $('#modalTitle').textContent='批量导入';
 $('#body').innerHTML=`<h3>可导入 ${keep.length} 个文件</h3>
 <p>按后缀自动分类。跳过 ${skipped} 项，导入时按内容去重，保留源文件。</p>
 ${errors.length?`<p class="warning">读取失败 ${errors.length} 项</p>`:''}
 <div id="classified"></div>
 ${keep.some(x=>x.type==='audio'||x.type==='music')?`<details class="audioOptions">
 <summary>调整音频分类</summary>
 <label>音频用途可在审核时逐条修改<select id="audioKind"><option value="">按后缀自动分类</option><option value="audio">全部音频归为音效</option><option value="music">全部音频归为音乐</option></select></label>
 </details>`:''}
 <progress hidden style="width:100%" value="0" max="${keep.length}"></progress>
 <div class="actions"><button id="begin" class="primary" ${keep.length?'':'disabled'}>开始导入</button></div>`;
 const btn=$('#begin'),progress=$('#body progress');
 const override=$('#audioKind');
 const classify=type=>['audio','music'].includes(type)&&override?.value?override.value:type;
 function showTypes(){
  const groups=Object.fromEntries(Object.keys(formats).map(k=>[k,{count:0,exts:new Set()}]));
  for(const {type,ext} of keep){
   const group=groups[classify(type)];
   group.count++;group.exts.add(ext);
  }
  $('#classified').innerHTML=Object.entries(groups).map(([k,g])=>
   `<div class="kindRow ${g.count?'':'muted'}">${icon(k)}<strong>${types[k]}</strong><small>${esc([...g.exts].join(' · '))}</small><b>${g.count}</b></div>`
  ).join('');
 }
 if(override)override.onchange=showTypes;
 showTypes();
 btn.onclick=()=>task(async()=>{
  let added=0,duplicate=0;
  if(override)override.disabled=true;
  btn.disabled=true;progress.hidden=false;
  for(const [i,{file,path,type}] of keep.entries()){
   btn.textContent=`正在导入 ${i+1} / ${keep.length}`;
   const data=new FormData();data.append('file',file);
   try{
    const hint='?hint='+classify(type);
    const r=await api('import'+hint,data);
    if(r.skipped)skipped++;else if(r.duplicate)duplicate++;else added++;
   }catch(e){errors.push(path+' · '+e.message)}
   progress.value=i+1;
  }
  status='pending';reset();await load();
  const msg=`新增 ${added}，重复 ${duplicate}，跳过 ${skipped}，失败 ${errors.length}`;
  showTask(msg,errors);
 });
}
window.ondragover=e=>{
 if(e.dataTransfer.types.includes('Files')){e.preventDefault();if(!job&&!document.querySelector('dialog[open]'))$('#drag').hidden=false}
};
window.ondragleave=e=>{if(!e.relatedTarget)$('#drag').hidden=true};
window.ondrop=async e=>{
 e.preventDefault();$('#drag').hidden=true;
 if(job||document.querySelector('dialog[open]'))return;
 const entries=[...e.dataTransfer.items].map(item=>item.webkitGetAsEntry?.()).filter(Boolean);
 if(!entries.length){prepare([...e.dataTransfer.files].map(file=>({file,path:file.name})));return}
 const batch={files:[],skipped:0,errors:[]};
 job=true;
 try{for(const entry of entries)await readEntry(entry,batch)}finally{job=false}
 prepare(batch.files,batch.skipped,batch.errors);
};
$('#tools').onclick=()=>{
 $('#modalTitle').textContent='素材库管理';
 $('#body').innerHTML=`<h3>本地语义索引</h3>
 <p>BGE Small 中文版 · 已索引 ${summary.counts.indexed} / ${summary.counts.approved} 项。索引仅包含已通过审核的资料。</p><button id="rebuild">重建索引</button><hr>
 <h3>同步本地文件</h3><p>扫描 assets_library 下的 incoming 和 assets 文件夹，新发现的素材会进入待识别队列。</p>
 <button id="scan">扫描文件</button><hr><h3>交给 Harness 识别</h3><p>在 Harness 中打开仓库根目录，输入「维护素材库，分批识别待处理素材并提交草稿」。中断后重复这条指令，即可从未完成的条目继续。</p>
 <p>支持格式　${summary.formats.join(' ')}</p><div id="feedback"></div>`;
 for(const op of ['scan','rebuild'])$('#'+op).onclick=()=>task(async()=>{
  const out=$('#feedback');out.textContent='正在处理…';
  const res=await api(op,{});
  out.textContent=op==='scan'?`新增 ${res.added}，重复 ${res.duplicates}，缺失 ${res.missing.length}，错误 ${res.errors.length}。${res.errors.flat().join(' ')} ${res.missing.join(' ')}`:`完成，已更新 ${res.indexed} 条索引。`;
  await load();
 });
 modal.showModal();
};
$('#refresh').onclick=load;
$('#filter').onclick=()=>{$('#filter').classList.toggle('active');$('#filters').hidden=!$('#filters').hidden};
$('#apply').onclick=()=>{offset=0;load()};
$('#reset').onclick=()=>go(status);
$('#query').oninput=()=>{clearTimeout(searchTimer);offset=0;searchTimer=setTimeout(load,350)};
document.onkeydown=e=>{
 if(document.querySelector('dialog[open]'))return;
 if(e.key==='/'&&e.target.tagName!=='INPUT'){e.preventDefault();$('#query').focus()}
 if(e.key==='Enter'&&e.target.tagName==='INPUT')$('#apply').click()
};
for(const k of ['grid','list'])$('#'+k).onclick=()=>{
 $('#cards').classList.toggle('list',k==='list');
 $$('.switch button').forEach(b=>b.classList.toggle('active',b.id===k))
};
setInterval(async()=>{
 if(job||selected.size||document.hidden||document.querySelector('dialog[open]'))return;
 try{
   const next=await api('stats');
   if($('.health').classList.contains('off')&&next.model||next.updated!==stamp||JSON.stringify(next.counts)!==JSON.stringify(summary.counts))await load();
 }catch{ $('#model').textContent='本地服务未连接';$('.health').classList.add('off') }
},4500);
let session=null,notified=false;
function workflow(){
 const {pending,review}=summary.counts;
 $('#autoPlay').checked=summary.autoplay;
 const bar=$('#workflow');
 bar.hidden=!pending&&!review;
 if(pending)notified=false;
 bar.innerHTML=`<div><strong>${pending?'待预标记 '+pending+' 项':'预标记完成，可以审核了'}</strong>
 <small>待审核 ${review} 项</small><progress value="${review}" max="${pending+review||1}"></progress></div>
 <div class="row">${pending?'<button id="guide">复制任务</button>':''}
 ${review?'<button class="primary" id="reviewNow">进入审核模式</button>':''}</div>`;
 if(pending)$('#guide').onclick=()=>showTask();
 if(review)$('#reviewNow').onclick=()=>task(startReview);
 if(!pending&&review&&!notified&&!job&&!drawer.open&&!modal.open){
  notified=true;
  task(async()=>{
   const q=await api('review');
   if(!q.ids.length||drawer.open||modal.open)return;
   $('#modalTitle').textContent='预标记完成，可以审核了';
   $('#body').innerHTML=`<h3>共 ${q.ids.length} 项待审核</h3><p>名称和说明完整 ${q.ids.length-q.missing} 项，需要补充 ${q.missing} 项。</p>
    <div class="actions"><button id="later">稍后</button><button class="primary" id="beginReview">进入审核模式</button></div>`;
   $('#later').onclick=()=>modal.close();
   $('#beginReview').onclick=()=>task(startReview);
   modal.showModal();
  });
 }
}
function showTask(message='',errors=[]){
 const prompt=`请读取「${summary.task}」，按文件要求整理素材库中的待预标记素材，完成后告诉我可以进行审核。`;
 $('#modalTitle').textContent=message?'导入完成':'交给 Harness 预标记';
 $('#body').innerHTML=`<strong>${esc(message)}</strong>
 ${summary.counts.pending?`<p>还有 ${summary.counts.pending} 项待预标记。将以下提示词复制给 Harness，处理期间可以关闭此窗口。</p>
 <textarea readonly rows="4" id="promptText">${esc(prompt)}</textarea>
 <div class="row"><button id="copyPath">复制文件路径</button><button class="primary" id="copyTask">复制提示词</button></div>`:''}
 ${errors.map(e=>`<p class="warning">${esc(e)}</p>`).join('')}`;
 if(!modal.open)modal.showModal();
 if(summary.counts.pending){
  const copy=async value=>{
   try{await navigator.clipboard.writeText(value);toast('已复制')}
   catch{$('#promptText').value=value;$('#promptText').select();toast('请按 Ctrl+C 复制')}
  };
  $('#copyTask').onclick=()=>copy(prompt);
  $('#copyPath').onclick=()=>copy(summary.task);
 }
}
function playMedia(){
 const media=$('#details figure video, #details figure audio');
 if(!media)return;
 if($('#autoPlay').checked)media.play().catch(()=>{if(media.isConnected)toast('浏览器未自动播放，请点击播放或按空格')});
 else media.pause();
}
async function togglePlay(e){
 const enabled=e.target.checked;
 $('#autoPlay').checked=enabled;
 if($('#cardPlay'))$('#cardPlay').checked=enabled;
 playMedia();
 try{await api('playback?enabled='+enabled,{})}catch(err){toast(err.message,true)}
}
$('#autoPlay').onchange=togglePlay;
function setupCard(x){
 const title=$('#drawer h2');
 title.textContent=session?`审核 ${session.total-session.ids.length+1} / ${session.total}`:'素材详情';
 title.insertAdjacentHTML('beforeend',`<label class="row playPref"><input id="cardPlay" type="checkbox" ${$('#autoPlay').checked?'checked':''}>自动播放</label>`);
 $('#cardPlay').onchange=togglePlay;
 for(const input of $$('#fields input,#fields textarea')){
  const mark=()=>input.classList.toggle('unknown',/(^|[,，、])\s*[?？]+\s*($|[,，、])/.test(input.value)||
   (['name','description'].includes(input.name)&&!input.value.trim()));
  input.oninput=mark;mark();
 }
 const pic=$('#details figure img');
 if(pic)pic.onclick=()=>pic.classList.toggle('zoom');
 for(const el of $$('#details figure audio'))el.loop=true;
 playMedia();
}
function reviewActions(){
 return `<button data-do="undo" title="Ctrl+Z" ${session.last?'':'disabled'}>撤销</button>
 <button class="danger" data-do="reject">A 不通过</button><button data-do="skip">S 跳过</button>
 <button class="primary" data-do="approve">D 通过</button>`;
}
async function startReview(){
 modal.close();
 const {ids}=await api('review');
 if(!ids.length){await load();return}
 notified=true;
 session={ids,total:ids.length,last:null};
 await nextCard();
}
async function nextCard(){
 while(session.ids.length){
  const id=session.ids[0];
  await openItem(id);
  if(active.status==='review')return;
  session.ids.shift();
 }
 const history=session.last;
 session=null;
 drawer.close();
 await load();
 $('#modalTitle').textContent='本轮审核完成';
 $('#body').innerHTML=`<p>待审核 ${summary.counts.review} 项（含跳过），未通过区共 ${summary.counts.rejected} 项。</p>
 <div class="actions">${history?'<button id="undoEnd">撤销上一步</button>':''}<button id="finish" class="primary">返回素材库</button></div>`;
 if(history)$('#undoEnd').onclick=()=>task(async()=>{
  await editOne('update',history);
  await startReview();
 });
 $('#finish').onclick=()=>{modal.close();go('approved')};
 modal.showModal();
}
async function editOne(op,payload){
 const result=await api('edit/'+op,[payload]);
 if(result.errors.length)throw new Error(result.errors[0]);
 return result.results[0];
}
async function decide(op,payload){
 if(op==='undo'){
  if(!session.last)return;
  await editOne('update',session.last);
  session.ids.unshift(session.last.id);
  session.last=null;
 }else{
  const result=await editOne(op==='skip'?'update':op,payload);
  session.ids.shift();
  session.last={...payload,version:result.version};
 }
 await nextCard();
}
document.addEventListener('keydown',e=>{
 if(!drawer.open||e.repeat||e.isComposing||e.target.closest('input,textarea,select,[contenteditable]'))return;
 if(e.code==='Space'){
  const el=$('#details figure audio, #details figure video');
  if(el){e.preventDefault();if(el.paused)el.play().catch(()=>toast('无法播放原件'));else el.pause()}
  return;
 }
 if(!session)return;
 const action=e.ctrlKey?(e.code==='KeyZ'?'undo':null):({KeyA:'reject',KeyS:'skip',KeyD:'approve'})[e.code];
 if(action){e.preventDefault();$('#details [data-do="'+action+'"]').click()}
});
load();
