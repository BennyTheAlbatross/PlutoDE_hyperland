#!/usr/bin/env python3
"""Create or update a note through Joplin's authenticated loopback API, never its SQLite DB."""
import json
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


def find_api():
    for port in range(41184, 41195):
        base = f'http://127.0.0.1:{port}'
        try:
            with urllib.request.urlopen(base + '/ping', timeout=0.25) as response:
                if response.read() == b'JoplinClipperServer':
                    return base
        except OSError:
            continue
    return None


def create(payload):
    notebook = payload.get('parent_id', '')
    title = payload.get('title', '').strip()
    note_id = payload.get('id', '')
    if note_id and not re.fullmatch('[a-f0-9]{32}', note_id):
        raise ValueError('Invalid note ID.')
    if not re.fullmatch('[a-f0-9]{32}', notebook) or not title:
        raise ValueError('Select a notebook and enter a title first.')
    settings = json.loads((Path.home() / '.config/joplin-desktop/settings.json').read_text())
    token = settings.get('api.token')
    if not token:
        raise ValueError('Enable Web Clipper in Joplin settings first.')
    base = find_api()
    if not base:
        subprocess.Popen(['env', 'APPIMAGELAUNCHER_DISABLE=TRUE', str(Path.home() / '.joplin/Joplin.AppImage')], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        for _ in range(15):
            time.sleep(1)
            base = find_api()
            if base:
                break
    if not base:
        raise ValueError('Open Joplin and enable its Web Clipper service, then save again. Your draft is kept here.')
    params = urllib.parse.urlencode({'token': token})
    # Validate that the destination is a real, accessible notebook before creation.
    with urllib.request.urlopen(base + '/folders/' + notebook + '?' + params, timeout=5) as response:
        folder = json.load(response)
    if folder.get('id') != notebook:
        raise ValueError('The selected notebook is unavailable. Refresh notebooks.')
    content = {'title': title, 'body': payload.get('body', '')}
    if note_id:
        fields = urllib.parse.urlencode({'fields': 'id,parent_id,updated_time,deleted_time'})
        with urllib.request.urlopen(base + '/notes/' + note_id + '?' + params + '&' + fields, timeout=5) as response:
            current = json.load(response)
        if current.get('deleted_time') or current.get('parent_id') != notebook:
            raise ValueError('This note was moved or deleted. Your buffer is kept; refresh before saving.')
        expected = payload.get('expectedUpdatedTime')
        if expected is not None and current.get('updated_time') != expected:
            raise ValueError('This note changed in Joplin. Your buffer is kept; review the other version before saving.')
    else:
        content['parent_id'] = notebook
    data = json.dumps(content).encode()
    endpoint = '/notes/' + note_id if note_id else '/notes'
    request = urllib.request.Request(base + endpoint + '?' + params, data=data, headers={'Content-Type': 'application/json'}, method='PUT' if note_id else 'POST')
    with urllib.request.urlopen(request, timeout=15) as response:
        result = json.load(response)
    if not result.get('id'):
        raise ValueError('Joplin did not return a note ID. Refresh before retrying.')
    return {'ok': True, 'id': result['id'], 'updatedTime': result.get('updated_time')}


if __name__ == '__main__':
    try:
        print(json.dumps(create(json.load(sys.stdin))))
    except ValueError as error:
        print(json.dumps({'ok': False, 'error': str(error)}))
    except (OSError, urllib.error.URLError):
        print(json.dumps({'ok': False, 'error': 'Joplin API request failed. Refresh notes before retrying; your draft is kept.'}))
