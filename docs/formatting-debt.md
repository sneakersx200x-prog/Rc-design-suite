# Formatting debt

`dart format` has never been run over this repository as a whole. Measured on
`505a4a6` with the package resolved (`flutter pub get` first, which is what CI
does before it formats), the app package wants **98 files** rewritten:

```
cd apps/mobile_app
flutter pub get
dart format --output=none --set-exit-if-changed lib test tool   # exits 1
```

Measured in a tree that has not resolved its packages the same command names a
different set, because the formatter then reads no project settings. The number
above is the one that counts.

That is not a defect in any of those files. It is the state a package reaches
when the formatter is only ever asked about what a change touches, and it is
deliberate: the CI gate ("Format, changed files only" in
`.github/workflows/apk2.yml`) scopes itself to the Dart files in the push, for
the reason its own comment gives. A whole-repository reformat rewrites every
file at once, buries a real change in whitespace, and makes every diff
unreviewable.

So the debt stays where it is, and these rules hold:

- **Do not** reformat the repository to clear it. It is its own change, on its
  own day, with nothing else in the commit, and it should be the only thing in
  that commit.
- **Do not** widen the gate to the whole package: it would fail immediately on
  the 98 files above and block every push behind a reformat nobody asked for.
- **Do** keep new and edited files formatted, which is what the gate already
  enforces. That is how the number stops growing.
- **Do** re-measure and update the number here whenever the debt is touched, so
  it stays a measurement and not a memory.
