# UI decisions taken while the Arabic screens were worked

Each line is a call that was made without asking him at the time, or on his
word. A line here is a decision, not a plan: if one is reversed, the commit it
names says what to put back.

## Projects tab

- **One create button, under the list.** The tab had «مشروع جديد» above the
  section label and again below the cards. The top one is gone: the list grows
  past the fold and the thumb is at the bottom, so the button under the list is
  the one that stays reachable. His call, 26 Dec 2026 (commit `629bb8ec` and the
  one that follows it).
- **A failed read is its own state.** It used to appear under «الاسم ما اتغيّرش»
  as if a rename had gone wrong, carrying `FileSystemException` and its path in
  the middle of an Arabic sentence. It now reads «مقدرناش نقرا مجلد المشاريع.»
  with a «حاول تاني» button, and the exception goes to the log.

## Plan editor — to be removed before a user release

- **The yellow line under the sheet names what the build does not do yet**
  («NOT IN THIS BUILD: slabs · stairs · chained and angular dimensions ·
  properties · DXF and PDF out of this drawing»). It is useful while the screen
  is being tried and it must not ship: an app does not tell a buyer which parts
  of it are missing. Collapsed by default, Arabic, and it leaves the screen
  before the first release. Recorded as a launch item.
