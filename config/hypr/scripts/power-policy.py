#!/usr/bin/env python3
"""Battery-only idle suspend and critical shutdown; standard-library sysfs reader."""
import argparse
import json
import subprocess
import time
from pathlib import Path


def battery_state(root=Path('/sys/class/power_supply')):
    def read(device, name):
        try:
            return (device / name).read_text().strip()
        except OSError:
            return ''
    devices = list(root.iterdir())
    external = any(read(d, 'type') in ('Mains', 'USB', 'USB_C', 'USB_PD') and read(d, 'online') == '1' for d in devices)
    batteries = [d for d in devices if read(d, 'type') == 'Battery' and read(d, 'present') != '0' and read(d, 'scope') != 'Device']
    levels = [float(read(d, 'capacity')) for d in batteries if read(d, 'capacity')]
    discharging = any(read(d, 'status') == 'Discharging' for d in batteries)
    # Conservative on multi-battery machines: protect the lowest battery.
    return {'onBattery': not external and discharging, 'percent': min(levels) if levels else None}


def action(state, idle=False):
    if not state['onBattery'] or state['percent'] is None:
        return None
    if state['percent'] <= 2:
        return 'poweroff'
    return 'suspend' if idle else None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--idle', action='store_true')
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--on-battery', action='store_true')
    args = parser.parse_args()
    while True:
        try:
            state = battery_state()
            if args.on_battery:
                return 0 if state['onBattery'] else 1
            requested = action(state, args.idle)
            if args.dry_run:
                print(json.dumps({**state, 'action': requested}))
                return
            if requested:
                result = subprocess.run(['systemctl', requested], check=False)
                # Avoid flooding logind if it refuses; retry critical shutdown later.
                if args.idle:
                    return
                time.sleep(60 if result.returncode else 15)
            if args.idle:
                return
        except (OSError, ValueError) as error:
            print('Battery policy read failed:', type(error).__name__, flush=True)
            if args.idle:
                return
        time.sleep(5)


if __name__ == '__main__':
    raise SystemExit(main())
