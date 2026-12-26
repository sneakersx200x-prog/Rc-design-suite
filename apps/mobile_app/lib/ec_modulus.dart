// The concrete modulus, in one place, with the clause behind it.
//
// ECP 203-2025, cl. 2-3-2-3-1 «معامل المرونة» (the modulus of elasticity),
// printed p.2-23, Eq [2-1]:  E_c = 4400 sqrt(f_cu) N/mm2, with f_cu the
// characteristic cube strength in compression from cl. 2-3-2-1. The parent
// clause is 2-3-2-3 «خواص التشكل والتغير البعدي للخرسانة». Read from the page
// itself: PDF 50 prints «٢٢-٢», 51 «٢٣-٢», 52 «٢٤-٢», and p.2-23 is PDF 51.
//
// f_cu, not f_c. The clause takes the cube strength the app already carries as
// fcu; there is no cylinder strength anywhere in this tree, and a modulus
// computed from one would not be this clause's number.
//
// The same clause prints Poisson's ratio, cl. 2-3-2-3-2, Eqs [2-2-a] and
// [2-2-b]: v = 0.20 for uncracked concrete and v = 0.00 for cracked. A
// calculation that uses 0.20 on a cracked section is not this clause's value.
//
// Three call sites used to compute 4400 sqrt(f_cu) separately - the portal
// frame, the frame influence line and the slab deflection - and two engines
// refused their checks for lack of a source. One function, one number, one
// citation.
import 'dart:math' as math;

/// E_c in N/mm2, cl. 2-3-2-3-1, Eq [2-1], p.2-23.
double ecMpa(double fcu) => 4400 * math.sqrt(fcu);

/// Where the number came from, for any line that prints it.
const String kEcSourceLine =
    'E_c = 4400 sqrt(f_cu), N/mm2: ECP 203-2025 cl. 2-3-2-3-1, Eq [2-1], '
    'p.2-23, with f_cu the cube strength of cl. 2-3-2-1';
