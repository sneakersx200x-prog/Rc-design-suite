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

1. **One case per load type it produces.** Two cases of one type are ambiguous,
   not a sum, and the consumer refuses the pair.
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
