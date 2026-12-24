# The load-case contract

Three modules are written apart: gravity, wind, earthquake. This document is
what makes them join. A **producer** turns a load into a case; a **consumer**
combines cases. Neither imports the other, and a producer can be tested with no
consumer in the build.

The code that defines it: `lib/case_contract.dart`. The reference consumer:
`lib/combination_engine.dart`. A producer that satisfies the contract without
being either real module: `FakeProducer` in `test/case_contract_test.dart`.

## 1. What a case is

| field | type | meaning |
| --- | --- | --- |
| `name` | String | what the report prints, e.g. `D`, `S`, `W-east`. Not empty. |
| `type` | `LoadCaseType` | which combination the case may enter: `dead`, `live`, `earthPressure`, `wind`, `seismic`, `thermal`, `dynamic`. |
| `effects` | `Map<String, double>` | effect key to value, in the unit the key publishes. Absent key = this case produces no such effect. |
| `complete` | bool | false when the producer could not finish. Defaults to true. |
| `reason` | String? | why it is incomplete. Required when `complete` is false, forbidden when it is true. |

### Effect keys and units

| key | quantity | unit | sign |
| --- | --- | --- | --- |
| `N` | axial force | kN | compression positive |
| `Vx`, `Vy` | shear along the global x and y axes | kN | positive along the axis |
| `Mx`, `My` | bending about the global x and y axes | kNm | right-hand rule |
| `T` | torsion about the member's own axis | kNm | right-hand rule |

An effect outside this list is added with the module's own prefix (`wind.` ,
`seis.`) and its unit written into this table in the same commit that first uses
it. A published name is never reused for a different quantity: `N` is kN of
axial force in every module, or the envelope adds two different things.

## 2. What a producer owes

1. **One case per load type it produces, unless the cases are alternatives.**
   Two cases of one type are ambiguous, not a sum, and the consumer refuses the
   pair. The exception is a load that acts along one axis or another and never
   along both at once. A case marks it with `alternative: true`; the consumer
   **enumerates** across alternatives and **sums** across types, and an
   unmarked pair of one type is still refused.

   **Amendment from the wind branch, for the seismic and frame agents to read.**
   Section 7.2 asks wind for `W-x`, `W-y` and `W-base`, which is three cases of
   one type, and the rule above refuses them. The rule is right for a pair that
   would be summed - a dead load split across two cases adds, and a consumer
   that added it would double the load - and it cannot see the case where the
   two are alternatives. Wind along x and wind along y are that second case: a
   building is designed for each direction and for neither sum. So wind
   produces **`W-x` and `W-y` only**, both carrying `alternative: true`, and
   **`W-base` is dropped**: its base shear is already `Vx` and `Vy` inside the
   directional cases, so a third case carrying the same number is a duplicate
   that becomes a double count the moment anything enumerates cases without
   reading them.
2. **The published keys and units.** A module that works in N or in mm converts
   before it hands the case over.
3. **A value it computed.** A case is not a place for a default: if the wind
   speed was not entered, the case is incomplete, not a case of zero wind.
4. **An honest incompleteness.** When a required input is missing, the case is
   returned with `complete: false` and a `reason` that names the missing input
   and the clause that asked for it. The producer does not drop the case
   silently and does not return zeros.
5. **Nothing about the consumer.** A producer does not know which combinations
   exist, and does not pre-multiply by a load factor.

## 3. What the consumer guarantees

1. **An incomplete case never enters an envelope.** It is named in the report,
   with the producer's own reason, and every combination that needs it is not
   produced.
2. **A combination is produced only when all of its case types are present.** A
   wind combination with no wind case is not a zero: it is a combination nobody
   asked for, and it is left out with a note.
3. **Wind and earthquake are never in one combination** (203 p.3-2). Both
   families are produced side by side and the envelope takes the larger.
4. **Every envelope value names the combination that produced it**, and the
   envelope keeps both the largest and the smallest per effect.
5. **The floor is applied and reported.** U is not allowed below (3-1) for the
   maximum-load combinations; where the floor raised a value, the result says so.

## 4. How a case says it is incomplete

```dart
LoadCase(
  name: 'S',
  type: LoadCaseType.seismic,
  effects: const {},
  complete: false,
  reason: 'إزاحة الدور المرنة (d_e) مش مدخلة، فالقص الزلزالي مش محسوب.',
)
```

The reason is the sentence the screen shows, so it names the input, not the
module's mood. An incomplete case may carry no effects at all; that is what
"produced nothing" looks like.

## 5. How a producer checks itself with no consumer

```dart
for (final c in myModule.produce()) {
  expect(caseContractViolations(c), isEmpty, reason: c.name);
}
```

`caseContractViolations` returns the contract breaches as sentences: no name, a
complete case with no effects, an incomplete case with no reason, a reason on a
complete case, an effect with no name, a value that is not a finite number. An
empty list is a case the consumer can take.

A producer is expected to carry that loop in its own test file. That is the
whole point of the contract: the wind and seismic modules can be green on their
own branches before either meets this consumer.

## 6. What is not in the contract

- **The load factors.** They belong to the consumer (203 3-2-1-1 branch b).
- **The building use.** `alpha` is asked once by the consumer; a producer does
  not guess it.
- **Element design.** A case carries effects, not reinforcement.

## 7. Producers, their cases, and the effects they fill

This table is what the merge is checked against. It is written per producer and
per case, with the effect keys of section 1 and the gap named wherever a
producer cannot fill something. A gap is not a defect in the contract: it is the
work item that has to exist before a case can be produced at all.

### 7.1 Earthquake - `lib/seismic_engine.dart` (exists, tested)

| case | type | effects filled | unit | source |
| --- | --- | --- | --- | --- |
| `S-<level>`, one per storey | seismic | `Vx` = storey shear; `My` = overturning moment above that level; `T` = torsional moment `e_ai F_i` | kN, kNm | `SeismicValues.designForces[k].shearKN`, `.overturningKNm`, `.torsionKNm` |
| `S-base` | seismic | `Vx` = base shear; `My` = total overturning moment | kN, kNm | `SeismicValues.designBaseShearKN`, sum of `overturningKNm` |

Two conditions on that producer, both already enforced inside it:

- the case carries the **design** forces, i.e. after the 1/(1-theta) factor of
  8-8-2-2 p.151 where that band applies. Handing the unamplified `forces` to a
  combination would lose up to 25% of every seismic force;
- a run that ends `incomplete` or `refused` produces **no case at all**, not a
  case of zeros. `SeismicReport.values` is null in exactly those runs, so the
  producer has nothing to hand over and says why.

**Gaps this producer cannot fill:**

| what is missing | why | whose job |
| --- | --- | --- |
| element actions - `N`, `Mx`, `My`, `Vy` on a column or a beam | 8-7-3-2-3 p.138 distributes the storey forces to the resisting members by their actual stiffness with rigid diaphragms. That is a frame analysis on the storey forces, and this module does not run one. | the frame solver, consuming `designForces` |
| the vertical component `a_vg` as a case | the module computes the vertical spectrum (8-4-2-3 p.124) but 8-7-3-5-2 p.145 takes it for six element classes only, and no element of the app is in one of them yet | the element that first needs it |
| accidental torsion as a separate case | `T` is carried on the storey case; the amplified form (`delta`, eq 8-20 p.139) is a display value, not a second case | the merge |

### 7.2 Wind - `lib/wind_engine.dart` (on another branch, not merged)

The shape below is what the contract needs from it, written from its reference
data (`docs/references/wind-coefficients.json`, ECP 201 7-6-2 p.90). The wind
agent should treat it as the target, and correct it where the module does
something better.

| case | type | effects filled | unit | source |
| --- | --- | --- | --- | --- |
| `W-x`, `W-y` | wind | `Vx` or `Vy` = storey force in that direction; `My` or `Mx` = overturning above that level | kN, kNm | storey forces from the surface pressures |
| ~~`W-base`~~ | - | dropped, see 2.1: the base shear is `Vx` and `Vy` in the two directional cases, and a third case carrying it is a duplicate | - | - |

**The conversion step.** The wind module works in pressures - `q Ce Cs` per
surface, kN/m2 - and the contract carries forces and moments. Somebody has to
multiply a pressure by a tributary area and add the windward and leeward faces
before a case exists. That step belongs to the producer, not to the consumer: a
consumer that received a pressure in an `N` slot would add it to an axial force
in kN and print a number with no meaning. If the wind module keeps pressures as
its public output, it needs a thin adapter that owns the area integration, and
that adapter produces the cases above.

**Gaps this producer will hit:**

| what is missing | why | whose job |
| --- | --- | --- |
| internal pressure `C_i` | table (7-4) and figure (7-2-b) p.90 are recorded as not read in the reference data; the external coefficients are | the wind agent, by reading the page |
| `C_s` for a building 60 m or taller | annex 7-A eq (A-1) p.104; below 60 m `C_s = 1.00` and the case is complete | the wind agent |
| the conversion from pressure to storey force | not a code question, an integration one; the tributary areas come from the model | the producer, or its adapter |

### 7.3 Gravity - the existing frame and load modules (in the build)

| case | type | effects filled | unit | source |
| --- | --- | --- | --- | --- |
| `D` | dead | `N`, `Mx`, `My`, `Vy` for the element under gravity | kN, kNm | the frame solution under the dead load |
| `L` | live | the same, under the live load | kN, kNm | the frame solution under the live load |

The gravity cases are the ones that already exist in the element engines; the
merge turns them into cases rather than changing what they compute. A gravity
producer that carries `deadFactor = 1.4` inside its own result has already
applied a combination factor, and that must be removed before it produces a
case: the factor belongs to the consumer (section 6).

### 7.4 What the table is for

At the merge, every producer is checked against two lines: the cases it produces
match its row, and `caseContractViolations` is empty for each. A producer whose
row names a gap produces its case **without** the missing effect - the key is
absent, not zero - and the consumer leaves out every combination that would have
needed it only if the whole case is missing. An absent key inside a present case
is a contribution of nothing, which is the honest answer for an effect that load
does not produce.

## 8. The wind-to-case adapter

The wind module works in pressures; the contract carries forces and moments. The
adapter is the small mechanical piece between them, and this section is its
specification so that it is built once, not argued at merge time.

### 8.1 What it takes from the wind module

| input | shape | unit | where it comes from |
| --- | --- | --- | --- |
| surface pressure per face per level | a value for each face of each storey band: windward, leeward, and the two side faces | kN/m2 | `q Ce Cs` (ECP 201 7-6-2 p.90 and the reference coefficients) |
| the sign of each pressure | positive = pressure onto the surface, negative = suction | - | the reference data's own note: "الإشارة السالبة = سحب، والموجبة = ضغط على السطح" |
| the level each pressure belongs to | storey index, or the height band it applies over | - | the wind module's own level model |
| the wind speed and the terrain inputs it used | for the report line, not for the arithmetic | m/s, - | the wind module's inputs |

If the wind module hands over a single net pressure per level instead of per
face, the adapter is simpler but must still say which faces that net covers, so
the report can print it.

### 8.2 The area it multiplies by, and where that area comes from

The tributary area is a property of the building, not of the wind, and the
adapter reads it from the building model:

- **per face, per storey:** `width of that face in plan` x `tributary height`,
  where the tributary height is the storey height, except that the top storey
  takes the half-storey above its floor and the bottom storey the half below
  it - the same convention the frame loads already use for the storey masses.
- **the width comes from the plan geometry** (the same dimensions the seismic
  module takes for `e_ai = 0.05 L`), not from the wind module and not from a
  typed number on the wind screen.
- **a face whose area is zero** (a closed face, a parapet not modelled) produces
  no term and no zero pressure: the face is absent, and the report says which
  faces were used.

### 8.3 How windward and leeward become one force

For one direction and one storey:

```
F = ( p_windward x A_windward ) + ( p_leeward x A_leeward ) + ( p_side x A_side )
```

with every pressure carrying its printed sign. Because the leeward pressure is
suction (negative) and acts on the far face, its contribution is **added**, not
subtracted, once the sign and the face normal are both taken into account: the
two faces push the building the same way. The side faces cancel on a symmetric
building and are carried when they do not - they are where the cross-wind and
torsional components come from.

The result enters the contract as:

| effect | meaning | sign |
| --- | --- | --- |
| `Vx` or `Vy` | the storey force along the global axis of the wind direction | positive along the axis |
| `My` or `Mx` | the overturning moment of that force about the other axis, at the foundation level | right-hand rule |
| `T` | the torsional moment, when the resultant is eccentric to the shear centre | right-hand rule; absent when no eccentricity was computed |

The adapter does not apply a load factor, does not combine, and does not design
an element. It converts one module's units into the contract's units and stops.

### 8.4 When the wind result is incomplete

Per section 4, the adapter produces **no case at all** and passes the module's
own reason through. The three known reasons:

| reason | source |
| --- | --- |
| internal pressure coefficient `C_i` not read | table (7-4) and figure (7-2-b) p.90 |
| `C_s` for a building 60 m or taller | annex 7-A eq (A-1) p.104; below 60 m `C_s = 1.00` |
| the design wind speed not entered | the wind module's own input |

A partially converted case - windward filled, leeward missing - is not an
incomplete case, it is a wrong one, and the adapter does not produce it.

## 9. Unfactored effects: the factor belongs to the consumer

**Rule.** A producer emits **unfactored** (characteristic) effects. Every load
factor in this system lives in the consumer, in `lib/combination_engine.dart`,
next to the equation that states it. A producer that multiplies by 1.40 has
already chosen a combination, and the consumer will then multiply again or miss
the case entirely.

**The engines that currently violate it** - the merge checklist, not a surprise:

| file | what it carries | what the merge does |
| --- | --- | --- |
| `lib/column_engine.dart` | `ColumnsConfig.deadFactor = 1.4`, and `pu` is built with it - the design axial force is already factored | expose the unfactored D and L reactions beside `pu`; the case takes those |
| `lib/beam_loads.dart` | `model.deadFactor` on the wall and self weight inside the moments and shears | same: the unfactored moment and shear per load type |
| `lib/frame_loads.dart` | `deadFactor` and `liveFactor` applied to the joint loads | the frame must be solved under D and under L separately for the cases to exist |
| `lib/line_frame.dart` | `deadFactor` on the line's dead load | follows `frame_loads` |
| `lib/load_model.dart` | carries `deadFactor` and `liveFactor` as model fields | the fields stay for the existing screens; the case path does not read them |
| `lib/loads_engine.dart` | produces `ultimateFloor` and `ultimate`, a combination already | the case path takes the characteristic `deadFloor` and `liveFloor` |
| `lib/building_model.dart` | `deadFactor` getter, hard-coded 1.4 | the case path does not read it |

None of these is a defect in what those engines compute today: they design an
element on one combination, and that is what the screens show. It becomes a
defect only when one of them is used as a producer, and the fix is to expose the
unfactored pair rather than to change the design path. The seismic module
already follows the rule: it emits `designForces`, which carry the P-Delta
factor the code states (8-8-2-2 p.151) and no load factor, because that factor
is part of the action and not part of the combination.
