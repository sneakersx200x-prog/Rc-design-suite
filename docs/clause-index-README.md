# The clause index for chapter 4

Four tables, kept in the repository so every agent reads the same ones. They
were built in one agent's environment and the other agents were told to use
them; a reference that only one agent can open is not a reference.

## The files

| File | What it is |
|---|---|
| `apps/mobile_app/tool/clause-index-ch4.tsv` | The chapter's clauses, read from the code's own contents list and the page footers: app number, printed number, title, page. |
| `apps/mobile_app/tool/chapter4-verified.tsv` | Each clause with its state: read on the page, or not yet. |
| `apps/mobile_app/tool/chapter4-contents-official.tsv` | The contents list exactly as the code prints it, unedited. |
| `apps/mobile_app/tool/app-citation-review.tsv` | Every chapter-4 number the app cites, with a verdict and the evidence or the fix. |

## The rules

- **The printed order is not evidence.** Chapter 4 prints 4-2-5 (p.4-33)
  before 4-2-4 (p.4-49). That is the book, not a transcription error, and the
  index records it so nobody "fixes" it.
- **The index decides, not the shape of the number.** A number that looks like
  a clause is not one: 4-2-2-3 is punching, and 4-2-4-2-3 is not printed at all.
- **Not in the index means undetermined, not wrong and not absent.** Absent is
  a finding that needs the page that should have carried the clause; "I did not
  find it" is not a finding.
- **A clause is verified when its subject was read on its page**, not when the
  number appears somewhere.

## Who writes

The clause readers write the two chapter tables; whoever corrects a citation in
the code writes its row in `app-citation-review.tsv`. Code changes and their
register rows go in the same commit.
