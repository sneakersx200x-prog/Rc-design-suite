#!/usr/bin/env python3
"""Write the commit the binary was built from into lib/app_commit.dart.

The stamp on the settings screen is the only way to tell which file is on a
phone, and it printed 'local' on a build the workflow had stamped: the commit
was passed as --dart-define and never reached the constant. A generated source
file has one path in, so it cannot be dropped on the way.

  python3 tool/gen_app_commit.py           write the commit of HEAD
  python3 tool/gen_app_commit.py --local   write 'local', what the tree holds
  python3 tool/gen_app_commit.py --check   fail when the file names another commit

--check passes when the file says 'local': a checkout that never ran the
generator is not a lie, it is a build without a commit. It fails when the file
names a commit that is not the one being built, which is a binary claiming to
be something it is not.
"""
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PATH = ROOT / "lib" / "app_commit.dart"


def head_commit() -> str:
    sha = os.environ.get("GITHUB_SHA", "").strip()
    if sha:
        return sha[:7]
    try:
        out = subprocess.run(
            ["git", "rev-parse", "--short=7", "HEAD"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=True,
        )
    except (OSError, subprocess.CalledProcessError):
        return ""
    return out.stdout.strip()


def current() -> str:
    if not PATH.exists():
        return ""
    m = re.search(r"^const String kAppCommit = '([^']*)';$", PATH.read_text(), re.M)
    return m.group(1) if m else ""


def write(sha: str) -> None:
    PATH.write_text(
        "// The commit this binary was built from. Written by "
        "tool/gen_app_commit.py at\n"
        "// build time, and 'local' in the tree: a binary that does not know its "
        "commit\n"
        "// says so instead of borrowing one.\n"
        "//\n"
        "// It used to come from String.fromEnvironment('BUILD_COMMIT'), passed as a\n"
        "// --dart-define on the build line. The stamp printed 'local' on a binary the\n"
        "// workflow had built with the define set, so the value never reached the file:\n"
        "// a constant in a generated source file has one path in and cannot be dropped\n"
        "// on the way.\n"
        f"const String kAppCommit = '{sha}';\n"
    )


def main(argv: list[str]) -> int:
    if "--check" in argv:
        have = current()
        if have == "local":
            print("app_commit: 'local' - the generator did not run for this tree")
            return 0
        want = head_commit()
        if not want:
            print("app_commit: no git and no GITHUB_SHA, cannot check", file=sys.stderr)
            return 1
        if have != want:
            print(
                f"app_commit: lib/app_commit.dart says {have!r} but HEAD is {want!r}",
                file=sys.stderr,
            )
            return 1
        print(f"app_commit: {have} matches HEAD")
        return 0
    if "--local" in argv:
        write("local")
        print("app_commit: local")
        return 0
    sha = head_commit()
    if not sha:
        print("app_commit: no commit to write", file=sys.stderr)
        return 1
    write(sha)
    print(f"app_commit: {sha}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
