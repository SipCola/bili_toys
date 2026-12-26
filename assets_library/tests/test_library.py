"""Run with the library environment: python -m unittest discover assets_library/tests"""
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'app'))
import library as lib


class LibraryTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve()
        home = self.root/'assets_library'
        paths = patch.multiple(lib, ROOT=home, HOME=home, DB=home/'database'/'test.db')
        paths.start()
        self.addCleanup(paths.stop)
        lib.init()
        self.project = self.root/'游戏 A'
        self.project.mkdir()
        (self.project/'agent_assets.cmd').touch()
        self.metadata = dict(name='金杯', description='球场上运动员赢得了冠军',
                             emotion=['高兴','激动'], tags=['体育','决赛'])

    def sample(self, i):
        path = self.root/f'{i}.png'
        Image.new('RGB',(12,12),(i,10,20)).save(path)
        return lib.ingest(path)['id']

    def test_nested_folders_and_cleanup(self):
        a,b = self.root/'素材 甲',self.root/'乙'
        sub = a/'嵌套'
        sub.mkdir(parents=True)
        b.mkdir()
        (a/'.godot').mkdir()
        Image.new('RGB',(8,8),'red').save(sub/'图.PNG')
        Image.new('RGB',(8,8),'blue').save(b/'图.png')
        Image.new('RGB',(8,8),'yellow').save(a/'.godot'/'cache.png')
        (b/'重复.png').write_bytes((sub/'图.PNG').read_bytes())
        (a/'desktop.ini').write_text('local')
        (b/'空.mp4').touch()
        before = {p:lib.digest(p) for root in [a,b] for p in root.rglob('*') if p.is_file()}
        report = lib.import_paths([a,b])
        self.assertEqual((report['added'],report['duplicates'],report['skipped']),(2,1,3))
        self.assertFalse(report['errors'])
        self.assertEqual(lib.import_paths([a,b])['added'],0)
        self.assertEqual(lib.stats()['pending'],2)
        self.assertEqual(before,{p:lib.digest(p) for p in before})

    def test_resume_and_approval(self):
        first, second = self.sample(1), self.sample(2)
        self.assertEqual(first,self.sample(1))
        lib.change(first,1,'submit',self.metadata)
        lib.init()
        self.assertEqual([x['id'] for x in lib.listing('pending')['items']],[second])
        self.assertEqual(lib.listing()['total'],0)
        with self.assertRaises(ValueError):
            lib.retrieve(first,self.project,'project/art')
        with self.assertRaises(ValueError):
            lib.change(first,1,'submit',self.metadata)
        lib.change(second,1,'fail',{'error':'未能识别'})
        lib.change(second,2,'retry')
        self.assertEqual(lib.stats()['pending'],1)
        lib.change(first,2,'approve')
        self.assertEqual(lib.stats()['indexed'],1)
        name = Path(lib.info(first)['file']).stem
        self.assertEqual(lib.parse(name)['emotion'],self.metadata['emotion'])
        self.assertEqual(lib.parse(name)['tags'],self.metadata['tags'])
        self.assertEqual(lib.listing(q='体育赛事')['items'][0]['id'],first)
        lib.change(first,3,'trash')
        self.assertEqual(lib.listing()['total'],0)
        lib.change(first,4,'restore')
        self.assertEqual(lib.rebuild()['indexed'],1)

    def test_independent_copy(self):
        item = self.sample(3)
        lib.change(item,1,'approve',self.metadata)
        with self.assertRaises(ValueError):
            lib.retrieve(item,self.project,'../outside')
        result = lib.retrieve(item,self.project,'project/图片')
        self.assertFalse(lib.retrieve(item,self.project,'project/图片')['copied'])
        output = Path(result['file'])
        output.write_bytes(b'edited locally')
        with self.assertRaises(ValueError):
            lib.retrieve(item,self.project,'project/图片')
        self.assertEqual(output.read_bytes(),b'edited locally')
        self.assertEqual(len(lib.info(item)['uses']),1)
        self.assertEqual(lib.listing(unused=True,project=self.project.name)['total'],0)
        self.assertEqual(lib.digest(Path(lib.info(item)['file'])),lib.info(item)['sha256'])

    def test_missing_file_cannot_be_approved(self):
        item = self.sample(4)
        src = Path(lib.info(item)['file'])
        src.rename(src.with_suffix('.other'))
        with self.assertRaises(ValueError):
            lib.change(item,1,'approve',self.metadata)
        self.assertEqual(lib.stats()['pending'],1)
        self.assertEqual(len(lib.scan()['missing']),1)
