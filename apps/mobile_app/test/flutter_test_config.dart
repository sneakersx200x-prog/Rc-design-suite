// The one place every golden in this suite passes through, so one rule can be
// asked of all of them.
//
// The rule: a golden that is one colour is not a picture. An asset that never
// decoded, a screen that never painted, a plate that was still black when the
// frame was taken - each of those records a master that shows nothing, and the
// comparison then either passes (both blank) or fails with a pixel count that
// says nothing about why. The splash was recorded that way: black, with its
// type on it, because `precacheImage` was called before the first pump and
// threw, and the picture was never decoded.
//
// So the frame is measured before it is compared or written: the share of the
// picture that is its single most common colour, and the share that is neither
// that colour nor near it. A screen carries cards, rules, ink and a ground; a
// blank frame carries one colour and a few words.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/project_store.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  goldenFileComparator = BlankGuard(goldenFileComparator);
  // The second rule, and the one that decides whether a comparison means
  // anything: every test starts on a store nobody has written to before.
  //
  // The app keeps its projects on disk and opens on the last one it used. A
  // test that never points the app at its own store therefore opens whatever
  // the previous run left behind - so the same masters pass one run and fail
  // the next, and a failure count is a property of the machine's history
  // rather than of the code. The store below is a new temporary folder per
  // test, dropped afterwards: nothing a test writes survives it, and nothing a
  // run before it wrote can be read.
  setUp(_freshState);
  tearDown(_dropState);
  await testMain();
}

Directory? _stateRoot;

/// The project a test starts from: none. A test that needs one creates it, so
/// no test can be green because of what ran before it.
void _freshState() {
  final dir = Directory.systemTemp.createTempSync('astruct-test-state-');
  _stateRoot = dir;
  final state = AppState.instance;
  state.store.dispose();
  state.store = ProjectStore(root: dir, docsRoot: dir);
  state.project = null;
  FootingsProject.resetShared();
  PileCapProject.resetShared();
}

void _dropState() {
  // The folder's name is the only record of what this test wrote, so it is
  // read here even though the platform does the deleting.
  assert(_stateRoot == null || _stateRoot!.path.isNotEmpty);
  // The store is dropped, not the folder: a test may still hold a handle on it
  // through a screen it pumped, and deleting a folder out from under a live
  // write is a crash the suite does not need. The temporary folder is the
  // platform's to clean, and the next test never reads it.
  final state = AppState.instance;
  state.store.dispose();
  state.project = null;
  _stateRoot = null;
}

/// Wraps the runner's own comparator, so paths, `--update-goldens` and the
/// failure images all stay exactly as they were.
class BlankGuard extends GoldenFileComparator {
  BlankGuard(this._inner);

  final GoldenFileComparator _inner;

  /// The share of the frame that may be one colour and still be a picture.
  static const double _flatLimit = 0.90;

  /// And the share of the frame that must be something other than that colour
  /// and the colours near it. Text on a black field is under this.
  static const double _inkFloor = 0.08;

  /// The biggest frame a golden may be, in pixels.
  ///
  /// A frame is held as raw bytes while it is compared (4 bytes a pixel), and
  /// the runner decodes the master beside it. The tall pages in this suite were
  /// photographed in one frame - 1080 x 9600 is 10.4 million pixels, 41 MB
  /// before the encode - and on a 2 GB machine the run died part-way through
  /// with no exception and no stack: the remaining tests were reported "did not
  /// complete" and the suite exited 1. A test that does not run is not a red
  /// test, it is no coverage at all, so the size is refused where it can be
  /// named instead of killing the process where it cannot.
  static const int _maxPixels = 4000000;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    _refuseIfHuge(imageBytes, golden);
    await _refuseIfBlank(imageBytes, golden);
    return _inner.compare(imageBytes, golden);
  }

  /// The share of a picture that may change when a master is re-recorded.
  ///
  /// Re-recording is for a change you can name. A frame that differs from its
  /// master by more than a quarter is not a small redraw: it is a different
  /// screen, and writing it down turns the master from a test into a picture of
  /// whatever the code does today. The run says so instead, and names the
  /// figure, so the decision to overwrite it is made by someone who knows what
  /// changed.
  static const double _driftLimit = 0.25;

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {
    // Guarded on the way in as well as on the way through: a blank frame must
    // not become a master, which is how the black splash got recorded.
    _refuseIfHuge(imageBytes, golden);
    await _refuseIfDrifted(golden, imageBytes);
    await _refuseIfBlank(imageBytes, golden);
    return _inner.update(golden, imageBytes);
  }

  @override
  Uri getTestUri(Uri key, int? version) => _inner.getTestUri(key, version);

  void _refuseIfHuge(Uint8List bytes, Uri golden) {
    final size = pngSize(bytes);
    if (size == null) return;
    final pixels = size.$1 * size.$2;
    if (pixels <= _maxPixels) return;
    throw TestFailure(
      'Golden "$golden" is ${size.$1}x${size.$2} - ${(pixels / 1000000).toStringAsFixed(1)} '
      'million pixels. A frame this size is held as raw bytes to compare it and '
      'has killed the test process on this machine: the rest of the run was '
      'reported "did not complete" with no stack. Photograph a tall page in '
      'vertical slices of at most $_maxPixels pixels each, and compare them one '
      'by one.',
    );
  }

  Future<void> _refuseIfDrifted(Uri golden, Uint8List imageBytes) async {
    if (Platform.environment['GOLDEN_ALLOW_DRIFT'] == '1') return;
    final File file;
    try {
      // The runner resolves a golden against the test file's directory, and the
      // comparator it hands us knows that directory. A relative URI would be
      // read from the process's own directory, which is not where the master is.
      final inner = _inner;
      final resolved = inner is LocalFileComparator
          ? inner.basedir.resolveUri(golden)
          : getTestUri(golden, null);
      file = File.fromUri(resolved);
    } catch (_) {
      return; // A golden the runner addresses some other way: not ours to read.
    }
    if (!file.existsSync()) return;
    final share = await differingShare(await file.readAsBytes(), imageBytes);
    if (share == null || share <= _driftLimit) return;
    throw TestFailure(
      'Refusing to record "$golden": it differs from its master on '
      '${(share * 100).toStringAsFixed(1)}% of the picture, over the '
      '${(_driftLimit * 100).toStringAsFixed(0)}% a redraw is allowed to move. '
      'A frame this different is a different screen. Check what changed - a '
      'missing font, a screen that never painted, a number that moved - and if '
      'the change is the one you meant, record it deliberately with '
      'GOLDEN_ALLOW_DRIFT=1.',
    );
  }

  Future<void> _refuseIfBlank(Uint8List bytes, Uri golden) async {
    final picture = await measure(bytes);
    if (picture == null) return; // Could not be read here: not a verdict.
    if (picture.flatShare < _flatLimit || picture.inkShare >= _inkFloor) {
      return;
    }
    throw TestFailure(
      'Blank golden "$golden": ${(picture.flatShare * 100).toStringAsFixed(1)}% '
      'of the frame is one colour (${picture.dominant}) and only '
      '${(picture.inkShare * 100).toStringAsFixed(1)}% is anything else. '
      'A picture that is one colour is an asset that never decoded or a screen '
      'that never painted, not a master: check the images the screen draws '
      '(precache after the first pump, and the asset names it actually uses).',
    );
  }
}

/// The share of pixels that differ between two PNGs, measured on a small copy.
///
/// A drift check does not need the full picture: a quarter of a 4-megapixel
/// frame is a million pixels, and the same quarter at 270 wide is unmistakable.
/// Decoding both at that size keeps the check away from the memory that killed
/// the run in the first place.
Future<double?> differingShare(Uint8List a, Uint8List b) async {
  final left = await smallPixels(a);
  final right = await smallPixels(b);
  if (left == null || right == null) return null;
  if (left.width != right.width || left.height != right.height) return 1;
  final total = left.width * left.height;
  var differing = 0;
  for (var i = 0; i < left.bytes.length; i += 4) {
    final d = math.max(
      (left.bytes[i] - right.bytes[i]).abs(),
      math.max(
        (left.bytes[i + 1] - right.bytes[i + 1]).abs(),
        (left.bytes[i + 2] - right.bytes[i + 2]).abs(),
      ),
    );
    if (d > FrameInk.tolerance) differing++;
  }
  return differing / total;
}

class _Small {
  const _Small(this.width, this.height, this.bytes);
  final int width;
  final int height;
  final Uint8List bytes;
}

Future<_Small?> smallPixels(Uint8List bytes) async {
  ui.Codec? codec;
  ui.Image? image;
  try {
    codec = await ui
        .instantiateImageCodec(bytes, targetWidth: 270)
        .timeout(const Duration(seconds: 10));
    final frame = await codec.getNextFrame().timeout(
      const Duration(seconds: 10),
    );
    image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    return _Small(image.width, image.height, data.buffer.asUint8List());
  } catch (_) {
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}

/// A PNG's width and height, read from its header: no decode, no pixels.
///
/// The signature is 8 bytes, then the IHDR chunk's length and type, then the
/// width and height as big-endian 32-bit integers.
(int, int)? pngSize(Uint8List bytes) {
  const signature = <int>[137, 80, 78, 71, 13, 10, 26, 10];
  if (bytes.length < 24) return null;
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) return null;
  }
  int be(int at) =>
      bytes[at] << 24 |
      bytes[at + 1] << 16 |
      bytes[at + 2] << 8 |
      bytes[at + 3];
  final w = be(16);
  final h = be(20);
  if (w <= 0 || h <= 0) return null;
  return (w, h);
}

/// What a frame is made of, in two numbers.
class FrameInk {
  const FrameInk(this.flatShare, this.inkShare, this.dominant);

  /// The share of pixels that are the single most common colour.
  final double flatShare;

  /// The share that is further than [FrameInk.tolerance] from it, in any
  /// channel: the ink, the cards, the rules.
  final double inkShare;

  /// The most common colour, as `#rrggbb`.
  final String dominant;

  static const int tolerance = 24;
}

/// Measures a PNG. Returns null when the bytes cannot be decoded inside this
/// zone, so a guard that cannot see never fails a picture it did not measure.
Future<FrameInk?> measure(Uint8List bytes) async {
  ui.Codec? codec;
  ui.Image? image;
  try {
    codec = await ui
        .instantiateImageCodec(bytes)
        .timeout(const Duration(seconds: 5));
    final frame = await codec.getNextFrame().timeout(
      const Duration(seconds: 5),
    );
    image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final px = data.buffer.asUint8List();
    final counts = <int, int>{};
    final total = px.length ~/ 4;
    for (var i = 0; i + 3 < px.length; i += 4) {
      final key = px[i] << 16 | px[i + 1] << 8 | px[i + 2];
      counts[key] = (counts[key] ?? 0) + 1;
    }
    var best = 0;
    var bestKey = 0;
    counts.forEach((key, n) {
      if (n > best) {
        best = n;
        bestKey = key;
      }
    });
    final r = bestKey >> 16 & 0xff;
    final g = bestKey >> 8 & 0xff;
    final b = bestKey & 0xff;
    var ink = 0;
    for (var i = 0; i + 3 < px.length; i += 4) {
      final d = math.max(
        (px[i] - r).abs(),
        math.max((px[i + 1] - g).abs(), (px[i + 2] - b).abs()),
      );
      if (d > FrameInk.tolerance) ink++;
    }
    return FrameInk(
      best / total,
      ink / total,
      '#${r.toRadixString(16).padLeft(2, '0')}'
      '${g.toRadixString(16).padLeft(2, '0')}'
      '${b.toRadixString(16).padLeft(2, '0')}',
    );
  } catch (_) {
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}
