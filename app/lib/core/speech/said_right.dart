import 'dart:math';

/// How far a guess may be from the phrase, in edits per folded code point of the phrase.
const sayTolerance = 0.35;

/// Speak and check's lenient matching: whether one of the recognizer's [guesses] says [phrase]. Both are folded
/// (see [foldSpeech]); a guess is right when it is at most [sayTolerance] of the folded phrase's length away in
/// edits, one edit always allowed.
bool saidRight(String phrase, List<String> guesses) {
  final want = foldSpeech(phrase);
  if (want.isEmpty) return false;
  final allowed = max(1, (want.length * sayTolerance).floor());
  return guesses.any((guess) => _distance(want, foldSpeech(guess)) <= allowed);
}

// The Sinhala block, and the code points the folding treats specially.
const _first = 0x0d80;
const _last = 0x0dff;
const _e = 0x0dd9;
const _o = 0x0ddc;
const _au = 0x0dde;
const _aaSign = 0x0dcf;
const _auSecond = 0x0ddf;

/// Marks a code point the folding leaves out.
const _drop = -1;

/// What each folded code point becomes; the rest stay as they are.
const _fold = {
  // The vowel killer and the long a sign: a learner's vowel length is not what the check is about.
  0x0dca: _drop,
  0x0dcf: _drop,
  // Long vowel signs as their short ones: ae, i, u, e, o, the vocalic r and l.
  0x0dd1: 0x0dd0,
  0x0dd3: 0x0dd2,
  0x0dd6: 0x0dd4,
  0x0dda: 0x0dd9,
  0x0ddd: 0x0ddc,
  0x0df2: 0x0dd8,
  0x0df3: 0x0ddf,
  // Long independent vowels as short ones: aa, aae, ii, uu, rii, lii, ee, oo.
  0x0d86: 0x0d85,
  0x0d88: 0x0d87,
  0x0d8a: 0x0d89,
  0x0d8c: 0x0d8b,
  0x0d8e: 0x0d8d,
  0x0d90: 0x0d8f,
  0x0d92: 0x0d91,
  0x0d95: 0x0d94,
  // Aspirated consonants as plain ones, as spoken Sinhala says them: kh gh ch jh tth ddh th dh ph bh.
  0x0d9b: 0x0d9a,
  0x0d9d: 0x0d9c,
  0x0da1: 0x0da0,
  0x0da3: 0x0da2,
  0x0da8: 0x0da7,
  0x0daa: 0x0da9,
  0x0dae: 0x0dad,
  0x0db0: 0x0daf,
  0x0db5: 0x0db4,
  0x0db7: 0x0db6,
  // Letters said alike: the retroflex n and l, and the three sibilants.
  0x0dab: 0x0db1,
  0x0dc5: 0x0dbd,
  0x0dc1: 0x0dc3,
  0x0dc2: 0x0dc3,
  // Half-nasals as their plain consonants, since spelling may write the nasal apart: ng-g, n-dd, n-d, m-b.
  0x0d9f: 0x0d9c,
  0x0dac: 0x0da9,
  0x0db3: 0x0daf,
  0x0db9: 0x0db6,
};

/// [text] as the sounds a learner controls, as Sinhala code points: everything outside the Sinhala block dropped
/// (spaces, punctuation, digits, joiners, other scripts), two-part vowel signs typed as parts joined, and the
/// letters in [_fold] folded.
List<int> foldSpeech(String text) {
  final out = <int>[];
  for (final c in text.runes) {
    if (c < _first || c > _last) continue;
    // The e sign followed by a second part is one two-part sign: o, or au.
    if (out.isNotEmpty && out.last == _e && (c == _aaSign || c == _auSecond)) {
      out.last = c == _aaSign ? _o : _au;
      continue;
    }
    final folded = _fold[c] ?? c;
    if (folded != _drop) out.add(folded);
  }
  return out;
}

/// The edits (insert, delete, replace) that turn [a] into [b].
int _distance(List<int> a, List<int> b) {
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final replace = row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      next[j] = min(replace, min(row[j], next[j - 1]) + 1);
    }
    row = next;
  }
  return row[b.length];
}
