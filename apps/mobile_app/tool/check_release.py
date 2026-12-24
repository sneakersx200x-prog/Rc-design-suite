#!/usr/bin/env python3
"""Is the release the app reads actually readable by the app?

The update notice is the one feature that depends on something outside the
repository: an unauthenticated GET of the newest release. Three things can turn
it off without a single test going red -

  * the repository goes private, and the endpoint answers 404 to a request with
    no token (that is what a private repository does, not a 403);
  * the release is tagged with something the app cannot read a version out of,
    like v1.18.0-rc1 or a date, and the notice is silent for that release;
  * the APK is attached without a sha256 digest, and the app refuses to install
    a file it cannot verify - which looks exactly like the updater being broken.

This asks the endpoint the same question the app asks, with the same absence of
a token, and fails loudly on all three. Run it in CI on every push so the
answer is known before a release is cut, and run it by hand after publishing.

    python3 tool/check_release.py
    python3 tool/check_release.py --body /tmp/latest.json   # a saved answer
"""

import argparse
import json
import re
import sys
import urllib.error
import urllib.request

REPO = "sneakersx200x-prog/Rc-design-suite"
URL = f"https://api.github.com/repos/{REPO}/releases/latest"

# The tag a release has to carry for the app to read it: vX.Y.Z+N, which is the
# version and the build. Anything else is a release the notice cannot see.
TAG = re.compile(r"^v\d+\.\d+\.\d+\+\d+$")

# The digest GitHub writes beside an uploaded asset: sha256 and 64 hex.
DIGEST = re.compile(r"^sha256:[0-9a-f]{64}$")


def fail(message):
    print(f"::error::{message}")
    return 1


def check(body):
    """The three questions, asked of one answer from the endpoint."""
    try:
        release = json.loads(body)
    except ValueError:
        return fail("the release endpoint did not answer with JSON")

    tag = release.get("tag_name", "")
    if not TAG.match(tag):
        return fail(
            f"the newest release is tagged {tag!r}, which the app cannot read a "
            "version out of; a release has to be vX.Y.Z+N"
        )

    if release.get("draft") or release.get("prerelease"):
        return fail(
            "the newest release is a draft or a prerelease, so /releases/latest "
            "would not return it to the app"
        )

    apks = [
        a
        for a in release.get("assets", [])
        if str(a.get("name", "")).lower().endswith(".apk")
    ]
    if len(apks) != 1:
        return fail(
            f"the release carries {len(apks)} APK assets; the app takes the first "
            "one it finds, so there has to be exactly one"
        )

    digest = apks[0].get("digest") or ""
    if not DIGEST.match(digest):
        return fail(
            f"the APK has no usable sha256 digest ({digest!r}); the app downloads "
            "nothing it cannot verify, so the notice would install nothing"
        )

    print(
        f"ok: {tag}, one APK, {digest}, "
        f"{apks[0].get('size', 0)} bytes, public and readable without a token"
    )
    return 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--body",
        help="check a saved answer instead of asking the endpoint",
    )
    args = parser.parse_args()

    if args.body:
        with open(args.body, encoding="utf-8") as handle:
            return check(handle.read())

    request = urllib.request.Request(
        URL,
        headers={
            "User-Agent": "ASTRUCT-update-check",
            "Accept": "application/vnd.github+json",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            return check(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        if error.code == 403:
            # Rate limited, not broken. A shared runner has 60 requests an hour
            # and this is one of them; the app on a phone makes one a launch.
            # It must not read as a pass, though: a warning that says "fine"
            # when nothing was checked is worse than no check at all.
            print(
                "::warning::the release endpoint rate-limited this runner, so "
                "the check did not run and today is not confirmed: the release "
                "may be unreadable and this run would not know"
            )
            return 0
        if error.code == 404:
            return fail(
                "the release endpoint answered 404 to a request with no token: "
                "the repository is private or has no release, and the app's "
                "update check is off"
            )
        return fail(f"the release endpoint answered {error.code}")
    except OSError as error:
        return fail(f"the release endpoint could not be reached: {error}")


if __name__ == "__main__":
    sys.exit(main())
