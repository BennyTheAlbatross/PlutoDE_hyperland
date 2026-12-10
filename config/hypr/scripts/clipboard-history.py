#!/usr/bin/env python3
"""Private CopyQ text previews and checked selection; no clipboard disk cache."""
import hashlib
import json
import subprocess
import sys


def items():
    script = 'var a=[]; for(var i=0;i<Math.min(size(),200);++i) a.push({row:i,text:str(read(i)),packed:str(toBase64(pack(getItem(i))))}); print(JSON.stringify(a));'
    return json.loads(subprocess.check_output(['copyq', 'eval', script], timeout=5))


def digest(text):
    return hashlib.sha256(text.encode()).hexdigest()


def main():
    try:
        history = items()
        if len(sys.argv) > 1:
            match = next((item for item in history if digest(item['packed']) == sys.argv[1]), None)
            if match is None:
                raise ValueError('History changed; refresh and select again.')
            # Check text and select inside one CopyQ evaluation to avoid selecting a shifted row.
            script = 'var expected = str(input()); if (str(toBase64(pack(getItem({row})))) === expected) {{ select({row}); }} else {{ throw "History changed; refresh and select again."; }}'.format(row=match['row'])
            subprocess.run(['copyq', 'eval', script], input=match['packed'].encode(), check=True, timeout=5, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print(json.dumps({'ok': True}))
        else:
            print(json.dumps({'items': [{'key': digest(i['packed']), 'preview': ' '.join(i['text'].split())[:240] or '[Image or non-text item]'} for i in history], 'error': ''}))
    except (subprocess.SubprocessError, ValueError, OSError):
        print(json.dumps({'items': [], 'ok': False, 'error': 'CopyQ unavailable or history changed. Refresh and try again.'}))


if __name__ == '__main__':
    main()
