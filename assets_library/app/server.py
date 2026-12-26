"""Loopback-only review UI. The CLI never exposes the approve operation."""
import argparse
import json
import os
from contextlib import closing
from pathlib import Path
import shutil
import socket
import threading
from uuid import uuid4
import webbrowser

from fastapi import FastAPI, UploadFile, Request
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
import uvicorn

import library as lib
from embeddings import MODEL, FILES
from media import TYPES, SKIP_DIRS, SKIP_PREFIXES, skip_file

web = Path(__file__).with_name('web')
app = FastAPI(docs_url=None,redoc_url=None,openapi_url=None)


@app.middleware('http')
async def local_only(request: Request, call_next):
    host = request.headers.get('host','')
    if host.split(':')[0]!='127.0.0.1' or (
        request.method not in ('GET','HEAD') and (
            request.headers.get('x-library')!='review' or
            request.headers.get('origin')!='http://'+host)):
        return JSONResponse({'error':'请从本地素材库页面操作'},403)
    try:
        response = await call_next(request)
    except Exception as exc:
        return JSONResponse({'error':str(exc)},400)
    response.headers['X-Content-Type-Options'] = 'nosniff'
    response.headers['Content-Security-Policy'] = "default-src 'self'; frame-ancestors 'none'; object-src 'none'; style-src 'self' 'unsafe-inline'"
    if not request.url.path.startswith('/file/'):
        response.headers['Cache-Control'] = 'no-store'
    return response


@app.post('/api/playback')
def playback(enabled:bool):
    (lib.HOME/'database'/'autoplay').write_text('1' if enabled else '0')
    return enabled


@app.get('/api/review')
def review_queue():
    with closing(lib.connect()) as db:
        rows = db.execute("SELECT id,meta FROM items WHERE status='review' ORDER BY updated,id").fetchall()
    def missing(row):
        m = json.loads(row['meta'])
        return any(not m[k].strip('?？ ') for k in ('name','description'))
    return dict(ids=[lib.code(r['id']) for r in rows],missing=sum(map(missing,rows)))


@app.get('/api/stats')
def stats():
    with closing(lib.connect()) as db:
        stamp = db.execute('SELECT max(updated) FROM items').fetchone()[0]
    pref = lib.HOME/'database'/'autoplay'
    return dict(counts=lib.stats(),updated=stamp,task=str(lib.HOME/'work'/'task.md'),
                autoplay=not pref.exists() or pref.read_text()!='0',
                model=all((MODEL/Path(k).name).exists() for k in FILES),
                formats=list(TYPES),skip_dirs=sorted(SKIP_DIRS),skip_prefixes=SKIP_PREFIXES)


@app.get('/api/items')
def items(status:str='approved',q:str='',kind:str='',tag:str='',emotion:str='',offset:int=0,limit:int=24):
    return lib.listing(status,q,kind,tag,emotion,offset,limit)


@app.get('/api/item/{item}')
def item_info(item:str):
    return lib.info(item)


@app.get('/file/{item}/{part}')
def file(item:str,part:str):
    obj = lib.info(item)
    if part=='original':
        path = Path(obj['file'])
    elif part in obj['previews']:
        path = lib.HOME/'previews'/obj['sha256']/part
    else:
        raise ValueError('预览不存在')
    if not path.is_file():
        raise ValueError('本地文件不存在')
    return FileResponse(path)


@app.post('/api/import')
def upload(file:UploadFile, hint:str=''):
    path = lib.HOME/'work'/uuid4().hex
    try:
        with path.open('xb') as dest:
            shutil.copyfileobj(file.file,dest)
        if skip_file(Path(file.filename or ''),path.stat().st_size):
            return {'skipped':True}
        return lib.ingest(path,hint or None,original=file.filename)
    finally:
        path.unlink(missing_ok=True)


@app.post('/api/edit/{action}')
def edit(action:str, rows:list[dict]):
    if action not in ('approve','reject','update','retry','trash','restore'):
        raise ValueError('未知操作')
    results,errors = [],[]
    for row in rows:
        try:
            results.append(lib.change(row['id'],int(row['version']),action,row))
        except Exception as exc:
            errors.append(str(row.get('id',''))+' '+str(exc))
    return dict(results=results,errors=errors)


@app.post('/api/scan')
def scan():
    return lib.scan()


@app.post('/api/rebuild')
def rebuild():
    return lib.rebuild()


app.mount('/',StaticFiles(directory=web,html=True),name='web')


def task_text():
    rules = (lib.ROOT.parent/'AGENTS.md').read_text(encoding='utf8').strip()
    rules = rules.replace('](skills/', '](../../skills/')
    root = os.path.relpath(lib.ROOT.parent, lib.HOME/'work')
    return (
        f'{rules}\n\n# 本次任务\n\n'
        f'请在仓库根目录（相对本文件为 `{root}`）执行 `.\\assets_library\\agent_assets.cmd --start`。\n'
        '按脚本提示分批预标记全部待识别素材并提交草稿。仅根据实际可见、可听内容判断，未知字段填 `?`，数组用 `["?"]`。'
        '完全无法识别也要以 `?` 提交，用 `error` 写明原因。不要代替用户审核。中断后重新执行相同命令。'
        '待识别为零或没有进展时停止，汇报待审核数量及问题。\n'
    )


def serve():
    parser=argparse.ArgumentParser()
    parser.add_argument('--no-open',action='store_true')
    parser.add_argument('--port',type=int,default=18736)
    opts=parser.parse_args()
    lib.init()
    (lib.HOME/'work'/'task.md').write_text(task_text(),encoding='utf8')
    with socket.socket() as sock:
        try:
            sock.bind(('127.0.0.1',opts.port))
        except OSError:
            sock.bind(('127.0.0.1',0))
        url = f'http://127.0.0.1:{sock.getsockname()[1]}/'
        print('素材库已启动',url,'  关闭此窗口将停止服务。',flush=True)
        if not opts.no_open:
            threading.Timer(1,webbrowser.open,args=(url,)).start()
        uvicorn.Server(uvicorn.Config(app,access_log=False,log_level='warning')).run(sockets=[sock])


if __name__ == '__main__':
    serve()
