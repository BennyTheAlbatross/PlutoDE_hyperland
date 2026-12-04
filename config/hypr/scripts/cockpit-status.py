#!/usr/bin/env python3
"""Read desktop telemetry without blocking the cockpit's UI thread."""
import concurrent.futures
import json
import subprocess
import sys


def command(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=1.5).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def network():
    wifi = command("nmcli", "radio", "wifi") == "enabled"
    connections = command("nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active")
    details = []
    for line in connections.splitlines():
        parts = line.rsplit(":", 2)
        if len(parts) != 3 or parts[1] not in ("802-11-wireless", "802-3-ethernet"):
            continue
        name, kind, device = parts
        details.append(name.replace("\\:", ":") + " · " + device)
        address = command("nmcli", "-g", "IP4.ADDRESS", "device", "show", device)
        if address:
            details.append(address.splitlines()[0])
    for line in command("nmcli", "-t", "-f", "IN-USE,SIGNAL,RATE", "device", "wifi", "list", "--rescan", "no").splitlines():
        if line.startswith("*:"):
            _, signal, rate = line.split(":", 2)
            details.append("Signal " + signal + "% · " + rate)
            break
    return {"wifi": wifi, "network": "\n".join(details) or "No active connection"}


def bluetooth():
    info = command("bluetoothctl", "show")
    devices = command("bluetoothctl", "devices", "Connected")
    return {"bluetooth": "Powered: yes" in info,
            "devices": "\n".join(line.split(" ", 2)[-1] for line in devices.splitlines()) or "No connected devices"}


def audio():
    try:
        sinks = json.loads(command("pactl", "--format=json", "list", "sinks") or "[]")
    except ValueError:
        sinks = []
    default = command("pactl", "get-default-sink")
    volume = command("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")
    try:
        level = float(volume.split()[1])
    except (ValueError, IndexError):
        level = 0
    return {"outputs": [{"name": s["name"], "label": s.get("description", s["name"])} for s in sinks],
            "defaultOutput": default, "volume": level, "muted": "MUTED" in volume}


def tail():
    try:
        data = json.loads(command("tailscale", "status", "--json") or "{}")
    except ValueError:
        data = {}
    peers = list((data.get("Peer") or {}).values())
    return {"tailscale": data.get("BackendState", "Unavailable"),
            "tailPeers": sum(bool(p.get("Online")) for p in peers),
            "tailIP": ", ".join((data.get("Self") or {}).get("TailscaleIPs", [])[:1])}


def local():
    with open("/proc/stat") as stream:
        values = list(map(int, stream.readline().split()[1:]))
    with open("/proc/meminfo") as stream:
        mem = {line.split(":")[0]: int(line.split()[1]) for line in stream}
    brightness = command("brightnessctl", "-m").split(",")
    return {"cpuTotal": sum(values[:8]), "cpuIdle": values[3] + values[4],
            "memory": round(100 * (1 - mem["MemAvailable"] / mem["MemTotal"])),
            "night": bool(command("pgrep", "-x", "hyprsunset")),
            "brightness": int(brightness[3].rstrip("%")) if len(brightness) > 3 else 50}


result = {}
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
    for data in pool.map(lambda fn: fn(), [network, bluetooth, audio, tail, local]):
        result.update(data)
json.dump(result, sys.stdout)
