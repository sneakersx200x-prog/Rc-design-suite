# Clause indexes — how a clause number is judged

These files are the official contents lists of the codes the app cites, transcribed
row by row, and they are the only thing a clause number is looked up in.

## Files

| File | Code | Chapter | Status |
|---|---|---|---|
| `clause-index-ch1.tsv` | ECP 203/2025 | 1 | complete (4 clauses, 3 pages) |
| `clause-index-ch2.tsv` | ECP 203/2025 | 2 | partial |
| `clause-index-ch3.tsv` | ECP 203/2025 | 3 | complete |
| `clause-index-ch4.tsv` | ECP 203/2025 | 4 | complete |
| `clause-index-ch5.tsv` | ECP 203/2025 | 5 | 72 read, 5 UNREAD (the print has no p.5-35/5-36) |
| `clause-index-ch6.tsv` | ECP 203/2025 | 6 | partial |
| `clause-index-ch7.tsv` | ECP 203/2025 | 7 | complete |
| `clause-index-ch8.tsv` | ECP 203/2025 | 8 | partial |
| `clause-index-ch9.tsv` | ECP 203/2025 | 9 | complete (17 rows) |
| `clause-index-201-ch7.tsv` | ECP 201/2012 | 7 | partial |
| `clause-verdicts.tsv` | — | — | page-earned wrong verdicts |
| `edition-check.tsv` | 203/2025 vs 203/2020 | — | 27 rows compared |
| `execution-tolerances.tsv` | ECP 203/2025 | 9 | 48 tolerance rows, pp.9-18…9-25 |
| `open-clause-gaps.tsv` | — | — | clause branches that exist but are not reachable |

An index that lives in a branch of its own is an index nobody finds. Chapter 3
and chapter 5 were written on their own branches and are here now, with the
rest.

Columns: `printed_groups | app_number | page | title`. `printed_groups` is what the
page or the contents list actually prints; `app_number` is what the app cites.

## The rules

1. **The printed order is not proof. The number is verified against the official
   contents list.** Reversal is a tool that reaches the index, not a law.
2. **If the number is not in the index, it is undetermined — not right and not
   wrong.** This is the whole rule. Nothing else overrides it.
3. **"Wrong" is earned by reading the page**, and only by reading the page: the page
   shows a different number, or shows no such number. Every such verdict lives in
   `clause-verdicts.tsv` with its page and its evidence. Nothing else fails the gate.
4. **A number in the code must be in the application's order.** If it is written in
   the print order it is wrong even when it matches a page. Example: `6-1-3-6` in
   `lib/` is `6-3-1-6`.
5. **The two codes print in opposite orders.** ECP 203 prints its clause numbers
   with the groups reversed (printed `3-8-6` = app `6-8-3`); ECP 201 prints them in
   normal order (printed `7-6-2` = app `7-6-2`). Reversing a 201 number invents an
   error.
6. **A number absent from a complete list is still undetermined.** A contents list is
   not exhaustive at every depth: ECP 203 chapter 4 prints five-group numbers but not
   six-group ones, chapter 8 stops at 8-4-2, and ECP 201 chapter 7 stops at 7-5 while
   the app cites 7-5-6. Completeness of the transcription says nothing about the depth
   of the original.
7. **A page number is not a clause.** `6-80` is page 6-80; `6-12` is a clause. The tool
   decides with the chapter's highest printed section number.
8. **A table number is not a clause.** `Table 6-13-a` is a table; `6-13` next to it is
   page 6-13.
9. **A clause number that is not printed in the adopted edition cannot stand as a
   citation.** It may appear only as a note saying it is not printed.
10. **A file may cite another code.** The citation's code comes from the source line
    (`'201 7-1-3'`) or from the file's own declaration; otherwise it is ECP 203.

## Status field

The first line of each file is `# status: complete` or `# status: partial`. It records
how much of the contents list has been transcribed. It is bookkeeping, not a verdict:
rule 2 and rule 6 hold either way.

## How it is checked

`guide/tools/reverse_clause.py` reads these files and every `lib/**.dart`:

```
python3 guide/tools/reverse_clause.py --repo . --scan --strict
```

It runs in `apps/mobile_app/tool/preflight.sh` as the mandatory step
`citation-reversal`, so every push reverses every number and looks it up. It fails
only on a number listed in `clause-verdicts.tsv`.

## Rule: when the page matches but the number does not, try the reverse first

ECP 203/2025 prints a clause number on the page with its groups reversed relative to the
clause tree: the page shows `٤-٤-٣-٢` where the tree number is `2-3-4-4`. Chapters 2, 4
and 6 are confirmed by page reads (ch2 p.2-38, ch4 p.4-43, ch6 p.6-34 and p.6-92). ECP
201 prints its numbers naturally - the wind files cite `201 7-1-3` and the loads book
prints it that way - so the reversal is not universal and the code decides, not the
habit.

So when a citation's page and subject both match the print and the number is not found:
1. reverse the groups and look again; a match is a **reversed** number, fixed by writing
   the number the right way round, with no page read needed beyond the one that showed it;
2. only when the reversal is absent too is the number a candidate for **not printed**,
   and that verdict still needs its own page read.
"Reversed" and "not printed" are different findings with different repairs. A number
whose reversal is itself (a palindrome such as 4-3-4) can never be a flip.

Every row in `clause-verdicts.tsv` carries this check in its evidence column.

## Rule: a reversal collision means the number alone identifies nothing

The reversal rule says that where the page and the subject match but the number does not, reverse
the groups before calling the clause missing. That rule has a blind spot, and chapter 4 prints it.

- p.4-47 prints `4-3-2-4` and it is the clause the app calls **4-2-3-4** (إعادة توزيع عزوم اللي
  للمنشآت غير المحددة إستاتيكيا).
- p.4-70 prints `4-2-3-4` and it is the clause the app calls **4-3-2-4** (the crack-limit
  exemption, الحالات التي يمكن الاستغناء فيها عن حساب حالة حد التشخير).

Two different clauses whose printed numbers are each other's reversal. Applying the reversal rule
to either one turns a correct reading into a false one. So:

**A number alone never identifies a clause. The subject printed on the page identifies it, and the
number is confirmed against that page. Where two clauses are reversals of each other, the reversal
rule cannot be applied at all; only the page can settle it.**

This is the same principle as the rule above it, stated as a limit: the index, the contents list
and the reversal tool all narrow the search. None of them decides. The page decides.

## A note about behaviour is history unless it carries a date

**قاعدة: أي ملاحظة بتوصف سلوك التطبيق هي تأريخ، إلا لو معاها التاريخ أو الـcommit اللي كانت صح فيه.** الملاحظة اللي بتوصف الكود المطبوع (بند، صفحة، رقم) مش محتاجة تاريخ، لأن الورق ما بيتغيرش.

الحالة اللي ولّدت القاعدة (٢٥/١٢/٢٠٢٦): `beam_guide.dart:367` كان بيقول إن القواعد بتحسب طول السيخ `٢ × ١٢φ` بدل `L_d`. الكود كان اتحوّل خلاص لـ`development_length.dart` (Eq 4-66، ص.٤-٥٠)، والملاحظة القديمة فضلت. اتقرت كأنها الحال، واتقالت للمستخدم على إنها خطر إنشائي، واتسحبت. الملاحظة اللي بتغلط في اتجاه «التطبيق غلط» أخطر من اللي بتغلط في اتجاه «التطبيق صح»، لأن حد بيبني عليها قرار.

الفحص: `python3 tools/check_note_dates.py` — بيطلّع كل ملاحظة سلوك من غير تاريخ. مش مربوط بالـgate، لأن أول تشغيل لقى **١٢٢ ملاحظة** في الـguides، وتأريخهم شغل يتعمل لما كل واحدة تتراجع، مش sed جماعي.

## 4. A note that says a feature is missing is the one most likely to be stale

**قاعدة: الملاحظة اللي بتقول «مش منفّذ» أو «ناقص» هي أكتر نوع بيتقادم، لأن الميزة بتتضاف والملاحظة بتفضل.** الملاحظة اللي بتقول «الرقم ده صح» أقل عرضة، لأن تغيير الرقم عادةً بيلمس ملاحظته.

العدّ الفعلي في ٢٥/١٢/٢٠٢٦: **٤ ملاحظات غلط اتلقوا في يوم واحد، كلهم من العيلة دي** — `footing 2×12φ` (الأناكريج كان متحل)، `lapMm = 1040` («مش محسوب من φ» والصح إنه ثابت في الوزن بس)، `devLen` (اتغيّر اسمه في `563346e6`)، و`beam_guide:103` («المحرك مابيعملش زيادة ٠٫٣٠٪» والكود بيعملها)، و`slab_guide:266` و`:326` («مش منفّذ» والاتنين منفذين). ملاحظات القيم كلها طلعت مطابقة.

يعني عند المراجعة: **ابدأ بملاحظات «مش منفّذ»**، وتأكد إن الميزة لسه غايبة قبل ما تسيبها.
