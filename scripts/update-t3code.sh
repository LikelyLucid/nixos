#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
release_json="$(curl -fsSL --retry 3 'https://api.github.com/repos/pingdotgg/t3code/releases?per_page=30')"

python3 -c '
import base64
import json
import pathlib
import re
import sys
import tempfile

pin = pathlib.Path(sys.argv[1])
assets = {
    "x86_64-linux": "T3-Code-Nightly-x86_64.AppImage",
    "aarch64-linux": "T3-Code-Nightly-arm64.AppImage",
}
releases = json.load(sys.stdin)
nightlies = [
    release for release in releases
    if release["prerelease"] and not release["draft"] and release["published_at"]
    and re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+-nightly\.[0-9]+\.[0-9]+", release["tag_name"])
]
if not nightlies:
    raise SystemExit("No published T3 Code nightly found.")

latest = max(nightlies, key=lambda release: release["published_at"])
tag = latest["tag_name"]
release = {"version": tag[1:], "assets": {}}
for system, name in assets.items():
    url = f"https://github.com/pingdotgg/t3code/releases/download/{tag}/{name}"
    matches = [asset for asset in latest["assets"] if asset["browser_download_url"] == url]
    digest = matches[0].get("digest") if len(matches) == 1 else None
    if not digest or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise SystemExit(f"T3 Code {tag} has no SHA-256 digest for {name}.")
    encoded = base64.b64encode(bytes.fromhex(digest.removeprefix("sha256:"))).decode()
    release["assets"][system] = {"url": url, "hash": f"sha256-{encoded}"}

content = json.dumps(release, indent=2) + "\n"
if pin.exists() and pin.read_text() == content:
    print(f"T3 Code is already pinned to {tag}.")
else:
    with tempfile.NamedTemporaryFile(mode="w", dir=pin.parent, delete=False) as temporary:
        temporary.write(content)
    updated = pathlib.Path(temporary.name)
    try:
        updated.chmod(0o644)
        updated.replace(pin)
    finally:
        updated.unlink(missing_ok=True)
    print(f"Pinned T3 Code to {tag}.")
' "$repo_root/modules/dev/t3code-nightly.json" <<< "$release_json"
