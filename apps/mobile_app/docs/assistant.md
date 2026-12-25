# The assistant, and the reports it is fed by

Two features that are one loop: an engineer asks the app what a number means,
and when the app gets it wrong he says so in one tap, and the report he makes is
the thing the fix is written from.

## The assistant answers from the guides, offline

`lib/assistant/assistant_kb.dart` flattens the seven element guides the app
already ships - slabs, beams, columns, footings, pile caps, stairs, walls - into
one list. A step contributes its title, its check line, the sheet cell it comes
from, its note, its clauses with their pages, and the guide's own status word.

Nothing in that file is written by hand. A sentence in the assistant that is not
in a guide is a sentence it would be making up, and making up a clause number is
the failure the whole feature is built to avoid. When a guide gains a step, the
assistant gains it in the same commit; there is no second copy to keep in step.

The search (`assistant_search.dart`) is offline and runs on its own isolate:

- the question and the guides are normalised the same way - hamza forms, ya and
  alef maqsura, ta marbuta, tashkeel, and Arabic-Indic digits - so a word typed
  the way it is spoken finds the guide's spelling;
- fields are weighted: a word in a step's title says more about the step than
  the same word in a note;
- a clause reference typed on its own (`٤-٢-٢-٧`, `4-2-2-7`) is read as a
  reference and scored above any word match;
- **below the floor it returns nothing.** The screen then says "مش متأكد" and
  names the elements it does know, rather than answering with the nearest-looking
  step.

Where the assistant is reachable, and how far each door reaches:

- **the `؟` in the top bar of every sheet.** It is in the chrome
  (`SheetScaffold`), not on thirty screens, so a sheet cannot be built without
  it. `chrome_actions_test` holds that.
- **Settings**, beside the reports.
- **beside a field**, for the screens that build their fields with `SheetField`
  (slabs, levels, layout). The mark opens the assistant on the field's own name,
  which is the word the guide uses for it. The other screens' fields are built
  row by row inside their own cards, so they have the bar's door and not a mark
  of their own; that is the honest coverage today, not a claim that every field
  has one.

## Every clause says whether it was read

A citation can be formatted perfectly and be wrong: today's own work found a
citation pointing at a table while calling it a clause, a column guide citing
the deep-beam clause for stiffness, and guide citations pointing at a clause
that does not exist. An answer that prints one of those with the same confidence
as a read clause teaches the engineer to trust the wrong thing.

So the assistant carries the register's verdict into the answer. The register is
`tool/citations.txt` - the clause reader's own file, not a second list - and
`tool/gen_citation_status.py` copies it into `lib/citation_status.dart`, checked
by `tool/preflight.sh` so the copy cannot drift. Each of the register's words is
shown beside the citation, in the reader's language:

| register word | what the answer says |
| --- | --- |
| verified | «مقروء من صفحة الكود» |
| pending | «من الفهرس — لسه ما اتقراش من الصفحة» |
| printed | «رقم مطبوع — مش مقروء كبند» |
| workbook | «من الشيت — مش بند من الكود» |
| absent | «مش مطبوع في نسخة ٢٠٢٥» |
| old edition | «من طبعة أقدم» |
| not in the register | «مش في سجل البنود المقروءة» |

A table, a figure or an equation is not a clause, and the app makes no claim
about reading it as one: the reference speaks for itself. The online model is
given the same word in its grounding, so it says the same thing rather than
guessing.

**The number itself is printed only when the page was read.** A number on this
screen is read as "we checked this", and an engineer who quotes an unread clause
to a reviewer is the defect the rule exists to prevent. So a step whose clause
is pending, printed, a sheet cell, absent or unlisted shows the step and says
why it carries no number, in one line, before the guide's own paragraph - which
may quote the number, and the line above it says that is the guide speaking.
The online grounding follows the same rule, so the model never receives a
number the app withheld.

## The screen the question was asked from

The assistant is opened while the reader is standing on a sheet, and "why did
this fail" is about what is on that sheet. `moduleForScreenTitle` maps the
screen's title to its element, and that element's steps win a tie in the
ranking. It only decides a tie: a word that belongs to another element's guide
still reaches that element, and a screen that is not an element (settings,
reports, projects) bends nothing.

## A report is a file, not a request

The app is offline, so `بلغ عن مشكلة` in every sheet's top bar saves a report and
nothing else. What it carries, and what the sheet says before it is saved:

| Field | Where it comes from |
| --- | --- |
| screen, subtitle | the sheet's own title, passed by the chrome |
| version, build, commit | `app_version.dart` / `app_commit.dart` |
| the words on screen | the widget tree at the moment of the tap, duplicates dropped |
| the log | `AppLog`, a 200-line ring buffer fed by `FlutterError.onError` and `PlatformDispatcher.onError` |
| a picture | the one `RepaintBoundary` the app is wrapped in (`kAppBoundaryKey`) |
| what he wrote | his own words, or null when he wrote none |

Reports live in the app's private support folder, one file per report plus one
for its picture (base64, because the store is a text store). The reports page
exports the batch as two files of the same batch: `ASTRUCT-FEEDBACK/1` JSON for
a program to turn into a work list, and a text file for a person to read. Both
carry the schema line, so a report found on its own still says which version
wrote it.

## No secret in a report

The API key is never written to the log, never printed, and never in a report.
`redact()` in `feedback_capture.dart` removes anything that looks like a key -
`Bearer` tokens, `sk-`/`pk-`/`api-` strings, and any 40+ character unbroken
alphanumeric run - from every log line, every line of the screen, and the
engineer's own note before the report is written. Ordinary engineering text is
left alone: a report nobody can read is a report nobody fixes anything from.

## The online model is an optional door, and it is shut by default

`lib/assistant/online/` adds a model that can discuss the answer in free words.
It is configured with three empty fields in Settings - base URL, model, key -
and it works with any OpenAI-compatible endpoint, so no provider is baked in.

The order is fixed, and it is the order he set:

1. **The offline assistant is the assistant.** With no key the door says which
   field is missing, and the answer above it is still the guides' answer.
2. **Consent once.** Before the first question the app says that every question
   is counted against the key and that nothing about his project is sent unless
   it is in the question or in the guide steps. Agreeing is stored; the question
   is not sent otherwise.
3. **The preview.** Every question shows the exact payload - the question and
   the three highest-ranked guide steps, with their clauses - before anything
   leaves the phone.
4. **The prompt confines the model** to those steps, forbids inventing a clause,
   a table, an equation, a page or a number, and tells it to say "مش متأكد" when
   the steps do not cover the question.
5. **The reply is checked.** Any clause reference in it that the guides do not
   carry is listed separately as the model's, not the app's.
6. **A failure is not a dead end.** No network, an HTTP error or a body in the
   wrong shape leaves the guide answer standing, says which failure it was, and
   keeps the question in the box.

`askOnline` is the only code that touches the network, it is called only from
that button, and the app makes no request at launch or in the background.

## The key: where it is, and where it is not

The key lives in its own file under the app's private folder (`online/key.txt`),
never in the settings JSON, never in a log, never in a report, and `redact()`
takes anything that looks like one out of a report before it is written.

It is **not** in a hardware keystore. `flutter_secure_storage` is the right home
for it and it is a native plugin: it changes the Android build, and this branch
was written where no Android build could be run to prove one. A plugin that
breaks the APK for every engineer is a worse trade than a key in the app's
private folder. The upgrade is one plugin and one build check, and until that
check exists this file says so rather than promising otherwise.

## What is still not built

- The keystore above.
- The assistant does not read the project's numbers: it answers about a step,
  not about his beam. A question that needs his values is answered from the
  guides' description of the step.
- The online answer is not cached: asking the same question twice is paid for
  twice.
