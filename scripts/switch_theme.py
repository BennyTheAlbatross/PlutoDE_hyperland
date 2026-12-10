#!/usr/bin/env python3
"""Switch the two Pluto palettes through file-level deployment and app adapters."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import time
from datetime import datetime

ROOT = Path(__file__).resolve().parents[1]
HOME = Path.home()
STATE = HOME / '.local/state/pluto-theme'
PRESETS = {'neon': 'Pluto Neon', 'classic': 'Pluto Classic'}


def atomic(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temp = tempfile.mkstemp(prefix='.pluto-theme-', dir=path.parent)
    with os.fdopen(fd, 'w') as stream:
        stream.write(content)
    os.chmod(temp, path.stat().st_mode & 0o777 if path.exists() else 0o644)
    os.replace(temp, path)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('theme', nargs='?', choices=PRESETS)
    parser.add_argument('--list', action='store_true')
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--no-reload', action='store_true')
    args = parser.parse_args()
    if args.list:
        print('\n'.join(f'{key}: {value}' for key, value in PRESETS.items()))
        return
    if not args.theme:
        active_path = STATE / 'active.json'
        active = json.loads(active_path.read_text()).get('theme', 'neon') if active_path.exists() else 'neon'
        result = subprocess.run(['rofi', '-config', str(HOME / '.config/rofi/plutode.rasi'),
                                 '-dmenu', '-i', '-no-custom', '-p', 'Theme',
                                 '-mesg', 'Current: ' + PRESETS.get(active, active),
                                 '-selected-row', '0' if active == 'neon' else '1'],
                                input='Pluto Neon\nPluto Classic\n', text=True, capture_output=True)
        if result.returncode:
            return
        args.theme = next((key for key, value in PRESETS.items() if value == result.stdout.strip()), None)
        if not args.theme:
            raise SystemExit('Choose one of the two listed themes.')
    import pluto_theme
    source = ROOT / f'themes/{args.theme}.toml'
    data = pluto_theme.load(source)
    outputs = pluto_theme.render(data, 'themes/pluto.toml')
    app_root = HOME / 'src/dotfiles'
    adapters = runpy.run_path(str(app_root / 'scripts/apply_theme.py'))
    apps = {adapters['DESTS'][name]: value for name, value in adapters['render'](data).items()}
    alacritty = HOME / '.config/alacritty/alacritty.toml'
    if not alacritty.exists():
        apps[alacritty] = (app_root / 'alacritty/alacritty.toml').read_text()
    elif 'plutode-theme.toml' not in alacritty.read_text():
        raise SystemExit('Alacritty entrypoint changed; review its theme import before switching.')
    nvim = HOME / '.config/nvim/lua/plugins/pluto-theme.lua'
    nvim_source = (app_root / 'nvim/lua/plugins/pluto-theme.lua').read_text()
    if nvim.exists() and nvim.read_text() != nvim_source:
        raise SystemExit('Neovim adapter changed; review before replacing it.')
    apps[nvim] = nvim_source
    tmux = HOME / '.tmux.conf'
    tmux_text = tmux.read_text()
    if 'source-file -q ~/.config/tmux/plutode-theme.conf' not in tmux_text:
        apps[tmux] = tmux_text.rstrip() + '\n\n# Shared Pluto appearance; existing bindings remain above.\nsource-file -q ~/.config/tmux/plutode-theme.conf\n'
    for path in [*apps, ROOT / 'themes/pluto.toml', *(ROOT / rel for rel in outputs)]:
        if path.is_symlink():
            raise SystemExit(f'Refusing symlink replacement: {path}')
    if args.dry_run:
        print(f'Would activate {data["name"]}: {len(outputs)} generated desktop files and {len(apps)} app files.')
        for path in apps:
            print('app:', path)
        return
    STATE.mkdir(parents=True, exist_ok=True)
    with (STATE / 'switch.lock').open('w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        stamp = datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        snapshot = STATE / 'switches' / stamp
        snapshot.mkdir(parents=True)
        record = {'theme': args.theme, 'files': [], 'pluto_plan': str(snapshot / 'deploy-plan.json')}
        # Save every destination and its precondition before the first mutation.
        for path in [ROOT / 'themes/pluto.toml', *apps]:
            before = digest(path)
            backup = snapshot / ('repo/' + str(path.relative_to(ROOT)) if path.is_relative_to(ROOT)
                                 else 'home/' + str(path.relative_to(HOME)))
            if before is not None:
                backup.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, backup)
            record['files'].append({'path': str(path), 'before': before,
                                    'backup': str(backup) if before else None})
        journal = snapshot / 'app-journal.json'
        journal.write_text(json.dumps(record, indent=2) + '\n')
        atomic(ROOT / 'themes/pluto.toml', source.read_text())
        subprocess.run(['python3', str(ROOT / 'scripts/pluto_theme.py'), 'render'], check=True)
        command = [str(ROOT / 'pluto'), 'deploy', '--plan', record['pluto_plan']]
        for rel in outputs:
            command += ['--select', rel]
        subprocess.run(command, cwd=ROOT, check=True)
        subprocess.run([str(ROOT / 'pluto'), 'deploy', '--apply', record['pluto_plan']], cwd=ROOT, check=True)
        before_by_path = {item['path']: item for item in record['files']}
        for path, content in apps.items():
            if digest(path) != before_by_path[str(path)]['before']:
                raise SystemExit(f'Concurrent app change refused: {path}; recovery journal: {journal}')
            if not path.exists() or path.read_text() != content:
                atomic(path, content)
            before_by_path[str(path)]['after'] = digest(path)
            journal.write_text(json.dumps(record, indent=2) + '\n')
        (STATE / 'active.json').write_text(json.dumps({'theme': args.theme, 'snapshot': str(snapshot)}, indent=2) + '\n')
        print(f'Activated {data["name"]}; recovery journal: {journal}')
        if not args.no_reload:
            failures = []
            for command in [['hyprctl', 'reload'], ['makoctl', 'reload']]:
                result = subprocess.run(command, text=True, capture_output=True)
                if result.returncode:
                    failures.append(f'{command[0]}: {result.stderr.strip() or result.stdout.strip()}')
            # Apply only generated appearance settings to existing tmux sessions.
            result = subprocess.run(['tmux', 'list-sessions'], capture_output=True)
            if result.returncode == 0:
                result = subprocess.run(['tmux', 'source-file', str(HOME / '.config/tmux/plutode-theme.conf')], capture_output=True)
                if result.returncode:
                    failures.append('tmux appearance reload failed')
            for warning in failures:
                print('Reload warning:', warning)
            shell = str(HOME / '.config/quickshell/shell.qml')
            # Palette singletons and startup-only star config need a fresh engine.
            subprocess.run(['qs', 'kill', '-p', shell], capture_output=True)
            for _ in range(30):
                running = subprocess.run(['qs', 'list', '-j', '-p', shell], capture_output=True, text=True)
                if running.returncode == 0 and not json.loads(running.stdout):
                    break
                time.sleep(0.1)
            started = subprocess.run(['qs', '-p', shell, '-d', '-n'], capture_output=True, text=True)
            if started.returncode:
                raise SystemExit('Theme files applied, but Quickshell restart failed: ' + started.stderr)
            print('Quickshell refreshed. Reopen GTK/Yazi apps and Neovim to consume their new appearance.')


if __name__ == '__main__':
    main()
