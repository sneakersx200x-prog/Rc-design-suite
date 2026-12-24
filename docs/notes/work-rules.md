# Rules this repository learned the hard way

Short, and each one cost a build.

## An import comes from a file that works

Do not write an import from memory. Open a file in the same folder that
compiles, and copy its line. The package name is in `pubspec.yaml`
(`astruct`, not the folder name), and the alias matters only when the file
uses one.

The same goes for a widget: read the class's own constructor and pass the
arguments it declares. `GuideStepsScreen` takes `title`, `subtitle` and
`steps`; a call without them is a compile error, and guessing cost a patch.

## A tool that is not installed is not a tool that passed

If the environment has no `dart`, no `flutter` and no device, then `dart
format`, the analyzer and the tests have not run. Say "not installed" and
leave the step to whoever has it. Never write that a check passed because
the code looks right.

## One number, one source

Two places that compute the same number drift apart, and then two screens
disagree about the same building. `ProjectVerdict` is the only tally of a
project's elements; `SheetPalette` is the only colour definition. When a
second source appears, delete it or point it at the first.

## A value with no source is not printed

A clause number, a count or a verdict that nothing verified is printed as a
dash and named as not computed, never as a plausible number.
