// SHA-256, in the app.
//
// The build refuses a lockfile it did not resolve, so a hash cannot come from a
// package that is not already a dependency. This is the algorithm from FIPS
// 180-4, written here, and it is tested against the published vectors rather
// than trusted.
//
// It streams: the download hands it each chunk as it arrives, so a 25 MB file is
// never held in memory twice.

/// A running SHA-256.
class Sha256 {
  static const int _mask = 0xffffffff;

  static const List<int> _roundConstants = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, //
    0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
    0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
    0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
    0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  final List<int> _state = <int>[
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  ];
  final List<int> _block = List<int>.filled(64, 0);
  final List<int> _schedule = List<int>.filled(64, 0);
  int _filled = 0;
  int _total = 0;

  /// Feeds the next bytes in. Any chunk size.
  void add(List<int> data) {
    var i = 0;
    if (_filled > 0) {
      while (i < data.length && _filled < 64) {
        _block[_filled++] = data[i++] & 0xff;
      }
      if (_filled == 64) {
        _compress();
        _filled = 0;
      }
    }
    while (data.length - i >= 64) {
      for (var j = 0; j < 64; j++) {
        _block[j] = data[i + j] & 0xff;
      }
      _compress();
      i += 64;
    }
    while (i < data.length) {
      _block[_filled++] = data[i++] & 0xff;
    }
    _total += data.length;
  }

  /// Finishes and returns the digest in lower-case hex. The instance is spent.
  String close() {
    final bitLength = _total * 8;
    _block[_filled++] = 0x80;
    if (_filled > 56) {
      while (_filled < 64) {
        _block[_filled++] = 0;
      }
      _compress();
      _filled = 0;
    }
    while (_filled < 56) {
      _block[_filled++] = 0;
    }
    for (var i = 7; i >= 0; i--) {
      _block[_filled++] = (bitLength >> (i * 8)) & 0xff;
    }
    _compress();
    final out = StringBuffer();
    for (final word in _state) {
      out.write(word.toRadixString(16).padLeft(8, '0'));
    }
    return out.toString();
  }

  /// The whole thing at once, for short inputs and tests.
  static String of(List<int> bytes) => (Sha256()..add(bytes)).close();

  void _compress() {
    for (var i = 0; i < 16; i++) {
      _schedule[i] =
          (_block[i * 4] << 24) |
          (_block[i * 4 + 1] << 16) |
          (_block[i * 4 + 2] << 8) |
          _block[i * 4 + 3];
    }
    for (var i = 16; i < 64; i++) {
      final a = _schedule[i - 15];
      final b = _schedule[i - 2];
      final s0 = _rotr(a, 7) ^ _rotr(a, 18) ^ (a >> 3);
      final s1 = _rotr(b, 17) ^ _rotr(b, 19) ^ (b >> 10);
      _schedule[i] = (_schedule[i - 16] + s0 + _schedule[i - 7] + s1) & _mask;
    }
    var a = _state[0];
    var b = _state[1];
    var c = _state[2];
    var d = _state[3];
    var e = _state[4];
    var f = _state[5];
    var g = _state[6];
    var h = _state[7];
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final choose = (e & f) ^ ((~e & _mask) & g);
      final t1 = (h + s1 + choose + _roundConstants[i] + _schedule[i]) & _mask;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final majority = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + majority) & _mask;
      h = g;
      g = f;
      f = e;
      e = (d + t1) & _mask;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _mask;
    }
    _state[0] = (_state[0] + a) & _mask;
    _state[1] = (_state[1] + b) & _mask;
    _state[2] = (_state[2] + c) & _mask;
    _state[3] = (_state[3] + d) & _mask;
    _state[4] = (_state[4] + e) & _mask;
    _state[5] = (_state[5] + f) & _mask;
    _state[6] = (_state[6] + g) & _mask;
    _state[7] = (_state[7] + h) & _mask;
  }

  static int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;
}
