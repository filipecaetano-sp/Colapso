#!/usr/bin/env python3
"""Provision a random private test key. Run as the dedicated service user."""
import argparse, json, os, re, secrets
from pathlib import Path
p = argparse.ArgumentParser()
p.add_argument("file", type=Path)
p.add_argument("account")
a = p.parse_args()
if not re.fullmatch(r"[a-z0-9_-]{3,24}", a.account):
    p.error("invalid account name")
data = json.loads(a.file.read_text()) if a.file.exists() else {}
if not isinstance(data, dict) or a.account in data or len(data) >= 256:
    p.error("invalid file, existing account or capacity reached")
key = secrets.token_hex(32)
data[a.account] = key
a.file.parent.mkdir(parents=True, exist_ok=True)
tmp = a.file.with_name(a.file.name + ".tmp")
fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "w") as out:
    json.dump(data, out, indent=2)
    out.flush()
    os.fsync(out.fileno())
os.replace(tmp, a.file)
print("Account created:", a.account)
print("Private test key (deliver securely):", key)
