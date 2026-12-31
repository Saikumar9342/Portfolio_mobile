#!/usr/bin/env python3
# Actual synthetic Studio GET snapshots captured after real isolated Firebase
# transaction/rule validation. This is a replay server, NOT the Studio backend.
# Read-only public port is distinct from host-only test control port.
import json
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

fixture = json.loads(Path(__file__).with_name('verified_studio_get_snapshots.json').read_text())
snapshots = fixture['snapshots']
appearance = fixture['appearanceSnapshot']
assert fixture['source'] == 'actual Studio GET handler + isolated Firebase emulator'
assert [v['revision'] for v in snapshots] == [1, 2, 3]
assert snapshots[0]['products']['atom'] == snapshots[2]['products']['atom']
assert snapshots[0]['products']['atom']['navStyle'] == 'connected'
assert snapshots[1]['products']['atom']['navStyle'] == 'pill'
assert appearance['products']['atom']['tokens']['primary'] == '#3448C5'
lock = threading.Lock()
state = {'revision': 1, 'phase': 'initial', 'stale': False}
transitions = {'initial': 'alternate', 'alternate': 'stale', 'stale': 'rollback',
               'rollback': 'offline', 'offline': 'online'}

class Base(BaseHTTPRequestHandler):
    def reply(self, status, value, etag=None):
        raw = json.dumps(value, separators=(',', ':')).encode('utf8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(raw)))
        if etag: self.send_header('ETag', etag)
        self.end_headers()
        self.wfile.write(raw)
    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)

class Reader(Base):
    def do_GET(self):
        with lock:
            if self.path not in ('/api/design/native/v1', '/api/design/v1'):
                self.reply(404, {'error': 'isolated path only'})
                return
            if state['phase'] == 'offline':
                self.reply(503, {'error': 'simulated disconnected test transport'})
                print('READ OFFLINE 503', flush=True)
                return
            if self.path == '/api/design/v1':
                self.reply(200, appearance)
                print('READ EXACT APPEARANCE revision', appearance['revision'], flush=True)
                return
            revision = 1 if state['stale'] else state['revision']
            state['stale'] = False
            self.reply(200, snapshots[revision-1], fixture['etags'][revision-1])
            print('READ EXACT NATIVE revision', revision, 'current', state['revision'], flush=True)
    def do_POST(self):
        self.reply(405, {'error': 'read-only GET'})

class Control(Base):
    def do_POST(self):
        if not self.path.startswith('/qa/native/stage/'):
            self.reply(404, {'error': 'fixed control path only'}); return
        stage = self.path.rsplit('/', 1)[-1]
        with lock:
            if transitions.get(state['phase']) != stage:
                self.reply(409, {'error': 'invalid stage sequence'}); return
            state['phase'] = stage
            if stage == 'alternate': state['revision'] = 2
            if stage == 'stale': state['stale'] = True
            if stage == 'rollback': state['revision'] = 3
            self.reply(200, {'phase': stage, 'revision': state['revision']})
            print('HOST-ONLY REPLAY STAGE', stage, state['revision'], flush=True)
    def do_GET(self):
        self.reply(405, {'error': 'test control POST only'})

if __name__ == '__main__':
    read_server = ThreadingHTTPServer(('127.0.0.1', 18781), Reader)
    control_server = ThreadingHTTPServer(('127.0.0.1', 18782), Control)
    threading.Thread(target=control_server.serve_forever, daemon=True).start()
    print('EXACT SYNTHETIC SNAPSHOT REPLAY READY (not a Studio backend)', flush=True)
    read_server.serve_forever()
