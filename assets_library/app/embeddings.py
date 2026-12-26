"""Local CPU inference, BGE small zh v1.5 (CLS pooling, unit vectors)."""
from functools import lru_cache
from pathlib import Path
from threading import Lock
import hashlib
import os

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
MODEL = ROOT / 'models' / 'bge-small-zh-v1.5'
FILES = {
    'tokenizer.json': '48cea5d44424912a6fd1ea647bf4fe50b55ab8b1e5879c3275f80e339e8fae26',
    'onnx/model_quantized.onnx': '15b717c382bcb518ba457b93ea6850ede7f4f1cd8937454aa06972366cd19bcc',
}
MODEL_ID = 'bge-small-zh-v1.5-q8-cls-1'
LOCK = Lock()


def valid(path, digest):
    if not path.is_file():
        return False
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest() == digest


def install():
    import urllib.request
    url = 'https://huggingface.co/Xenova/bge-small-zh-v1.5/resolve/75c43b069aac4d136ba6bc1122f995fedcfd2781/'
    MODEL.mkdir(exist_ok=True, parents=True)
    for key, digest in FILES.items():
        path = MODEL / Path(key).name
        if not valid(path, digest):
            print('下载', key)
            temp = path.with_suffix('.part')
            urllib.request.urlretrieve(url + key, temp)
            if not valid(temp, digest):
                raise ValueError('模型校验失败：' + key)
            temp.replace(path)


@lru_cache(maxsize=1)
def runtime():
    import onnxruntime as ort
    from tokenizers import Tokenizer
    for key, digest in FILES.items():
        if not valid(MODEL / Path(key).name, digest):
            raise ValueError('本地模型缺失或损坏，请运行 assets_library\\setup.cmd')
    tokenizer = Tokenizer.from_file(str(MODEL / 'tokenizer.json'))
    tokenizer.enable_truncation(max_length=512)
    tokenizer.enable_padding()
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = min(4, os.cpu_count() or 1)
    session = ort.InferenceSession(str(MODEL / 'model_quantized.onnx'), opts,
                                   providers=['CPUExecutionProvider'])
    return tokenizer, session


def embed(texts, query=False):
    with LOCK:
        tokenizer, session = runtime()
    prefix = '为这个句子生成表示以用于检索相关文章：' if query else ''
    tokens = tokenizer.encode_batch([prefix + s for s in texts])
    fields = {'input_ids': 'ids', 'attention_mask': 'attention_mask', 'token_type_ids': 'type_ids'}
    inputs = {i.name: np.array([getattr(t, fields[i.name]) for t in tokens], dtype=np.int64)
              for i in session.get_inputs()}
    vectors = session.run(None, inputs)[0][:, 0, :].astype(np.float32)
    return vectors / np.maximum(np.linalg.norm(vectors, axis=1, keepdims=True), 1e-9)


if __name__ == '__main__':
    install()
    print('本地模型已就绪', MODEL_ID, embed(['素材检索']).shape)
