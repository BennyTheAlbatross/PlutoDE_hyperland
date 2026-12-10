"""Exercise the real embedded Neovim save boundary without touching Joplin data."""
import importlib.util
import json
from pathlib import Path
import queue
import shutil
import subprocess
import sys
import threading
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT / 'config/hypr/scripts/joplin-nvim.py'
PALETTE = dict(ink='#dce7f5', inputBackground='#0b101b', face='#20334b', teal='#41d9e8', light='#a4b9d1', selectionText='#dce7f5', selection='#285975', warning='#f2c879', utility='#2b4563', urgent='#ff7b99')
HARNESS = r'''
import importlib.util,json,os,signal,sys
signal.signal(signal.SIGTERM,lambda *_:sys.exit(0))
spec=importlib.util.spec_from_file_location('bridge',sys.argv[1])
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
line=bytearray()
while not line.endswith(b'\n'):line.extend(os.read(0,1))
def writer(payload):
    m.emit('test_write',accepted=sys.argv[2]=='accept')
    if sys.argv[2]!='accept':return {'ok':False,'error':'Fixture save rejected'}
    assert payload['id']=='b'*32 and payload['body']=='alpha\nbeta'
    return {'ok':True,'id':payload['id'],'updatedTime':101}
e=m.EmbeddedNvim(json.loads(line),clean=True,writer=writer)
try:e.loop()
finally:e.close()
'''


@unittest.skipUnless(shutil.which('nvim') and importlib.util.find_spec('msgpack'), 'requires Neovim and python-msgpack')
class EmbeddedNeovimTests(unittest.TestCase):
    def start(self, accepted=True):
        self.process = subprocess.Popen([sys.executable, '-c', HARNESS, str(BACKEND), 'accept' if accepted else 'reject'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
        self.events = queue.Queue()
        def read():
            for line in self.process.stdout:
                self.events.put(json.loads(line))
        threading.Thread(target=read, daemon=True).start()
        self.send({'cols': 80, 'rows': 24, 'palette': PALETTE})
        self.send({'op': 'open', 'note': {'id': 'b'*32, 'parent_id': 'a'*32, 'title': 'Fixture', 'body': 'alpha\nbeta', 'updatedTime': 100}})
        self.wait(lambda e: e['type'] == 'state' and e.get('id') == 'b'*32)

    def send(self, value):
        self.process.stdin.write(json.dumps(value) + '\n')
        self.process.stdin.flush()

    def wait(self, predicate):
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            try:
                event = self.events.get(timeout=.1)
            except queue.Empty:
                continue
            self.assertNotEqual(event['type'], 'error', event.get('error'))
            if predicate(event):
                return event
        self.fail('Timed out waiting for embedded Neovim event')

    def tearDown(self):
        if not hasattr(self, 'process'):
            return
        self.process.stdin.close()
        try:
            self.process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            self.process.terminate()
            self.process.wait(timeout=3)
        self.process.stdout.close()
        self.process.stderr.close()

    def test_native_register_undo_and_write_quit(self):
        self.start()
        self.send({'op': 'input', 'keys': 'ggyyGp'})
        self.wait(lambda e: e['type'] == 'state' and e.get('modified'))
        self.send({'op': 'input', 'keys': 'u:wq<CR>'})
        self.wait(lambda e: e['type'] == 'saved')
        self.assertEqual(self.wait(lambda e: e['type'] == 'exit')['code'], 0)

    def test_rejected_write_does_not_quit_or_discard(self):
        self.start(accepted=False)
        self.send({'op': 'input', 'keys': 'A changed<Esc>:wq<CR>'})
        self.wait(lambda e: e['type'] == 'test_write')
        self.wait(lambda e: e['type'] == 'redraw')
        time.sleep(.1)
        self.assertIsNone(self.process.poll(), 'a rejected API write must not close Neovim')
        self.send({'op': 'input', 'keys': '<Esc>:q!<CR>'})
        self.assertEqual(self.wait(lambda e: e['type'] == 'exit')['code'], 0)


if __name__ == '__main__':
    unittest.main()
