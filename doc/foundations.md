# Foundations: the rules the engine has to follow

The reference reading is `ECP-foundations-6-69-to-6-79` (the reader agent's
notes on clauses 6-6-9 to 6-7-7 and the shear annex). This file records the
rules that change code, so a later change can be checked against them.

**Clause numbers in the print are reversed.** See `doc/clause-numbers.md`
before writing any of them.

## Prohibitions

- **6-7-3-1: a combined footing or a raft may not be analysed as a slab or as
  a beam.** Slab analysis (2-6), flat-plate analysis (5-2-6) and beam analysis
  (3-6) are all excluded. Such a foundation needs a soil-structure interaction
  analysis, and the app must say it is not supported rather than approximate it.
- **p. 4-25: slabs and footings resist shear by concrete alone**, by Eq 4-29.
  No shear stirrups are designed in a footing, and the app must not show any.

## Minimum thickness

- Footings **>= 300 mm**; pile caps **>= 400 mm**; both **>= the smaller
  column dimension**; plus the shear (4-2-2-1) and punching (4-2-2-3) rules.
- Slabs: 80 mm static, 120 mm dynamic (6-2-1-2-2, p. 6-4).

## Reinforcement

- Minimum: `max(0.25% mild, 0.15-0.18% high yield by fcu, 5 bars of 12 mm per
  metre = 565 mm2/m)` (6-7-1-2). Strip footings may use 10 mm.
- Shrinkage and temperature: **>= 0.10% of the section and >= 20% of the main
  steel** at the same level (6-7-1-3).
- 6-7-2-2-6: **no top steel** in isolated footings; **top steel required** in
  isolated pile caps.

## Distribution (6-7-2-2-5, Eq 6-59)

Square: uniform both ways. Rectangular: uniform in the long direction; in the
short direction `A_sm` is concentrated in a band over the column of width
`max(B, column dimension + footing thickness)`, with
`A_sm / A_s = 2B' / (A + B')` and `B' = B + footing thickness`.

## Critical sections

- Moments (6-7-2-2-2): at the column face, at mid-way between the column face
  and the edge of the support steel, at mid-way between the centre of a wall
  and the edge of the footing.
- One-way shear: `d/2` from the column face (Fig. 6-33).
- Punching: `d/2` from the column face (Fig. 4-13-4), with the perimeter by
  column position: interior `b+d by a+d`, edge `b+d/2 by a+d`, corner
  `b+d/2 by a+d/2`. With stirrups, measured from the end of the stirrup zone.

## Shear and punching values

| Case | Equation | Value |
|---|---|---|
| concrete, uncracked | 4-29 | `0.16 sqrt(fcu/gamma_c)` |
| concrete, cracked | 4-30 | `0.12 sqrt(fcu/gamma_c)` |
| absolute ceiling | 4-27, table 4-3 | `0.70 sqrt(fcu/gamma_c)`, <= 4.4 |
| moment neglect limit | 4-28, table 4-4 | `0.06 sqrt(fcu/gamma_c)` |
| stirrup contribution | 4-33 | `q_su = q_u - q_cu(cracked)` |
| punching, concrete | 4-46-a/b | `0.8 lambda_s (alpha_d d/bo + 0.2) sqrt` and `0.316 lambda_s (0.5 + a/b) sqrt` |
| punching ceiling | 4-46-c | `0.316 lambda_s sqrt`, <= 1.70 |
| punching with stirrups | 4-47-c | `0.45 sqrt(fcu/gamma_c)` |

`lambda_s = (1000/d)^0.25 <= 1`. `alpha_d` is 4 interior, 3 edge, 2 corner.
Table 4-4 is **not** a ceiling on `q_cu`: its numbers are `0.06 sqrt(fcu/gamma_c)`,
the moment-neglect limit, and using it as a ceiling would make the 0.16 factor
inoperative.

## Rigid or flexible (6-7-3-2)

Rigid (linear soil pressure) if either holds:
- `K_r = E_c I_b / (E_soil b^3) >= 0.500` [6-60a]
- the mean spacing between a column and its neighbour, both ways, is less than
  `1.75 / beta` with `beta = (K b / (4 E_c I_b))^0.25` [6-60b], Newton and metre.

Otherwise the foundation is flexible and needs a soil-structure interaction
analysis. The app currently assumes uniform or linear pressure without
checking `K_r`; that assumption has to be named on screen.

## Pile reaction in shear (6-7-2-3-4, Fig. 6-34)

Full reaction when the pile centre is at least half a pile diameter outside the
critical section; ignored when at least half a diameter inside it; linear in
between.

## Pile caps (6-7-2-4)

Strut-and-tie, planar or spatial. 6-7-2-4-2: where the spacing between pile
centres exceeds three pile diameters, the main steel is distributed over
`1.5` pile diameters, symmetric about the pile axis.

## Tie beams (6-7-5-2-3, p. 6-77)

The smaller dimension is not less than `clear span / 20`, and need not exceed
450 mm, provided the slenderness rule of 7-1-3-6 holds.

## Slabs on grade (6-7-4)

- Shrinkage and temperature: `mu = mu_f omega L / (2 f_s)` [6-61a], `mu_f` 1.5
  to 2.5 by soil.
- Structurally reinforced: `mu = 0.3 f_ctr / f_y` [6-61b], `f_ctr` from 4-71-b.
- Minimum: 0.25% mild, 0.15-0.18% high yield, 5 bars of 10 mm per metre both
  ways.

## Earthquake detailing (6-7-5-1) and pile stirrups (6-7-5-3-2)

Column and wall bars develop into the footing or cap for at least the bond
length; pile bars into the cap for at least the bond length; top steel resists
the tension moments. Pile stirrups are increased where the pile meets the cap
and extend into the pile for `5` pile diameters and at least 2 m from the
underside of the cap.
