#!/usr/bin/env python3
import json, select, subprocess, time
from datetime import datetime
from pathlib import Path

def rpc(proc, ident, method, params=None, timeout=8):
    proc.stdin.write(json.dumps({"id": ident, "method": method, "params": params or {}}) + "\n"); proc.stdin.flush()
    deadline = time.time() + timeout
    while time.time() < deadline:
        ready, _, _ = select.select([proc.stdout], [], [], 0.25)
        if ready:
            try:
                message = json.loads(proc.stdout.readline())
            except Exception:
                continue
            if message.get("id") == ident: return message.get("result") or {}
    raise TimeoutError(method)

def month_tokens():
    prefix, total = datetime.now().strftime("%Y-%m"), 0
    for root in [Path.home() / ".codex/sessions", Path.home() / ".codex/archived_sessions"]:
        if not root.exists(): continue
        for path in root.rglob("*.jsonl"):
            try:
                for line in path.open(errors="replace"):
                    item = json.loads(line)
                    payload = item.get("payload") or {}
                    if str(item.get("timestamp", "")).startswith(prefix) and payload.get("type") == "token_count":
                        total += int(((payload.get("info") or {}).get("last_token_usage") or {}).get("total_tokens") or 0)
            except Exception: pass
    return total

result = {"plan":"", "primary":-1, "secondary":-1, "monthTokens":month_tokens(), "status":"Ready"}
try:
    proc = subprocess.Popen(["codex","-s","read-only","-a","on-request","app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    rpc(proc,1,"initialize",{"clientInfo":{"name":"plutode-codex-widget","version":"1"}}); proc.stdin.write(json.dumps({"method":"initialized","params":{}})+"\n"); proc.stdin.flush()
    account=(rpc(proc,2,"account/read",timeout=5).get("account") or {}); limits=rpc(proc,3,"account/rateLimits/read",timeout=5).get("rateLimits") or {}
    result["plan"]=str(limits.get("planType") or account.get("planType") or account.get("type") or "")
    if limits.get("primary"): result["primary"]=float(limits["primary"].get("usedPercent",-1))
    if limits.get("secondary"): result["secondary"]=float(limits["secondary"].get("usedPercent",-1))
    proc.terminate()
except Exception as exc: result["status"]="Limits unavailable: "+str(exc)
print(json.dumps(result,separators=(",",":")))
