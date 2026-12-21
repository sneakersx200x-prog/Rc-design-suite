# The workbook's column route, as read from build399

Recorded from Main's cell-by-cell read of the Columns sheet in build399, first
active row, a corner with a final 500 x 500. It is the reference the app has to
reproduce, and it is to be verified cell by cell against the file before any
engine change is called done. Where this note and a cell disagree, the cell wins.

1. The two moments are born in the calc block, one row per position, and reach
   the design as Columns V and W, multiplied by a switch that includes frame
   moments at all.
2. Axial: the axial T is the sum of the reaction, the storey load and the
   column self weight. The location type picks a factor: 1.10 interior,
   1.25 edge, 1.40 corner.
3. Both moments become eccentricities. ex is the moment about b over the axial,
   ey is the moment about h over the axial. The perpendicular moment enters the
   design here, at step one.
4. The equivalent axial load that picks the size: the axial times the location
   factor, or the axial times one plus six times the eccentricity over the
   section, in each direction, with a slenderness term and a minimum
   eccentricity of five percent of the section. Both directions appear in the
   same expression, symmetric. This is what sets the section, not the check.
5. Three sizing passes follow, then a group floor: a group is never thinner
   than the group above it.
6. Design moments on the final section: each is the greater of a minimum
   eccentricity moment and the frame moment plus slenderness, one per axis.
7. Biaxial step. A factor beta is computed from the axial against the section
   and the concrete, clamped between 0.6 and 0.8. One axis governs, chosen by
   comparing the two moments each over its own effective depth. The governing
   moment stays as it is and the other axis's moment is added to it, weighted
   by beta and scaled by the ratio of the two effective depths. The design
   moment can nearly double when the two directions are comparable.
8. Utilisation is the greater of the two axes against the section's capacity in
   each direction.

The sentence to carry into the code: the perpendicular moment is not a
decoration. It enters twice, once as the eccentricity in the equivalent axial
load that chooses the section and once folded into the governing moment through
beta. A design on one moment misses both, and the bigger miss is the second.

## His stated limit, copied and not fixed

Interior-joint unbalanced moments are not computed from the beam analysis.
Interior columns are checked with the interior factor and minimum eccentricity
only. That is his limitation, and it is why our interior numbers differ from
his. His interior is not a target.
