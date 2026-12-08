#!/usr/bin/env python3
"""Pluto's file-level manager. Planning never changes live files or reloads a desktop."""
import argparse
import ast
import contextlib
import difflib
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import uuid


class Refusal(Exception):
    pass


def digest(data):
    return hashlib.sha256(data).hexdigest()


def signature(path):
    try:
        info = path.lstat()
    except FileNotFoundError:
        return None
    if stat.S_ISLNK(info.st_mode):
        return {"kind": "link", "target": os.readlink(path)}
    if stat.S_ISREG(info.st_mode):
        return {"kind": "file", "sha256": digest(path.read_bytes()), "mode": stat.S_IMODE(info.st_mode)}
    raise Refusal(f"Not a managed file or link: {path}")


def relative(value):
    p = Path(value)
    if not value or p.is_absolute() or '..' in p.parts or str(p) == '.':
        raise Refusal(f"Unsafe relative path: {value}")
    return p


def guarded(root, value):
    """Never traverse directory symlinks, including links inside managed trees."""
    p = root / relative(value)
    for parent in [root] + list(p.relative_to(root).parents)[:-1][::-1]:
        parent = parent if parent.is_absolute() else root / parent
        if parent.is_symlink():
            raise Refusal(f"Refusing symlink directory: {parent}")
    return p


def write_json(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    fd, temp = tempfile.mkstemp(prefix='.pluto-', dir=path.parent)
    try:
        with os.fdopen(fd, 'w') as stream:
            json.dump(obj, stream, indent=2, sort_keys=True)
            stream.write('\n')
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


def run(command, **kwargs):
    try:
        p = subprocess.run(command, capture_output=True, text=True, timeout=20, **kwargs)
        return p.returncode, (p.stdout + p.stderr).strip()
    except (OSError, subprocess.TimeoutExpired) as exc:
        return 127, str(exc)


class Manager:
    def __init__(self, repo, home, state):
        self.repo, self.home, self.state = Path(repo).absolute(), Path(home).absolute(), Path(state).absolute()
        for p in (self.repo, self.home, self.state):
            if p.is_symlink() or p == Path('/'):
                raise Refusal(f"Unsafe root: {p}")
        self.manifest_path = self.repo / 'manifests/deployment.json'
        self.manifest = json.loads(self.manifest_path.read_text())
        if self.manifest.get('version') != 1:
            raise Refusal('Unsupported deployment manifest version')
        self.manifest_hash = digest(self.manifest_path.read_bytes())
        self.mapping = self.inventory()
        self.base_path = self.state / 'baseline.json'
        self.base = json.loads(self.base_path.read_text()) if self.base_path.exists() else {}
        if self.base and (self.base['repo'] != str(self.repo) or self.base['home'] != str(self.home)):
            raise Refusal('State belongs to a different repository/home')

    def excluded(self, path):
        return any(x in self.manifest['exclude_names'] for x in path.parts) or path.suffix in self.manifest['exclude_suffixes']

    def leaves(self, path):
        if path.is_symlink() or path.is_file():
            yield path
        elif path.is_dir():
            for child in sorted(path.iterdir()):
                if not self.excluded(child):
                    yield from self.leaves(child)

    def inventory(self):
        result, targets = {}, set()
        for root in self.manifest['roots']:
            src = guarded(self.repo, root['source'])
            live_root = guarded(self.home, root['target'])
            relative(root['target'])
            if src.is_dir() and not src.is_symlink():
                source_tails = {p.relative_to(src) for p in self.leaves(src)}
            elif src.exists() or src.is_symlink():
                source_tails = {Path('.')}
            else:
                source_tails = set()
            if live_root.is_dir() and not live_root.is_symlink():
                live_tails = {p.relative_to(live_root) for p in self.leaves(live_root)}
            elif live_root.exists() or live_root.is_symlink():
                live_tails = {Path('.')}
            else:
                live_tails = set()
            for tail in sorted(source_tails | live_tails, key=str):
                key = str((src / tail).relative_to(self.repo))
                target = str(Path(root['target']) / tail)
                if target in targets or key in result:
                    raise Refusal(f'Overlapping manifest ownership: {key}')
                targets.add(target)
                result[key] = target
        return result

    def status(self):
        entries = []
        base_files = self.base.get('files', {})
        for key in sorted(set(self.mapping) | set(base_files)):
            target = self.mapping.get(key, base_files.get(key, {}).get('target'))
            old = base_files.get(key, {}).get('signature')
            src = signature(guarded(self.repo, key))
            dst = signature(guarded(self.home, target))
            if key not in self.mapping:
                state = 'source-removed'
            elif src == dst:
                state = 'same'
            elif key not in base_files:
                state = 'new' if dst is None else 'unbased-difference'
            elif src == old:
                state = 'live-changed'
            elif dst == old:
                state = 'repo-changed'
            else:
                state = 'conflict'
            entries.append(dict(source=key, target=target, state=state, repository=src, live=dst, base=old))
        owned = {e['target'] for e in entries}
        unmanaged = []
        for root in self.manifest['roots']:
            path = guarded(self.home, root['target'])
            if not path.is_dir() or path.is_symlink():
                continue
            for p in self.leaves(path):
                if str(p.relative_to(self.home)) not in owned:
                    unmanaged.append(str(p.relative_to(self.home)))
        return dict(repo=str(self.repo), home=str(self.home), baseline=self.base.get('transaction'),
                    git=run(['git', '-C', str(self.repo), 'status', '--short', '--branch'])[1],
                    entries=entries, unmanaged=sorted(set(unmanaged)))

    @contextlib.contextmanager
    def lock(self):
        self.state.mkdir(parents=True, exist_ok=True, mode=0o700)
        os.chmod(self.state, 0o700)
        with (self.state / 'lock').open('a') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            yield

    def blob(self, path, sig):
        if sig and sig['kind'] == 'file':
            dest = self.state / 'objects' / sig['sha256']
            if not dest.exists():
                dest.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
                data = path.read_bytes()
                if digest(data) != sig['sha256']:
                    raise Refusal(f'File changed during snapshot: {path}')
                fd = os.open(dest, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
                with os.fdopen(fd, 'wb') as stream:
                    stream.write(data)
                    stream.flush()
                    os.fsync(stream.fileno())

    def contents(self, sig):
        if sig is None:
            return ''
        if sig['kind'] == 'link':
            return 'symlink: ' + sig['target'] + '\n'
        p = self.state / 'objects' / sig['sha256']
        return p.read_text(errors='replace') if p.exists() else '<base content not captured>\n'

    def plan(self, action, selected=(), reconcile=False, transaction=None):
        rows = self.status()['entries']
        selected = set(selected)
        if selected - set(self.mapping):
            raise Refusal('Selection must use an existing manifest-owned repository file path')
        if action == 'rollback':
            if not transaction or not all(c.isalnum() or c in '-_' for c in transaction):
                raise Refusal('Choose a transaction ID from the state transactions directory')
            record = json.loads((self.state / 'transactions' / (transaction + '.json')).read_text())
            if record['kind'] != 'deploy' or record['home'] != str(self.home) or record['repo'] != str(self.repo):
                raise Refusal('Only deployment transactions for this home/repository can be rolled back')
            ops = []
            for op in record['operations']:
                key = op['source']
                if self.mapping.get(key) != op['target']:
                    raise Refusal(f'Ownership changed since transaction: {key}')
                live = signature(guarded(self.home, op['target']))
                if live == op['before']:
                    continue
                if live != op['after'] and not reconcile:
                    raise Refusal(f'Live changed since deployment: {key}; review with --reconcile')
                ops.append(dict(source=key, target=op['target'], before=live, after=op['before']))
        else:
            ops = []
            for row in rows:
                if selected and row['source'] not in selected:
                    continue
                if row['state'] == 'source-removed':
                    raise Refusal(f"Managed source removed: {row['source']}; deletion is never implicit")
                if row['state'] == 'same':
                    continue
                if action == 'import' and row['source'] in self.manifest.get('generated_sources', []):
                    raise Refusal(f"Generated adapter is not importable: {row['source']}; edit its declared source instead")
                if action == 'deploy':
                    if row['state'] in ('live-changed', 'conflict', 'unbased-difference') and not reconcile:
                        raise Refusal(f"{row['state']}: {row['source']}; import or review with --reconcile")
                    before, after = row['live'], row['repository']
                else:
                    if row['live'] is None:
                        raise Refusal(f"Live file missing; import never deletes source: {row['source']}")
                    if row['state'] in ('repo-changed', 'conflict', 'unbased-difference') and not reconcile:
                        raise Refusal(f"Repository changes: {row['source']}; select files and review with --reconcile")
                    before, after = row['repository'], row['live']
                ops.append(dict(source=row['source'], target=row['target'], before=before, after=after))
        return dict(version=1, kind=action, repo=str(self.repo), home=str(self.home),
                    manifest=self.manifest_hash, baseline=digest(json.dumps(self.base, sort_keys=True).encode()),
                    transaction=transaction, operations=ops,
                    note='Reviewed file operations only. No deletion except undoing a created file. No reload or commit.')

    def validate_plan(self, plan):
        if plan.get('version') != 1 or plan.get('kind') not in ('deploy', 'import', 'rollback'):
            raise Refusal('Unknown plan format')
        if (plan['repo'], plan['home'], plan['manifest']) != (str(self.repo), str(self.home), self.manifest_hash):
            raise Refusal('Plan belongs to another checkout/home or an edited manifest')
        if plan['baseline'] != digest(json.dumps(self.base, sort_keys=True).encode()):
            raise Refusal('Deployment baseline changed; create a fresh plan')
        seen = set()
        for op in plan['operations']:
            key = op['source']
            if key in seen or self.mapping.get(key) != op['target']:
                raise Refusal('Duplicate or unowned plan operation')
            seen.add(key)
            dst = guarded(self.repo if plan['kind'] == 'import' else self.home,
                          key if plan['kind'] == 'import' else op['target'])
            if signature(dst) != op['before']:
                raise Refusal(f'Destination changed after planning: {dst}')
            if plan['kind'] != 'rollback':
                src = guarded(self.home if plan['kind'] == 'import' else self.repo,
                              op['target'] if plan['kind'] == 'import' else key)
                if signature(src) != op['after'] or op['after'] is None:
                    raise Refusal(f'Source changed after planning: {src}')
            elif op['after'] and op['after']['kind'] == 'file':
                data = (self.state / 'objects' / op['after']['sha256']).read_bytes()
                if digest(data) != op['after']['sha256']:
                    raise Refusal('Rollback snapshot is corrupt')

    def replace(self, dest, sig):
        if sig is None:
            dest.unlink()  # Only an explicitly planned rollback of a newly created file.
            return
        dest.parent.mkdir(parents=True, exist_ok=True)
        fd, name = tempfile.mkstemp(prefix='.pluto-', dir=dest.parent)
        os.close(fd)
        temp = Path(name)
        try:
            if sig['kind'] == 'link':
                temp.unlink()
                temp.symlink_to(sig['target'])
            else:
                data = (self.state / 'objects' / sig['sha256']).read_bytes()
                if digest(data) != sig['sha256']:
                    raise Refusal('Snapshot object is corrupt')
                with temp.open('wb') as stream:
                    stream.write(data)
                    stream.flush()
                    os.fsync(stream.fileno())
                temp.chmod(sig['mode'])
            os.replace(temp, dest)
        finally:
            if temp.exists() or temp.is_symlink():
                temp.unlink()

    def apply(self, plan):
        with self.lock():
            # Re-read while holding the mutation lock; no concurrent stale-plan application.
            self.base = json.loads(self.base_path.read_text()) if self.base_path.exists() else {}
            self.validate_plan(plan)
            kind = plan['kind']
            for op in plan['operations']:
                dst = guarded(self.repo if kind == 'import' else self.home, op['source'] if kind == 'import' else op['target'])
                self.blob(dst, op['before'])
                if kind != 'rollback':
                    src = guarded(self.home if kind == 'import' else self.repo, op['target'] if kind == 'import' else op['source'])
                    self.blob(src, op['after'])
            ident = time.strftime('%Y%m%d-%H%M%S') + '-' + uuid.uuid4().hex[:8]
            record = dict(plan, id=ident, status='applying', completed=[])
            journal = self.state / 'transactions' / (ident + '.json')
            write_json(journal, record)
            try:
                for op in plan['operations']:
                    dst = guarded(self.repo if kind == 'import' else self.home, op['source'] if kind == 'import' else op['target'])
                    if signature(dst) != op['before']:
                        raise Refusal(f'Concurrent edit: {dst}')
                    self.replace(dst, op['after'])
                    record['completed'].append(op['source'])
                    write_json(journal, record)
                if kind != 'import':
                    # Only synchronized paths become a new merge base; preserve other bases.
                    files = dict(self.base.get('files', {}))
                    for key, target in self.mapping.items():
                        src = guarded(self.repo, key)
                        sig = signature(src)
                        if sig == signature(guarded(self.home, target)):
                            self.blob(src, sig)
                            files[key] = {'target': target, 'signature': sig}
                    if kind == 'rollback':
                        for op in plan['operations']:
                            files[op['source']] = {'target': op['target'], 'signature': op['after']}
                    self.base = dict(repo=str(self.repo), home=str(self.home), transaction=ident, files=files,
                                     revision=run(['git', '-C', str(self.repo), 'rev-parse', 'HEAD'])[1])
                    write_json(self.base_path, self.base)
                record['status'] = 'complete'
            except BaseException as exc:
                record['status'] = 'interrupted'
                record['error'] = str(exc)
                raise
            finally:
                write_json(journal, record)
            return {'transaction': ident, 'operations': len(plan['operations']), 'journal': str(journal), 'reload': 'not performed'}

    def doctor(self):
        checks = []
        for key, target in self.mapping.items():
            p = guarded(self.repo, key)
            if p.is_symlink():
                if not p.exists():
                    checks.append(dict(check=key, status='fail', detail='broken repository symlink'))
                continue
            command = None
            if p.suffix == '.sh': command = ['bash', '-n', str(p)]
            if p.suffix == '.lua': command = ['luac', '-p', str(p)]
            if p.suffix == '.py':
                try: ast.parse(p.read_text())
                except SyntaxError as exc: checks.append(dict(check=key, status='fail', detail=str(exc)))
            if command:
                code, detail = run(command)
                if code: checks.append(dict(check=key, status='unknown' if code == 127 else 'fail', detail=detail))
            live = guarded(self.home, target)
            if live.is_symlink() and not live.exists():
                checks.append(dict(check=target, status='fail', detail='broken live symlink'))
        dependencies = self.repo / 'manifests/executables.json'
        if dependencies.exists():
            for cmd, feature in json.loads(dependencies.read_text()).items():
                checks.append(dict(check=cmd, status='pass' if shutil.which(cmd) else 'fail', detail=feature))
        for label, command in [('compositor', ['hyprctl', 'configerrors']), ('shell', ['qs', 'ipc', 'show']),
                               ('user-services', ['systemctl', '--user', '--failed', '--no-legend', '--no-pager'])]:
            code, output = run(command)
            status = 'unknown' if code else 'fail' if label in ('compositor', 'user-services') and output else 'pass'
            checks.append(dict(check=label, status=status, detail=output))
        code, output = run(['hyprctl', '-j', 'binds'])
        if not code:
            try:
                bindings = json.loads(output)
                keys = [(b['submap'], b['modmask'], b['key'].lower(), b['keycode'], b['release'], b['mouse']) for b in bindings]
                checks.append(dict(check='runtime-binding-duplicates', status='pass' if len(set(keys)) == len(keys) else 'fail', detail=str(len(keys))+' bindings'))
                baseline_path = self.repo / 'docs/inventory/baseline.json'
                if baseline_path.exists():
                    expected = json.loads(baseline_path.read_text())['runtime_bindings']
                    identity = lambda b: (b['submap'], b['modmask'], b['key'].lower(), b['keycode'], b['release'], b['mouse'])
                    expected_keys = {identity(b) for b in expected}
                    current_keys = {identity(b) for b in bindings}
                    removed = sorted(expected_keys - current_keys)
                    added = sorted(current_keys - expected_keys)
                    checks.append(dict(check='runtime-binding-baseline',
                        status='fail' if removed else 'unknown' if added else 'pass',
                        detail=f'{len(removed)} baseline bindings removed; {len(added)} new identities require review'))
            except (ValueError, KeyError):
                checks.append(dict(check='runtime-bindings', status='unknown', detail='Unreadable compositor response'))
        else:
            checks.append(dict(check='runtime-bindings', status='unknown', detail=output))
        baseline_path = self.repo / 'docs/inventory/baseline.json'
        if baseline_path.exists():
            baseline = json.loads(baseline_path.read_text())
            missing = [feature['id'] for feature in baseline.get('features', [])
                       if feature.get('source', '').startswith('config/')
                       and not (self.repo / feature['source']).exists()]
            checks.append(dict(check='feature-source-presence', status='fail' if missing else 'pass',
                               detail='missing: '+', '.join(missing) if missing else 'all inventoried repository feature sources exist'))
        drift = [e for e in self.status()['entries'] if e['state'] != 'same']
        checks.append(dict(check='drift', status='fail' if drift else 'pass', detail=f'{len(drift)} differing managed entries'))
        return checks


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', default=str(Path(__file__).resolve().parents[1]))
    parser.add_argument('--home', default=str(Path.home()))
    parser.add_argument('--state', help='Private state directory (default: target home/.local/state/pluto)')
    parser.add_argument('--json', action='store_true')
    sub = parser.add_subparsers(dest='command', required=True)
    for name in ('status', 'diff', 'doctor'):
        sub.add_parser(name).add_argument('--json', action='store_true')
    sub.choices['diff'].add_argument('--base', action='store_true', help='Also show last deployed base to live')
    sub.choices['diff'].add_argument('--select', action='append', default=[], help='Exact repository-owned file (repeatable)')
    for cmd in ['deploy', 'import', 'rollback']:
        p = sub.add_parser(cmd)
        p.add_argument('--json', action='store_true')
        p.add_argument('--plan', type=Path, help='Write a reviewable plan; without --apply nothing is deployed')
        p.add_argument('--apply', type=Path, help='Apply this previously reviewed plan, refusing changed inputs')
        p.add_argument('--select', action='append', default=[], help='Exact repository-owned file (repeatable)')
        p.add_argument('--reconcile', action='store_true', help='Allow a plan for divergent files; snapshots still required')
        if cmd == 'rollback': p.add_argument('transaction', nargs='?', help='Deployment transaction ID to undo')
    args = parser.parse_args(argv)
    try:
        manager = Manager(args.repo, args.home, args.state or str(Path(args.home) / '.local/state/pluto'))
        if args.command == 'status':
            result = manager.status()
            if not args.json:
                print(result['git'])
                print('Baseline:', result['baseline'] or 'not recorded')
                for e in result['entries']:
                    if e['state'] != 'same': print(e['state'], e['source'], '->', e['target'])
                for x in result['unmanaged']: print('unmanaged (preserved)', x)
                print(len(result['entries']), 'managed files/links')
                return 0
        elif args.command == 'diff':
            result = []
            for e in manager.status()['entries']:
                if args.select and e['source'] not in args.select: continue
                if e['state'] == 'same': continue
                src, dst = guarded(manager.repo, e['source']), guarded(manager.home, e['target'])
                def text(p):
                    s = signature(p)
                    if s is None: return ''
                    if s['kind'] == 'link': return 'symlink: '+s['target']+'\n'
                    try: return p.read_text()
                    except (UnicodeDecodeError, OSError): return '<binary file sha256='+s['sha256']+'>\n'
                if any(s and s['kind']=='file' and p.stat().st_size>1000000 for s,p in [(e['repository'],src),(e['live'],dst)]):
                    diff = 'Large/binary asset: inspect hashes in status --json\n'
                else:
                    diff = ''.join(difflib.unified_diff(text(src).splitlines(True), text(dst).splitlines(True), fromfile='repo/'+e['source'], tofile='live/'+e['target']))
                if args.base and e['base']:
                    diff += ''.join(difflib.unified_diff(manager.contents(e['base']).splitlines(True), text(dst).splitlines(True), fromfile='deployed-base', tofile='live/'+e['target']))
                result.append(dict(source=e['source'], state=e['state'], diff=diff))
            if not args.json:
                for item in result: print(item['state'], item['source']); print(item['diff'])
                return 0
        elif args.command == 'doctor':
            result = manager.doctor()
            if not args.json:
                for c in result: print(c['status'].upper(), c['check'], c['detail'])
            else: print(json.dumps(result, indent=2))
            return 1 if any(c['status']=='fail' for c in result) else 3 if any(c['status']=='unknown' for c in result) else 0
        elif args.apply:
            plan = json.loads(args.apply.read_text())
            if plan['kind'] != args.command: raise Refusal('Plan command does not match requested action')
            result = manager.apply(plan)
        else:
            result = manager.plan(args.command, args.select, args.reconcile, getattr(args,'transaction',None))
            if args.plan:
                if args.plan.exists(): raise Refusal('Plan file already exists; choose a fresh name')
                write_json(args.plan, result)
            if not args.json:
                print('PLAN ONLY:', args.command, len(result['operations']), 'file operations; no reload')
                for op in result['operations']: print(op['source'], '->', op['target'])
                if args.plan: print('Review:', args.plan)
                return 0
        print(json.dumps(result, indent=2))
        return 0
    except (Refusal, OSError, ValueError, KeyError) as exc:
        print('pluto:', str(exc), file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
