#!/usr/bin/env python3
"""Write the version the binary reports from the one place a version is set.

pubspec.yaml is where a Flutter build takes its version from, so it is the
source. lib/app_version.dart is what the screens print, and it used to be a
second hand-edited copy: the bump to 1.16.0+19 moved pubspec and left the
constants at 1.15.2+18, so the binary would have told him a version it was not.
This writes the two constants from the pubspec and leaves the rest of the file
alone. CI runs it and fails when the committed file is not what it produces.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
pub = (ROOT / "pubspec.yaml").read_text()
m = re.search(r"^version:\s*(\S+)$", pub, re.M)
if m is None:
    raise SystemExit("pubspec.yaml has no version line")
version, _, build = m.group(1).partition("+")
if not build.isdigit():
    raise SystemExit(f"pubspec version {m.group(1)} has no +build number")

path = ROOT / "lib" / "app_version.dart"
src = path.read_text()
new, n = re.subn(
    r"^const String kAppVersion = '[^']*';$",
    f"const String kAppVersion = '{version}';",
    src,
    count=1,
    flags=re.M,
)
new, m2 = re.subn(
    r"^const int kAppBuild = \d+;$",
    f"const int kAppBuild = {int(build)};",
    new,
    count=1,
    flags=re.M,
)
if n != 1 or m2 != 1:
    raise SystemExit("lib/app_version.dart is missing its version constants")
path.write_text(new)
print(f"lib/app_version.dart: {version}+{build}")
