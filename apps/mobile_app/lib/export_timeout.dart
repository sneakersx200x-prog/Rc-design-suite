/// How long a file write is allowed to take before the screen stops waiting.
///
/// The export buttons draw a spinner while a report or a drawing is written.
/// Without a deadline that spinner is the whole answer if the file system
/// stops: no error, no sentence, no way back. Thirty seconds is longer than
/// the biggest sheet in this app takes to write and shorter than a person
/// waits before deciding the app is broken.
///
/// One number, one place: the report button, the DXF button and the design
/// report on the building screen all wait the same length, so a reader who
/// learns what thirty seconds feels like on one button has learnt it for all.
const Duration exportTimeout = Duration(seconds: 30);
