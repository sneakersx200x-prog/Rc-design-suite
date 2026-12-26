// The concrete modulus, in one place.
//
// ECP 203-2025 prints an expression for E_c, and no page has been read for it
// in this tree: docs/specs/portal_frame.md records the value it carries as
// "not read in this pass - it is the value the app already uses elsewhere". So
// the number below is NOT a verified clause value, and nothing that prints it
// may present it as one.
//
// It lives here anyway, and that is the point: three call sites computed
// 4400 sqrt(f_cu) separately (the portal frame, the frame influence line, and
// the slab deflection), and two other engines refused their checks because no
// source for E_c was held. One function, one number, one place to correct when
// the page arrives - and the refusal stays until it does, because a shared
// unverified constant is not a citation.
//
// This is a decision, not a clause: keep the number the app already uses, so
// nothing moves tonight, and make its absence of a source impossible to miss.
import 'dart:math' as math;

/// The app's E_c in N/mm2, from f_cu. See the note above: unverified.
double ecMpa(double fcu) => 4400 * math.sqrt(fcu);

/// Where the number came from, for any line that prints it.
const String kEcSourceLine =
    'E_c = 4400 sqrt(f_cu), N/mm2: the value this app has always used. No page '
    'has been read for it in this tree, so it is not presented as a clause '
    'value';
