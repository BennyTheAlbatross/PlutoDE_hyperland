#!/usr/bin/env python3
"""JSON-lines QML transport to a real Neovim embedded UI (MessagePack RPC)."""
import argparse
import importlib.util
import json
import os
import selectors
import signal
import subprocess
import sys
from pathlib import Path

import msgpack

HERE = Path(__file__).resolve().parent


def emit(kind, **values):
    print(json.dumps({'type': kind, **values}, ensure_ascii=False), flush=True)


class EmbeddedNvim:
    def __init__(self, initial, clean=False, writer=None):
        self.writer = writer
        self.proc = subprocess.Popen(['nvim', '--embed', *(['--clean'] if clean else []), '--cmd', 'let g:pluto_joplin_embedded = 1'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, bufsize=0)
        self.unpacker = msgpack.Unpacker(raw=False, strict_map_key=False, unicode_errors='replace', ext_hook=lambda code, data: msgpack.unpackb(data, raw=False))
        self.selector = selectors.DefaultSelector()
        for stream, tag in [(sys.stdin.buffer, 'input'), (self.proc.stdout, 'nvim'), (self.proc.stderr, 'stderr')]:
            self.selector.register(stream, selectors.EVENT_READ, tag)
        self.next_id = 0
        self.pending = {}
        self.input_buffer = b''
        self.output_closed = False
        self.ready = False
        self.ui_attached = False
        self.open_pending = None
        self.palette = initial.get('palette', {})
        self.cols, self.rows = initial.get('cols', 80), initial.get('rows', 24)
        self.request('nvim_get_api_info', [], self.api_info)

    def send(self, value):
        self.proc.stdin.write(msgpack.packb(value, use_bin_type=True))
        self.proc.stdin.flush()

    def request(self, method, args, callback=None):
        self.next_id += 1
        self.pending[self.next_id] = callback
        self.send([0, self.next_id, method, args])

    def api_info(self, error, result):
        if error:
            raise RuntimeError('Neovim API unavailable')
        self.channel = result[0]
        self.request('nvim_ui_attach', [max(20, self.cols), max(5, self.rows), {'rgb': True, 'ext_linegrid': True}], self.attached)

    def attached(self, error, result):
        if error:
            raise RuntimeError('Could not attach the Neovim UI')
        self.ui_attached = True
        emit('attached')
        script = (HERE / 'joplin-nvim.lua').read_text()
        self.request('nvim_exec_lua', [script, [self.channel, self.palette]], self.setup)

    def setup(self, error, result):
        if error:
            raise RuntimeError('Could not initialize Joplin integration: ' + str(error))
        self.ready = True
        emit('ready')
        if self.open_pending:
            self.open_note(self.open_pending)
            self.open_pending = None

    def checked(self, error, result):
        if error:
            emit('error', error=str(error))
        elif isinstance(result, dict) and not result.get('ok', True):
            emit('error', error=result.get('error', 'Neovim operation failed'))

    def open_note(self, note):
        if not self.ready:
            self.open_pending = note
            return
        self.request('nvim_exec_lua', ['return PlutoJoplin.open(...)', [note]], self.checked)

    def command(self, value):
        op = value.get('op')
        if op == 'open':
            self.open_note(value['note'])
        elif op == 'input':
            self.request('nvim_input', [value['keys']])
        elif op == 'focus' and self.ui_attached:
            self.request('nvim_ui_set_focus', [bool(value.get('active'))])
        elif op == 'paste':
            self.request('nvim_paste', [value['text'], True, -1])
        elif op == 'resize' and self.ui_attached:
            self.request('nvim_ui_try_resize', [max(20, min(500, value['cols'])), max(5, min(200, value['rows']))])
        elif op == 'mouse':
            self.request('nvim_input_mouse', [value['button'], value['action'], value.get('modifiers', ''), 0, value['row'], value['col']])
        elif op == 'rename' and self.ready:
            self.request('nvim_exec_lua', ['return PlutoJoplin.rename(...)', [value['title']]], self.checked)
        elif op == 'palette' and self.ready:
            self.request('nvim_exec_lua', ['PlutoJoplin.palette(...)', [value['palette']]], self.checked)
        elif op == 'write':
            # Native Neovim's command line: leave insert/visual/command mode first.
            self.request('nvim_input', ['<Esc><Esc>:write<CR>'])

    def message(self, message):
        if message[0] == 1:
            _, identifier, error, result = message
            callback = self.pending.pop(identifier, None)
            if callback:
                callback(error, result)
            elif error:
                emit('error', error=str(error))
        elif message[0] == 2:
            _, method, args = message
            if method == 'redraw':
                emit('redraw', events=args)
            elif method in ('joplin_state', 'joplin_saved'):
                emit(method.removeprefix('joplin_'), **args[0])
            elif method == 'joplin_navigation':
                emit('navigation')
        elif message[0] == 0:
            _, identifier, method, args = message
            if method == 'joplin_write':
                try:
                    result = self.writer(args[0])
                except ValueError as error:
                    result = {'ok': False, 'error': str(error)}
                except Exception:
                    result = {'ok': False, 'error': 'Joplin API save failed. Your Neovim buffer is unchanged; retry after checking Joplin.'}
                self.send([1, identifier, None, result])
            else:
                self.send([1, identifier, [0, 'Unknown embedded client request'], None])

    def loop(self):
        while True:
            for key, _ in self.selector.select(timeout=0.1):
                data = os.read(key.fileobj.fileno(), 65536)
                if not data:
                    if key.data == 'input':
                        return
                    if key.data == 'nvim':
                        self.output_closed = True
                    self.selector.unregister(key.fileobj)
                    continue
                if key.data == 'input':
                    self.input_buffer += data
                    while b'\n' in self.input_buffer:
                        line, self.input_buffer = self.input_buffer.split(b'\n', 1)
                        if line:
                            try:
                                self.command(json.loads(line))
                            except (KeyError, ValueError, TypeError) as error:
                                emit('error', error='Invalid editor command: ' + type(error).__name__)
                elif key.data == 'nvim':
                    self.unpacker.feed(data)
                    for item in self.unpacker:
                        self.message(item)
                # stderr is deliberately drained without exposing plugin logs or note contents.
            status = self.proc.poll()
            if status is not None and self.output_closed:
                emit('exit', code=status)
                return

    def close(self):
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.proc.kill()
        self.selector.close()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--clean', action='store_true', help='Isolated test mode without user configuration')
    args = parser.parse_args()
    editor = None
    try:
        line = bytearray()
        while not line.endswith(b'\n'):
            chunk = os.read(sys.stdin.fileno(), 1)
            if not chunk:
                return
            line.extend(chunk)
        initial = json.loads(line)
        spec = importlib.util.spec_from_file_location('joplin_writer', HERE / 'joplin-create.py')
        writer = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(writer)
        editor = EmbeddedNvim(initial, args.clean, writer.create)
        editor.loop()
    except (OSError, ValueError, RuntimeError) as error:
        emit('error', error=str(error))
    finally:
        if editor:
            editor.close()


if __name__ == '__main__':
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    main()
