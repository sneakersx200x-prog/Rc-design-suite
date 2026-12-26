# Arabic text drawn twice, a sub-pixel apart

**Symptom.** A paragraph of Arabic renders as two paragraphs on top of each
other: every glyph is painted twice with an offset smaller than one logical
pixel. Latin text in the same row is clean. At a glance it reads as "lines
overlapping", which is what it was first reported as, and it is not a line
height.

**What it is not.**

| Ruled out | How |
| --- | --- |
| Two widgets drawing the same string | `find.textContaining` on the tab: one widget per phrase; 312 `Text` widgets walked, every `.data` non-null, every phrase present exactly once |
| The string carrying itself twice | read `.data` whole; no repeat, no `Text.rich` with two children |
| `shadows` or `foreground` | no `shadows` anywhere in `lib/design/` |
| Line height | reproduced with `height` absent, 1.2 and 1.6 |
| Device pixel ratio | reproduced at 1.0, 2.0 and 3.0 |
| Size and weight | reproduced at 10.5, 14 and 16; at `w400` and `w500` |
| The Arabic fallback itself | with the fallback removed the text is tofu, so it is needed; the defect is how the style is built, not that a fallback exists |

**What it is.** A `TextStyle` constructed from scratch -

```dart
TextStyle(fontFamily: 'Manrope', fontFamilyFallback: const ['NotoSansArabic'], ...)
```

- paints each Arabic glyph twice. The same family list carried by the theme's
own body style draws it once:

```dart
Theme.of(context).textTheme.bodyMedium!.copyWith(fontSize: 10.5, height: 1.6)
```

Both were rendered side by side in one frame, same string, same size: the
hand-built style doubled, the `copyWith` style clean.

**Why it matters beyond one tab.** It is not a property of any one screen. A
count of `lib/` on 26 Dec: **96 files** set `fontFamilyFallback`, and **92 of
them build a `TextStyle` from scratch** - **632 sites**. Every one of those
sites draws its Arabic twice. The verification tab was where it was noticed,
not where it lives.

**What to do in new code.** Never build a `TextStyle` with `fontFamily` and a
fallback list. Take the theme's style and `copyWith` the parts that differ:

```dart
final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
return base.copyWith(fontSize: size, height: height, color: colour);
```

**The guard.** `test/ui_text_style_from_scratch_test.dart` fails when a file
gains a from-scratch site, and also fails when the baseline is behind the code.
The baseline is `tool/textstyle-from-scratch-baseline.txt`, one line per file
with its count, so a line number can move without turning the test red. It only
ever gets smaller; distributing the existing 632 sites to the files that own
them is a separate piece of work.
