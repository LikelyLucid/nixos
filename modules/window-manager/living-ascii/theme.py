"""Apply the trial palette and restore files that still have its contents."""

import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


def replace_file(path, contents, mode):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as temporary:
        temporary.write(contents)
        temporary_path = Path(temporary.name)
    try:
        temporary_path.chmod(mode)
        temporary_path.replace(path)
    finally:
        temporary_path.unlink(missing_ok=True)


def writable_target(path):
    return path.resolve() == path and path.parent.is_dir() and (
        not path.exists() or path.is_file()
    )


def run(*args):
    return subprocess.run(args, check=False, text=True)


def runebar_executable():
    result = subprocess.run(
        ["systemctl", "--user", "show", "-p", "MainPID", "--value", "runebar-artsxps.service"],
        capture_output=True,
        check=False,
        text=True,
    )
    pid = result.stdout.strip()
    if not pid.isdecimal() or pid == "0":
        return
    try:
        return (Path("/proc") / pid / "exe").resolve(strict=True)
    except OSError:
        return


def reload_runebar(executable, config):
    # Some RuneBar versions report an incomplete receipt for a hidden popup.
    run(str(executable), "--session", "artsxps-daily", "reload", str(config), "all")


def apply_runebar(assets, state, original, executable):
    overrides = (assets / "runebar-colors.toml").read_text()
    text = original.read_text()
    match = re.search(r"(?m)^\[theme\][ \t]*\n", text)
    if match is None:
        candidate = text + "\n[theme]\n" + overrides
    else:
        start = match.end()
        next_section = re.search(r"(?m)^\[", text[start:])
        end = start + next_section.start() if next_section else len(text)
        keys = {line.split("=", 1)[0].strip() for line in overrides.splitlines()}
        previous = "".join(
            line for line in text[start:end].splitlines(keepends=True)
            if line.split("=", 1)[0].strip() not in keys
        )
        candidate = text[:start] + overrides + previous + text[end:]
    trial = state / "runebar.toml"
    trial.write_text(candidate)
    if run(str(executable), "config", "validate", str(trial)).returncode != 0:
        return
    (state / "runebar-applied").touch()
    reload_runebar(executable, trial)


def main():
    action, asset_dir = sys.argv[1:]
    assets = Path(asset_dir)
    state = Path(os.environ["RUNTIME_DIRECTORY"])
    home = Path.home()
    for line in (assets / "targets.tsv").read_text().splitlines():
        name, relative = line.split("\t", 1)
        target = home / relative
        backup = state / name
        absent = state / (name + ".absent")
        contents = (assets / "palette" / name).read_bytes()
        if action == "apply" and writable_target(target):
            if target.exists():
                shutil.copy2(target, backup)
                mode = backup.stat().st_mode & 0o777
            else:
                absent.touch()
                mode = 0o644
            replace_file(target, contents, mode)
        elif action == "restore" and writable_target(target) and target.is_file():
            if target.read_bytes() != contents:
                continue
            if backup.exists():
                replace_file(target, backup.read_bytes(), backup.stat().st_mode & 0o777)
            elif absent.exists():
                target.unlink()
    run("hyprctl", "reload", "config-only")
    original = home / ".config/runebar/artsxps.toml"
    executable = runebar_executable()
    if executable is not None and original.is_file():
        if action == "apply":
            apply_runebar(assets, state, original, executable)
        elif (state / "runebar-applied").exists():
            reload_runebar(executable, original)


if __name__ == "__main__":
    main()
