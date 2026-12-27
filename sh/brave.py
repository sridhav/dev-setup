#!/usr/bin/env python3
"""Apply browser/ settings that are not plain policy files. Used by step 18.

  brave.py defaults <settings.json> [--domain <domain or plist path>] [--dry-run]
      macOS: write each key whose value differs into a defaults domain
      (com.brave.Browser unless --domain: not forced, so Brave treats them as
      recommended and the user can still change them). Step 19 uses it for
      Amphetamine's sandboxed preferences too.
  brave.py merge [--drop <prefix>] <a.json> <b.json>...
      Print the JSON objects merged (later files win), e.g. the shared
      policies plus the macOS-only ones, without keys that start with
      <prefix> (macOS: DefaultSearchProvider, which Brave blocks there).
  brave.py pin-cinnamon <app.desktop> [--dry-run]
      Linux Mint: add the app to the pinned apps of every Cinnamon
      grouped-window-list panel applet.
  brave.py prefs <prefs.json> <profile Preferences> [--dry-run]
      Merge settings that have no policy (vertical tabs) into the profile.
      Brave must not be running: it rewrites the file on exit.

Exit 0 = changed (or would change), 10 = already set, 11 = nothing to change.
"""
import json
import os
import plistlib
import subprocess
import sys

DOMAIN = "com.brave.Browser"


def defaults(spec, dry, domain=DOMAIN):
    want = json.load(open(spec))
    out = subprocess.run(["defaults", "export", domain, "-"], capture_output=True)
    have = plistlib.loads(out.stdout) if out.returncode == 0 and out.stdout else {}
    changed = False
    for key, val in want.items():
        if key in have and have[key] == val and type(have[key]) is type(val):
            continue
        if isinstance(val, bool):
            args = ["-bool", "true" if val else "false"]
        elif isinstance(val, int):
            args = ["-int", str(val)]
        else:
            args = ["-string", str(val)]
        print(("would set " if dry else "set ") + key)
        if not dry:
            subprocess.run(["defaults", "write", domain, key] + args, check=True)
        changed = True
    return 0 if changed else 10


def merge(dst, src):
    """Copy src into dst; True if anything changed."""
    changed = False
    for k, v in src.items():
        if isinstance(v, dict):
            if not isinstance(dst.get(k), dict):
                dst[k] = {}
                changed = True
            changed |= merge(dst[k], v)
        elif dst.get(k) != v:
            dst[k] = v
            changed = True
    return changed


def prefs(spec, path, dry):
    want = json.load(open(spec))
    have = json.load(open(path)) if os.path.exists(path) else {}
    if not merge(have, want):
        return 10
    print(("would update " if dry else "updated ") + path)
    if not dry:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        tmp = path + ".dev-setup"
        with open(tmp, "w") as f:
            json.dump(have, f, separators=(",", ":"))
        os.replace(tmp, path)
    return 0


def merged(paths, drop=None):
    out = {}
    for p in paths:
        out.update(json.load(open(p)))
    if drop:
        out = {k: v for k, v in out.items() if not k.startswith(drop)}
    print(json.dumps(out, indent=2))
    return 0


def pin_cinnamon(app, dry):
    d = os.path.expanduser("~/.config/cinnamon/spices/grouped-window-list@cinnamon.org")
    files = [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.endswith(".json")] if os.path.isdir(d) else []
    if not files:
        return 11
    changed = False
    for path in files:
        conf = json.load(open(path))
        pinned = conf.get("pinned-apps", {}).get("value")
        if not isinstance(pinned, list) or app in pinned:
            continue
        print(("would pin in " if dry else "pinned in ") + path)
        if not dry:
            pinned.append(app)
            with open(path, "w") as f:
                json.dump(conf, f, indent=4)
        changed = True
    return 0 if changed else 10


def main(argv):
    dry = "--dry-run" in argv
    args = [a for a in argv if a != "--dry-run"]
    domain = DOMAIN
    if "--domain" in args:
        i = args.index("--domain"); domain = args[i + 1]; del args[i:i + 2]
    if args[:1] == ["defaults"] and len(args) == 2:
        return defaults(args[1], dry, domain)
    if args[:1] == ["merge"] and len(args) >= 2:
        drop = None
        if "--drop" in args:
            i = args.index("--drop"); drop = args[i + 1]; del args[i:i + 2]
        return merged(args[1:], drop)
    if args[:1] == ["pin-cinnamon"] and len(args) == 2:
        return pin_cinnamon(args[1], dry)
    if args[:1] == ["prefs"] and len(args) == 3:
        return prefs(args[1], args[2], dry)
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
