/// Every wait in this app has a deadline, and every deadline is here.
///
/// A read with no deadline is a spinner with no end. The projects list turned
/// for ever when the store stopped answering, and the export buttons would
/// have done the same on a file system that stopped: nothing on the screen
/// said so, and the reader had no way to tell a slow disk from a broken app.
///
/// Two numbers, one for each kind of wait, so a reader who learns what twenty
/// seconds feels like on the projects list has learnt it for every store read.
/// A screen that waits on something new takes its deadline from here rather
/// than writing a number of its own.
library;

/// How long a store read is allowed to take. Twenty seconds is longer than any
/// read on this phone and shorter than a person's patience.
const Duration kStoreTimeout = Duration(seconds: 20);

/// How long a file write is allowed to take before the screen stops waiting.
/// Thirty seconds is longer than the biggest sheet in this app takes to write.
const Duration exportTimeout = Duration(seconds: 30);
