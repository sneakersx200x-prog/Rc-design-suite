# The service load had two paths, and one of them was wrong

The column's service axial is what the footing's crack check is measured
against. On 26 Dec the tree carried two ways to get it, and the numbers did not
agree. The measurement below is from the fixture project the tests build, at a
service areal load of 8.895 kN/m2, per beam line:

| line | old path | new path | diff | old envelope max | new envelope max |
|------|---------:|---------:|-----:|-----------------:|-----------------:|
| X1   |   24.080 |   25.849 | +7.3 % | 144.482 | 155.094 |
| X2   |   24.487 |   29.650 | +21.1 % | 146.925 | 177.900 |
| X3   |   24.080 |   25.849 | +7.3 % | 144.482 | 155.094 |
| Y1   |   29.214 |   28.114 | -3.8 % | 219.105 | 210.854 |
| Y2   |   33.505 |   34.180 | +2.0 % | 251.287 | 256.349 |
| Y3   |   33.505 |   34.180 | +2.0 % | 251.287 | 256.349 |
| Y4   |   29.214 |   28.114 | -3.8 % | 219.105 | 210.854 |

## What the old path did

It rebuilt the service line load as

    computeBeamLineLoads(...).shearKNm.first + wall + self weight

`shearKNm` is the load that *produces* the panel shear - "his Q" - not the
line's service load. So the old path fed the footing's crack check a number
built from a different question, off by up to 21 %.

## What replaced it

The service reaction comes from the same solve as the design reaction:
`BeamLineDesign.serviceSpanLoadsKNm`, one value per span, wrapped by
`reactionEnvelopeWithLoads` and multiplied by `serviceReactionFactor`. One
source for the number, so the crack check and the design cannot disagree.

The old path's function, `serviceLineKnm`, is gone. `serviceArealKnm2` stays:
the tests and `frame3_for_model` still use the service areal load itself.

## How it was found

By running both paths side by side on the fixture and printing the table above,
before deleting either - not by reading the two implementations and preferring
one. The difference is not a constant, which is what ruled out "two ways of
writing the same thing".
