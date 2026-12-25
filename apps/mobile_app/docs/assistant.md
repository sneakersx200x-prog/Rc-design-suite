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

Where the assistant is reachable: the `؟` in the top bar of every sheet (the
chrome, not thirty screens), and Settings. `AssistantScreen(initialQuestion:)`
is how a field's own "what is this?" opens it on its answer.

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

## What is not built yet

- **The online assistant.** The design is settled - OpenAI-compatible base URL,
  model and key in Settings, empty by default; a cost notice and consent before
  the first question; a preview of exactly what would leave the phone; the
  offline assistant answering whenever the network is missing, mid-question
  included. It is not implemented, and the app makes no network call for it.
- **A keystore for the key.** `flutter_secure_storage` is the right home for it
  and it is a native plugin: it changes the Android build, and this branch was
  written where no Android build could be run. Until a build proves it, the key
  stays in the app's private folder rather than shipping a plugin that might
  break the APK for everyone.
