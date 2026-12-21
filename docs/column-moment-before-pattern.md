# Column joint moments before and after pattern loading

The before-picture, taken from lib/column_engine.dart modelColumnDesign on the
12-column grid (5,5,5 by 6,6), five floors, before any change to the frame
solve. The near-zero direction in every row is the middle support of a
continuous line: one load case with every span loaded leaves equal hogging
either side of an interior joint, so the column is handed the difference, which
is zero. A corner is an end support in both directions and reads both moments.

| group | type | mx | my | x by storey | y by storey |
| --- | --- | --- | --- | --- | --- |
| C1-G1 | corner | 69.1 | 88.8 | 31.5, 38.5, 39.7, 36.5, 69.1 | 42.4, 54.4, 55.7, 52.6, 88.8 |
| C2-G1 | edge | 61.5 | 0.0 | 29.9, 36.6, 37.2, 34.3, 61.5 | 0.0, 0.0, 0.0, 0.0, 0.0 |
| C4-G1 | edge | 4.5 | 69.0 | 0.0, 1.0, 2.2, 4.5, 1.8 | 36.4, 48.4, 48.7, 47.3, 69.0 |
| C5-G1 | interior | 3.6 | 0.0 | 1.0, 0.9, 0.2, 3.1, 3.6 | 0.0, 0.0, 0.0, 0.0, 0.0 |

After adding the pattern cases to the frame solve (solveLineFrameEnveloped in
lib/line_frame.dart: dead alone, then dead everywhere with live on one span at a
time, then dead and live everywhere, with the column joint moment taken as the
maximum over cases at each support and storey):

| group | type | mx | my | x by storey | y by storey |
| --- | --- | --- | --- | --- | --- |
| C1-G1 | corner | 69.1 | 88.8 | 31.5, 38.5, 39.7, 36.5, 69.1 | 42.5, 54.4, 55.7, 52.6, 88.8 |
| C2-G1 | edge | 61.6 | 9.5 | 29.9, 36.6, 37.2, 34.3, 61.6 | 4.7, 6.3, 6.1, 5.4, 9.5 |
| C4-G1 | edge | 7.4 | 70.6 | 2.8, 4.5, 5.6, 7.4, 7.4 | 36.9, 49.1, 49.2, 47.3, 70.6 |
| C5-G1 | interior | 16.6 | 18.7 | 7.2, 8.8, 8.3, 9.7, 16.6 | 10.0, 12.3, 12.0, 10.6, 18.7 |

Axial did not move: C4-G1 Pu 1700, C5-G1 Pu 2897 before and after, because the
axial comes from the beam's station envelope, a separate path.

No column section moved either, and the reason is worth recording: at these
columns the design moment is floored by the five percent minimum eccentricity
(34.0 kN.m at C4-G1 on a 400 section), so a frame moment of 7.4 never reaches
the sizing. The remaining distance to his 35.2 and 100.7 is the magnitude of
the frame moment itself, not the load case.
