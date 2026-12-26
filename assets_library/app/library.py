"""One catalog for the local UI and project CLI. Only reviewed data is searchable."""
import hashlib
import json
import os
import re
import shutil
import sqlite3
from contextlib import closing, contextmanager
from datetime import datetime
from pathlib import Path
from uuid import uuid4

import numpy as np

from embeddings import ROOT, MODEL_ID, embed
from media import KINDS, SOUND, TYPES, kind_for, preview, skip_dir, skip_file

HOME = Path(os.environ.get('BILI_ASSETS_HOME', ROOT)).resolve()
DB = HOME/'database'/'catalog.sqlite3'
STATES = ('pending','review','approved','rejected','failed','trash')
FIELDS = ('name','description','emotion','tags','source','license')
STAMP = re.compile(r'(.+?)\[([^\]]*)\]＜([^＞]*)＞(\d{14,20})$')


def now():
    return datetime.now().isoformat(timespec='milliseconds')


def init():
    for folder in ('incoming','database','work','previews', *('assets/'+k for k in KINDS)):
        (HOME/folder).mkdir(exist_ok=True, parents=True)
    with closing(connect()) as db:
        db.executescript("""
        PRAGMA journal_mode=WAL;
        CREATE TABLE IF NOT EXISTS items (
            id INTEGER PRIMARY KEY, digest TEXT UNIQUE NOT NULL, path TEXT UNIQUE NOT NULL,
            original TEXT, kind TEXT, size INTEGER, media TEXT, stamp TEXT,
            status TEXT, previous TEXT, version INTEGER DEFAULT 1,
            meta TEXT, error TEXT DEFAULT '', vector BLOB, model TEXT,
            created TEXT, updated TEXT
        );
        CREATE INDEX IF NOT EXISTS by_status ON items(status,kind);
        CREATE TABLE IF NOT EXISTS uses (
            id INTEGER PRIMARY KEY, item INTEGER, project TEXT, target TEXT, created TEXT
        );
        CREATE INDEX IF NOT EXISTS by_item ON uses(item);
        """)


def connect():
    db = sqlite3.connect(DB, timeout=30)
    db.row_factory = sqlite3.Row
    return db


@contextmanager
def write():
    with closing(connect()) as db, db:
        db.execute('BEGIN IMMEDIATE')
        yield db


def number(value):
    return int(str(value).upper().removeprefix('A'))


def code(i):
    return f'A{i:06d}'


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()


def safe_file(path):
    resolved = (HOME/path).resolve()
    if not any(resolved.is_relative_to(HOME/k) for k in ('assets','incoming')):
        raise ValueError('文件超出素材库目录')
    return resolved


def tags(value):
    values = value if isinstance(value,list) else re.split('[,，、;；]',value or '')
    return list(dict.fromkeys(str(v).strip() for v in values if str(v).strip()))


def parse(stem):
    data = dict(name=stem,description='',emotion=[],tags=[],source='',license='')
    match = STAMP.fullmatch(stem)
    if match:
        label, desc, keywords, _ = match.groups()
        mood, sep, rest = keywords.partition('；')
        if not sep:
            mood,_,rest = keywords.replace(',', '，').partition('，')
        data.update(name=label,description=desc,emotion=tags(mood),tags=tags(rest))
    return data


def metadata(base, patch, approve=False):
    data = {k:patch.get(k,base[k]) for k in FIELDS}
    for k,v in data.items():
        if k in ('emotion','tags'):
            data[k] = tags(v)
        elif isinstance(v,str):
            data[k] = v.strip()
        else:
            raise ValueError('资料格式有误：'+k)
    for key in ('name','description'):
        if not data[key] or not data[key].strip('?？ '):
            if approve:
                raise ValueError('请补全名称和内容说明后再通过')
            data[key] = '?'
    if approve:
        for key in ('emotion','tags'):
            data[key] = [t for t in data[key] if t.strip('?？ ')]
        for key in ('source','license'):
            if not data[key].strip('?？ '):
                data[key] = ''
    return data


def filename(meta, stamp, suffix):
    def clean(s):
        return re.sub(r'[\x00-\x1f\\/:*?"<>|\[\]＜＞；,，、;]', ' ', s).strip()
    mood = '、'.join(map(clean,meta['emotion']))
    keywords = '，'.join(map(clean,meta['tags']))
    text = f"{clean(meta['name'])}[{clean(meta['description'])}]＜{mood}，{keywords}＞{stamp}{suffix}"
    if len(text.encode('utf-16-le'))//2 > 170:
        raise ValueError('文件名过长，请精简名称、说明或标签（含时间和扩展名最多 170 个字符）')
    return text


def fetch(db, item, version=None):
    row = db.execute('SELECT * FROM items WHERE id=?',(number(item),)).fetchone()
    if not row:
        raise ValueError('找不到素材：'+str(item))
    if version is not None and row['version'] != int(version):
        raise ValueError('素材已更新，请刷新后再处理：'+code(row['id']))
    return row


def public(row, detail=False):
    folder = HOME/'previews'/row['digest']
    previews = sorted(p for p in folder.glob('*') if p.is_file())
    obj = {k:row[k] for k in ('status','kind','version','size','original','error','created','updated')}
    obj.update(id=code(row['id']), **json.loads(row['meta']), **json.loads(row['media']),
               filename=Path(row['path']).name, previews=[p.name for p in previews])
    if detail:
        obj.update(file=str(safe_file(row['path'])), preview_files=[str(p) for p in previews],
                   sha256=row['digest'])
    return obj


def info(item):
    with closing(connect()) as db:
        obj = public(fetch(db,item),True)
        obj['uses'] = [dict(r) for r in db.execute(
            'SELECT project,target,created FROM uses WHERE item=? ORDER BY id DESC',(number(item),))]
        return obj


def stats():
    counts = dict.fromkeys(STATES,0)
    with closing(connect()) as db:
        counts.update(dict(db.execute('SELECT status,COUNT(*) FROM items GROUP BY status')))
        counts['indexed'] = db.execute("SELECT COUNT(*) FROM items WHERE status='approved' AND vector IS NOT NULL AND model=?",(MODEL_ID,)).fetchone()[0]
    counts['total'] = sum(counts[k] for k in STATES if k!='trash')
    return counts

def ingest(source, hint=None, original=None, adopt=False):
    source = Path(source).resolve(strict=True)
    label = Path(original or source.name).name
    kind = kind_for(Path(label),hint)
    key = digest(source)
    with closing(connect()) as db:
        old = db.execute('SELECT * FROM items WHERE digest=?',(key,)).fetchone()
    if old:
        if adopt and not safe_file(old['path']).exists():
            with write() as db:
                db.execute('UPDATE items SET path=?,version=version+1 WHERE id=?',
                           (source.relative_to(HOME).as_posix(),old['id']))
        return {'id':code(old['id']), 'duplicate':True, 'status':old['status']}
    ext = Path(label).suffix.lower()
    target = source if adopt else HOME/'incoming'/(key+ext)
    if not adopt:
        if not target.exists():
            tmp = HOME/'work'/uuid4().hex
            try:
                shutil.copyfile(source,tmp)
                if digest(tmp)!=key:
                    raise ValueError('导入过程中源文件发生变化，请重新导入')
                tmp.replace(target)
            finally:
                tmp.unlink(missing_ok=True)
        elif digest(target)!=key:
            raise ValueError('暂存文件内容不一致')
    details = preview(target,kind,HOME/'previews'/key)
    data = parse(Path(label).stem)
    match = STAMP.fullmatch(Path(label).stem)
    stamp = match[4] if match else datetime.now().strftime('%Y%m%d%H%M%S')
    with write() as db:
        db.execute("""INSERT OR IGNORE INTO items(digest,path,original,kind,size,media,stamp,status,
                   meta,created,updated) VALUES(?,?,?,?,?,?,?,?,?,?,?)""",
                   (key,target.relative_to(HOME).as_posix(),label,kind,target.stat().st_size,
                    json.dumps(details),stamp,'pending',json.dumps(data),now(),now()))
        row = db.execute('SELECT id,status FROM items WHERE digest=?',(key,)).fetchone()
        if row is None:
            raise ValueError('该位置已有其他素材，请勿直接覆盖入库文件')
    return {'id':code(row['id']), 'duplicate':False, 'status':row['status']}


def import_paths(paths, hint=None, *, scan_library=False):
    """Walk each selected tree once. Never move or remove user-selected source files."""
    summary = dict(added=0, duplicates=0, skipped=0, errors=[], ids=[])
    known = set()
    if scan_library:
        with closing(connect()) as db:
            known = {r[0] for r in db.execute('SELECT path FROM items')}

    def process(path):
        try:
            if path.is_symlink() or skip_file(path, path.stat().st_size):
                summary['skipped'] += 1
                return
            if scan_library:
                rel = path.relative_to(HOME).as_posix()
                if rel in known:
                    return
                path = safe_file(rel)
            kind = TYPES[path.suffix.lower()]
            if hint and hint != kind and not (hint in SOUND and kind in SOUND):
                summary['skipped'] += 1
                return
            selected = hint
            if scan_library and kind in SOUND and path.parent in (HOME/'assets/audio', HOME/'assets/music'):
                selected = path.parent.name
            entry = ingest(path, selected, adopt=scan_library)
            summary['duplicates' if entry['duplicate'] else 'added'] += 1
            if not entry['duplicate']:
                summary['ids'].append(entry['id'])
        except Exception as exc:
            summary['errors'].append([str(path),str(exc)])

    def exclude(path):
        return (skip_dir(path.name) or path.is_symlink() or os.path.isjunction(path)
                or (not scan_library and path.resolve()==HOME))

    def on_error(exc):
        summary['errors'].append([exc.filename,str(exc)])

    for arg in paths:
        root = Path(arg).absolute()
        if not root.is_dir():
            process(root)
            continue
        if exclude(root):
            summary['skipped'] += 1
            continue
        for folder, dirs, files in os.walk(root, onerror=on_error):
            parent = Path(folder)
            kept = sorted(d for d in dirs if not exclude(parent/d))
            summary['skipped'] += len(dirs)-len(kept)
            dirs[:] = kept
            for name in sorted(files):
                process(parent/name)
    return summary


def scan():
    summary = import_paths([HOME/'incoming',HOME/'assets'],scan_library=True)
    with closing(connect()) as db:
        known = {r[0] for r in db.execute('SELECT path FROM items')}
    summary['missing'] = [p for p in known if not safe_file(p).exists()]
    return summary


def passage(m):
    return ' '.join([m['name'],m['description'], *m['emotion'],*m['tags']])


def change(item, version, action, patch=None):
    patch = patch or {}
    with closing(connect()) as db:
        row = fetch(db,item,version)
    state = row['status']
    updates = dict(version=row['version']+1,updated=now(),error='')
    before = after = None
    if action=='trash' and state!='trash':
        updates.update(status='trash',previous=state,error=row['error'])
    elif action=='restore' and state=='trash':
        updates.update(status=row['previous'],previous=None,error=row['error'])
    elif action=='reject' and state=='review':
        updates.update(status='rejected',meta=json.dumps(metadata(json.loads(row['meta']),patch)))
    elif action=='retry' and state in ('failed','review','rejected'):
        updates.update(status='pending')
    elif action=='fail' and state=='pending':
        updates.update(status='failed',error=str(patch.get('error') or '无法识别')[:300])
    elif action in ('submit','approve','update') and state!='trash':
        if action=='submit' and state!='pending':
            raise ValueError('仅可识别待处理条目')
        source = safe_file(row['path'])
        kind = kind_for(source,patch.get('kind') or patch.get('category') or row['kind'])
        data = metadata(json.loads(row['meta']),patch,action=='approve')
        updates.update(status='review',meta=json.dumps(data),kind=kind,vector=None,model=None)
        if action=='submit':
            updates['error'] = str(patch.get('error') or '')[:300]
        if action=='approve':
            if not source.is_file() or digest(source)!=row['digest']:
                raise ValueError('原文件丢失或内容发生变化，请先核对')
            target = HOME/'assets'/kind/filename(data,row['stamp'],source.suffix)
            if target!=source and target.exists():
                updates['stamp'] = datetime.now().strftime('%Y%m%d%H%M%S%f')
                target = target.with_name(filename(data,updates['stamp'],source.suffix))
            updates.update(path=target.relative_to(HOME).as_posix(), status='approved',
                           vector=embed([passage(data)])[0].tobytes(),model=MODEL_ID)
            if target!=source:
                before,after = source,target
    else:
        raise ValueError('当前状态不支持该操作')
    moved = False
    try:
        with write() as db:
            fetch(db,item,row['version'])
            if before:
                if after.exists():
                    raise ValueError('文件名冲突，请修改名称')
                before.rename(after)
                moved = True
            sets = ','.join(f'{k}=?' for k in updates)
            db.execute('UPDATE items SET '+sets+' WHERE id=?',(*updates.values(),row['id']))
    except Exception:
        if moved:
            after.rename(before)
        raise
    return {'id':code(row['id']),'status':updates['status'],'version':updates['version']}


def rebuild():
    # Recompute in small batches. Keep the previous index live until each replacement commits.
    with closing(connect()) as db:
        rows = db.execute("SELECT id,version,meta FROM items WHERE status='approved'").fetchall()
    count = 0
    for start in range(0,len(rows),16):
        batch = rows[start:start+16]
        vectors = embed([passage(json.loads(r['meta'])) for r in batch])
        with write() as db:
            for row,vector in zip(batch,vectors):
                count += db.execute('UPDATE items SET vector=?,model=? WHERE id=? AND version=?',
                                    (vector.tobytes(),MODEL_ID,row['id'],row['version'])).rowcount
    return {'indexed':count}

def listing(status='approved', q='', kind='', tag='', emotion='', offset=0, limit=5,
            project='', unused=False, exclude=(), min_sec=None,max_sec=None,min_width=None,min_height=None):
    if status not in STATES or limit<1 or limit>100 or offset<0:
        raise ValueError('队列或分页参数不正确')
    params = [status]
    sql = 'SELECT * FROM items WHERE status=?'
    if kind:
        sql += ' AND kind=?'
        params.append(kind)
    if unused:
        sql += ' AND NOT EXISTS (SELECT 1 FROM uses WHERE uses.item=items.id AND project=?)'
        params.append(project)
    sql += ' ORDER BY id '+('DESC' if status=='approved' else 'ASC')
    blocked = set(map(number,exclude))
    q = q.strip().casefold()
    terms = tags(tag)
    semantic = status=='approved' and bool(q)
    pool = []
    with closing(connect()) as db:
        for row in db.execute(sql,params):
            if row['id'] in blocked:
                continue
            m = json.loads(row['meta'])
            if not all(t in m['tags'] for t in terms) or (emotion and emotion not in m['emotion']):
                continue
            if any(x is not None for x in (min_sec,max_sec,min_width,min_height)):
                media = json.loads(row['media'])
                if any(minimum is not None and media.get(field,-1)<minimum for field,minimum in
                       [('duration',min_sec),('width',min_width),('height',min_height)]):
                    continue
                if max_sec is not None and media.get('duration',float('inf'))>max_sec:
                    continue
            if semantic:
                if row['model']!=MODEL_ID or not row['vector']:
                    continue
            elif q and q not in (passage(m)+' '+row['original']+' '+code(row['id'])).casefold():
                continue
            pool.append((row,m))
    scores = {}
    if semantic and pool:
        vectors = np.stack([np.frombuffer(r['vector'],dtype=np.float32) for r,m in pool])
        sims = vectors @ embed([q],query=True)[0]
        # Short phrases can have a low raw cosine even when one item is a clear match.
        # Let that item through if it stands apart from the rest of the collection.
        top = float(sims.max())
        cutoff = max(.39, top-.15)
        if len(sims)>2 and top<.39 and top-float(np.median(sims))>.065:
            cutoff = max(.32, top-.025)
        def match(values):
            return any(t.casefold() in q or q in t.casefold() for t in values if t)
        ranked = []
        for i,(row,m) in enumerate(pool):
            bonus = .25*match(m['tags'])+.15*match(m['emotion'])+.05*match([m['name']])
            if q == code(row['id']).casefold():
                bonus = 1
            if sims[i]<cutoff and not bonus and q not in m['description'].casefold():
                continue
            scores[row['id']] = round(float(.55*sims[i]+bonus),4)
            ranked.append(i)
        ranked.sort(key=lambda i:scores[pool[i][0]['id']],reverse=True)
        # Keep the first three by relevance, diversify the final two among the best 30.
        for pos in range(3,min(5,len(ranked))):
            def variety(idx):
                return scores[pool[idx][0]['id']] - .2*max(vectors[ranked[:pos]] @ vectors[idx])
            pick = max(ranked[pos:30],key=variety)
            ranked.remove(pick)
            ranked.insert(pos,pick)
        pool = [pool[i] for i in ranked]
    results = []
    for row,_ in pool[offset:offset+limit]:
        item = public(row)
        if row['id'] in scores:
            item['score'] = scores[row['id']]
        results.append(item)
    return {'total':len(pool),'offset':offset,'items':results}


def retrieve(item, project, target):
    project = Path(project).resolve()
    dest = (project/target).resolve()
    if project.parent!=ROOT.parent or project==ROOT or not (project/'agent_assets.cmd').is_file():
        raise ValueError('请在具体项目下运行获取命令')
    if not any(dest.is_relative_to(project/sub) for sub in ('promo','project')):
        raise ValueError('目标目录必须位于本项目的 project/ 或 promo/ 内')
    with write() as db:
        row = fetch(db,item)
        if row['status']!='approved':
            raise ValueError('只能获取已审核的素材')
        src = safe_file(row['path'])
        if digest(src)!=row['digest']:
            raise ValueError('原文件发生变化，请先核对')
        dest.mkdir(exist_ok=True,parents=True)
        output = dest/src.name
        if output.exists():
            if output.is_symlink() or digest(output)!=row['digest']:
                raise ValueError('同名文件已存在，未覆盖')
            return {'file':str(output),'copied':False}
        with output.open('xb') as out:
            try:
                with src.open('rb') as f:
                    shutil.copyfileobj(f,out)
            except Exception:
                out.close()
                output.unlink(missing_ok=True)
                raise
        db.execute('INSERT INTO uses(item,project,target,created) VALUES(?,?,?,?)',
                   (row['id'],project.name,output.relative_to(project).as_posix(),now()))
    return {'file':str(output),'copied':True}
