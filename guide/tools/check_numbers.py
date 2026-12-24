#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Guard for the two-axis provenance on a guide card.

Every number a card prints must carry the clause, the printed page, and the
kind of number it is. A number that cannot fill all three does not go on the
card, so this fails the build rather than warning.

    python3 tools/check_numbers.py apps/mobile_app/guide/stairs-guide.json

Rules, each one a failure:
  1. kind must be one of printed, computed, refused.
  2. a number has a non-empty value and a non-empty label.
  3. a `printed` number has a non-empty clause AND page. A printed number with
     no page is a number nobody can go and check, which is the defect this
     whole rule exists to stop.
  4. a `computed` number has a non-empty clause: the equation it came from is
     printed even when its result is not.
  5. a `refused` number says why in its label or its clause - something must
     be there to explain the refusal.
  6. no number appears with two different kinds inside one step.
  7. source must be one of code, codeUnverified, book, workbook, office, statics.
  8. every number names the FILE it was read from, beside the page, because a
     page number and a clause number that both look right can still come from
     the wrong edition. The file hash is the only thing that tells them apart:
     ECP 203/2025 and ECP 203/2018 print different alpha_c for one clause.
  9. `computed` with source `codeUnverified` is allowed and is the dangerous
     case: the badge must carry both marks. Reported, not failed, because the
     card is honest and the reader has to see both.
"""
import json, sys

KINDS = {'printed', 'computed', 'refused'}
SOURCES = {'code', 'codeUnverified', 'book', 'workbook', 'office', 'statics'}


def check(path):
    d = json.load(open(path, encoding='utf-8'))
    bad = []
    total = 0
    counts = {k: 0 for k in KINDS}
    both = []
    for s in d.get('steps', []):
        seen = {}
        for nb in s.get('numbers') or []:
            total += 1
            n = s.get('n', '?')
            where = 'step %s (%s)' % (n, s.get('title', ''))
            kind = nb.get('kind')
            label = (nb.get('label') or '').strip()
            value = (nb.get('value') or '').strip()
            clause = (nb.get('clause') or '').strip()
            page = (nb.get('page') or '').strip()
            source = (nb.get('source') or '').strip()
            if source not in SOURCES:
                bad.append('%s: source %r not in %s' % (where, source, sorted(SOURCES)))
                continue
            if kind not in KINDS:
                bad.append('%s: kind %r not in %s' % (where, kind, sorted(KINDS)))
                continue
            counts[kind] += 1
            if not label or not value:
                bad.append('%s: empty label or value' % where)
            if kind == 'printed' and (not clause or not page or clause == '—' or page == '—'):
                bad.append('%s: printed %r has no clause/page - it cannot be checked on the page'
                           % (where, value))
            if kind == 'computed' and (not clause or clause == '—'):
                bad.append('%s: computed %r names no clause' % (where, value))
            if kind == 'refused' and clause in ('', '—') and page in ('', '—'):
                bad.append('%s: refused %r says neither clause nor page' % (where, value))
            f = (nb.get('file') or '').strip()
            if not f:
                bad.append('%s: %r names no file - a page without a file cannot be checked'
                           % (where, value))
            if kind == 'printed' and source == 'codeUnverified':
                both.append('%s: printed %r on a disputed clause - the badge must show the '
                            'file it was printed in AND that the clause is disputed'
                            % (where, value))
            if kind == 'computed' and source == 'codeUnverified':
                both.append('%s: computed %r sits on an unverified clause - the badge must '
                            'show BOTH marks, not one' % (where, value))
            key = (label, value)
            if key in seen and seen[key] != kind:
                bad.append('%s: %r is %s and also %s' % (where, value, seen[key], kind))
            seen[key] = kind
    return total, counts, bad, both


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    rc = 0
    for path in sys.argv[1:]:
        total, counts, bad, both = check(path)
        print('%s: %d numbers - %s' % (
            path.split('/')[-1], total,
            ' · '.join('%s %d' % (k, counts[k]) for k in ('printed', 'computed', 'refused'))))
        for b in bad:
            print('  FAIL ' + b)
        for b in both:
            print('  BOTH ' + b)
        if bad:
            rc = 1
    return rc


if __name__ == '__main__':
    sys.exit(main())
