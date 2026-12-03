// Hand-made letters, sign words and boards for the M5 widgets' tests and renders, so they need no packed letter
// sets. The helper lines are what tools/kiyo_tools/letters.py makes of each.
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/exercises.dart';

/// The sample set the words and letters belong to.
const sampleSet = 'letters-1';

/// Sign words, each voiced by the narrator (f2).
abstract final class Words {
  /// Colombo.
  static const colombo = Phrase(
    id: '$sampleSet.kolamba',
    si: '\u0d9a\u0ddc\u0dc5\u0db9',
    meaning: LocalText(ta: '\u0b95\u0bca\u0bb4\u0bc1\u0bae\u0bcd\u0baa\u0bc1', en: 'Colombo'),
    lettersTa: '\u0b95\u0bca\u0bb3\u0bae\u0bcd\u0baa\u00b3',
    lettersEn: 'kolamba',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.kolamba.ogg', ms: 900, mouth: '001233210')},
  );

  /// Kandy.
  static const kandy = Phrase(
    id: '$sampleSet.mahanuwara',
    si: '\u0db8\u0dc4\u0db1\u0dd4\u0dc0\u0dbb',
    meaning: LocalText(ta: '\u0b95\u0ba3\u0bcd\u0b9f\u0bbf', en: 'Kandy'),
    lettersTa: '\u0bae\u0bb9\u0ba9\u0bc1\u0bb5\u0bb0',
    lettersEn: 'mahanuwara',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.mahanuwara.ogg', ms: 900, mouth: '001233210')},
  );

  /// Galle.
  static const galle = Phrase(
    id: '$sampleSet.galla',
    si: '\u0d9c\u0dcf\u0dbd\u0dca\u0dbd',
    meaning: LocalText(ta: '\u0b95\u0bbe\u0bb2\u0bbf', en: 'Galle'),
    lettersTa: '\u0b95\u0bbe\u00b3\u0bb2\u0bcd\u0bb2',
    lettersEn: 'g\u0101lla',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.galla.ogg', ms: 900, mouth: '001233210')},
  );

  /// Jaffna.
  static const jaffna = Phrase(
    id: '$sampleSet.yapanaya',
    si: '\u0dba\u0dcf\u0db4\u0db1\u0dba',
    meaning: LocalText(ta: '\u0baf\u0bbe\u0bb4\u0bcd\u0baa\u0bcd\u0baa\u0bbe\u0ba3\u0bae\u0bcd', en: 'Jaffna'),
    lettersTa: '\u0baf\u0bbe\u0baa\u0ba9\u0baf',
    lettersEn: 'y\u0101panaya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.yapanaya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Matara.
  static const matara = Phrase(
    id: '$sampleSet.mathara',
    si: '\u0db8\u0dcf\u0dad\u0dbb',
    meaning: LocalText(ta: '\u0bae\u0bbe\u0ba4\u0bcd\u0ba4\u0bb1\u0bc8', en: 'Matara'),
    lettersTa: '\u0bae\u0bbe\u0ba4\u0bb0',
    lettersEn: 'm\u0101thara',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.mathara.ogg', ms: 900, mouth: '001233210')},
  );

  /// Tissamaharama.
  static const tissamaharama = Phrase(
    id: '$sampleSet.thissamaharamaya',
    si: '\u0dad\u0dd2\u0dc3\u0dca\u0dc3\u0db8\u0dc4\u0dcf\u0dbb\u0dcf\u0db8\u0dba',
    meaning: LocalText(
      ta: '\u0ba4\u0bbf\u0bb8\u0bcd\u0bb8\u0bae\u0bb9\u0bbe\u0bb0\u0bbe\u0bae\u0bc8',
      en: 'Tissamaharama',
    ),
    lettersTa: '\u0ba4\u0bbf\u0bb8\u0bcd\u0bb8\u0bae\u0bb9\u0bbe\u0bb0\u0bbe\u0bae\u0baf',
    lettersEn: 'thissamah\u0101r\u0101maya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.thissamaharamaya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Sri Jayawardenepura Kotte.
  static const kotte = Phrase(
    id: '$sampleSet.kotte',
    si:
        '\u0dc1\u0dca\u200d\u0dbb\u0dd3 \u0da2\u0dba\u0dc0\u0dbb\u0dca\u200d'
        '\u0db0\u0db1\u0db4\u0dd4\u0dbb \u0d9a\u0ddd\u0da7\u0dca\u0da7\u0dda',
    meaning: LocalText(
      ta:
          '\u0bb8\u0bcd\u0bb0\u0bc0 \u0b9c\u0baf\u0bb5\u0bb0\u0bcd\u0ba4\u0bcd\u0ba4'
          '\u0ba9\u0baa\u0bc1\u0bb0\u0b95\u0bcd \u0b95\u0bcb\u0b9f\u0bcd\u0b9f\u0bc8',
      en: 'Sri Jayawardenepura Kotte',
    ),
    lettersTa:
        '\u0bb7\u0bcd\u0bb0\u0bc0 \u0b9c\u0baf\u0bb5\u0bb0\u0bcd\u0ba4'
        '\u00b3\u0ba9\u0baa\u0bc1\u0bb0 \u0b95\u0bcb\u0b9f\u0bcd\u0b9f\u0bc7',
    lettersEn: 'shr\u012b jayawardhanapura k\u014dtt\u0113',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.kotte.ogg', ms: 900, mouth: '001233210')},
  );

  /// Bus stop.
  static const busStop = Phrase(
    id: '$sampleSet.bas-nawathuma',
    si: '\u0db6\u0dc3\u0dca \u0db1\u0dd0\u0dc0\u0dad\u0dd4\u0db8',
    meaning: LocalText(
      ta: '\u0baa\u0bb8\u0bcd \u0ba4\u0bb0\u0bbf\u0baa\u0bcd\u0baa\u0bbf\u0b9f\u0bae\u0bcd',
      en: 'Bus stop',
    ),
    lettersTa: '\u0baa\u00b3\u0bb8\u0bcd \u0ba8\u0bc6\u1d43\u0bb5\u0ba4\u0bc1\u0bae',
    lettersEn: 'bas n\u00e6wathuma',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.bas-nawathuma.ogg', ms: 900, mouth: '001233210')},
  );

  /// Entrance.
  static const entrance = Phrase(
    id: '$sampleSet.athulweema',
    si: '\u0d87\u0dad\u0dd4\u0dbd\u0dca\u0dc0\u0dd3\u0db8',
    meaning: LocalText(ta: '\u0ba8\u0bc1\u0bb4\u0bc8\u0bb5\u0bbe\u0baf\u0bbf\u0bb2\u0bcd', en: 'Entrance'),
    lettersTa: '\u0b8e\u1d43\u0ba4\u0bc1\u0bb2\u0bcd\u0bb5\u0bc0\u0bae',
    lettersEn: '\u00e6thulw\u012bma',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.athulweema.ogg', ms: 900, mouth: '001233210')},
  );

  /// Exit.
  static const exit = Phrase(
    id: '$sampleSet.pitaweema',
    si: '\u0db4\u0dd2\u0da7\u0dc0\u0dd3\u0db8',
    meaning: LocalText(
      ta: '\u0bb5\u0bc6\u0bb3\u0bbf\u0baf\u0bc7\u0bb1\u0bc1\u0bae\u0bcd \u0bb5\u0bb4\u0bbf',
      en: 'Exit',
    ),
    lettersTa: '\u0baa\u0bbf\u0b9f\u0bb5\u0bc0\u0bae',
    lettersEn: 'pitaw\u012bma',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.pitaweema.ogg', ms: 900, mouth: '001233210')},
  );

  /// Hospital.
  static const hospital = Phrase(
    id: '$sampleSet.rohala',
    si: '\u0dbb\u0ddd\u0dc4\u0dbd',
    meaning: LocalText(ta: '\u0bb5\u0bc8\u0ba4\u0bcd\u0ba4\u0bbf\u0baf\u0b9a\u0bbe\u0bb2\u0bc8', en: 'Hospital'),
    lettersTa: '\u0bb0\u0bcb\u0bb9\u0bb2',
    lettersEn: 'r\u014dhala',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.rohala.ogg', ms: 900, mouth: '001233210')},
  );

  /// Pharmacy.
  static const pharmacy = Phrase(
    id: '$sampleSet.famasiya',
    si: '\u0dc6\u0dcf\u0db8\u0dc3\u0dd2\u0dba',
    meaning: LocalText(ta: '\u0bae\u0bb0\u0bc1\u0ba8\u0bcd\u0ba4\u0b95\u0bae\u0bcd', en: 'Pharmacy'),
    lettersTa: '\u0b83\u0baa\u0bbe\u0bae\u0bb8\u0bbf\u0baf',
    lettersEn: 'f\u0101masiya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.famasiya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Police.
  static const police = Phrase(
    id: '$sampleSet.polisiya',
    si: '\u0db4\u0ddc\u0dbd\u0dd2\u0dc3\u0dd2\u0dba',
    meaning: LocalText(ta: '\u0baa\u0bca\u0bb2\u0bbf\u0bb8\u0bcd', en: 'Police'),
    lettersTa: '\u0baa\u0bca\u0bb2\u0bbf\u0bb8\u0bbf\u0baf',
    lettersEn: 'polisiya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.polisiya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Post office.
  static const postOffice = Phrase(
    id: '$sampleSet.thapal-karyalaya',
    si: '\u0dad\u0dd0\u0db4\u0dd0\u0dbd\u0dca \u0d9a\u0dcf\u0dbb\u0dca\u200d\u0dba\u0dcf\u0dbd\u0dba',
    meaning: LocalText(
      ta: '\u0ba4\u0baa\u0bbe\u0bb2\u0bcd \u0ba8\u0bbf\u0bb2\u0bc8\u0baf\u0bae\u0bcd',
      en: 'Post office',
    ),
    lettersTa: '\u0ba4\u0bc6\u1d43\u0baa\u0bc6\u1d43\u0bb2\u0bcd \u0b95\u0bbe\u0bb0\u0bcd\u0baf\u0bbe\u0bb2\u0baf',
    lettersEn: 'th\u00e6p\u00e6l k\u0101ry\u0101laya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.thapal-karyalaya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Bank.
  static const bank = Phrase(
    id: '$sampleSet.bankuwa',
    si: '\u0db6\u0dd0\u0d82\u0d9a\u0dd4\u0dc0',
    meaning: LocalText(ta: '\u0bb5\u0b99\u0bcd\u0b95\u0bbf', en: 'Bank'),
    lettersTa: '\u0baa\u0bc6\u00b3\u1d43\u0b99\u0bcd\u0b95\u0bc1\u0bb5',
    lettersEn: 'b\u00e6nkuwa',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.bankuwa.ogg', ms: 900, mouth: '001233210')},
  );

  /// Toilet.
  static const toilet = Phrase(
    id: '$sampleSet.wasikiliya',
    si: '\u0dc0\u0dd0\u0dc3\u0dd2\u0d9a\u0dd2\u0dc5\u0dd2\u0dba',
    meaning: LocalText(ta: '\u0bae\u0bb2\u0b9a\u0bb2\u0b95\u0bc2\u0b9f\u0bae\u0bcd', en: 'Toilet'),
    lettersTa: '\u0bb5\u0bc6\u1d43\u0bb8\u0bbf\u0b95\u0bbf\u0bb3\u0bbf\u0baf',
    lettersEn: 'w\u00e6sikiliya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.wasikiliya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Bakery.
  static const bakery = Phrase(
    id: '$sampleSet.bekariya',
    si: '\u0db6\u0dda\u0d9a\u0dbb\u0dd2\u0dba',
    meaning: LocalText(ta: '\u0baa\u0bc7\u0b95\u0bcd\u0b95\u0bb0\u0bbf', en: 'Bakery'),
    lettersTa: '\u0baa\u0bc7\u00b3\u0b95\u0bb0\u0bbf\u0baf',
    lettersEn: 'b\u0113kariya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.bekariya.ogg', ms: 900, mouth: '001233210')},
  );

  /// Divisional Secretariat.
  static const secretariat = Phrase(
    id: '$sampleSet.pradeshiya-lekam',
    si:
        '\u0db4\u0dca\u200d\u0dbb\u0dcf\u0daf\u0dda\u0dc1\u0dd3\u0dba \u0dbd\u0dda'
        '\u0d9a\u0db8\u0dca \u0d9a\u0dcf\u0dbb\u0dca\u200d\u0dba\u0dcf\u0dbd\u0dba',
    meaning: LocalText(
      ta: '\u0baa\u0bbf\u0bb0\u0ba4\u0bc7\u0b9a \u0b9a\u0bc6\u0baf\u0bb2\u0b95\u0bae\u0bcd',
      en: 'Divisional Secretariat',
    ),
    lettersTa:
        '\u0baa\u0bcd\u0bb0\u0bbe\u0ba4\u0bc7\u00b3\u0bb7\u0bc0\u0baf \u0bb2'
        '\u0bc7\u0b95\u0bae\u0bcd \u0b95\u0bbe\u0bb0\u0bcd\u0baf\u0bbe\u0bb2\u0baf',
    lettersEn: 'pr\u0101d\u0113sh\u012bya l\u0113kam k\u0101ry\u0101laya',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.pradeshiya-lekam.ogg', ms: 900, mouth: '001233210')},
  );

  /// Galle Road.
  static const galleRoad = Phrase(
    id: '$sampleSet.galu-para',
    si: '\u0d9c\u0dcf\u0dbd\u0dd4 \u0db4\u0dcf\u0dbb',
    meaning: LocalText(ta: '\u0b95\u0bbe\u0bb2\u0bbf \u0bb5\u0bc0\u0ba4\u0bbf', en: 'Galle Road'),
    lettersTa: '\u0b95\u0bbe\u00b3\u0bb2\u0bc1 \u0baa\u0bbe\u0bb0',
    lettersEn: 'g\u0101lu p\u0101ra',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.galu-para.ogg', ms: 900, mouth: '001233210')},
  );

  /// Mother.
  static const mother = Phrase(
    id: '$sampleSet.amma',
    si: '\u0d85\u0db8\u0dca\u0db8\u0dcf',
    meaning: LocalText(ta: '\u0b85\u0bae\u0bcd\u0bae\u0bbe', en: 'Mother'),
    lettersTa: '\u0b85\u0bae\u0bcd\u0bae\u0bbe',
    lettersEn: 'amm\u0101',
    clips: {'f2': Clip(file: 'audio/f2/$sampleSet.amma.ogg', ms: 900, mouth: '001233210')},
  );
}

/// Letters as letter sets teach them: a vowel, a consonant, or a sign written on ka.
abstract final class Letters {
  static const a = LetterItem(si: '\u0d85', ta: '\u0b85', en: 'a');
  static const aa = LetterItem(si: '\u0d86', ta: '\u0b86', en: '\u0101');
  static const ae = LetterItem(si: '\u0d87', ta: '\u0b8e\u1d43', en: '\u00e6');
  static const ka = LetterItem(si: '\u0d9a', ta: '\u0b95', en: 'ka');
  static const ma = LetterItem(si: '\u0db8', ta: '\u0bae', en: 'ma');
  static const ga = LetterItem(si: '\u0d9c', ta: '\u0b95\u00b3', en: 'ga');
  static const tha = LetterItem(si: '\u0dad', ta: '\u0ba4', en: 'tha');
  static const ra = LetterItem(si: '\u0dbb', ta: '\u0bb0', en: 'ra');
  static const kaa = LetterItem(si: '\u0d9a\u0dcf', ta: '\u0b95\u0bbe', en: 'k\u0101');
  static const kae = LetterItem(si: '\u0d9a\u0dd0', ta: '\u0b95\u0bc6\u1d43', en: 'k\u00e6');
  static const k = LetterItem(si: '\u0d9a\u0dca', ta: '\u0b95\u0bcd', en: 'k');
  static const gaee = LetterItem(si: '\u0d9c\u0dd1', ta: '\u0b95\u0bc7\u00b3\u1d43', en: 'g\u01e3');
  static const kau = LetterItem(si: '\u0d9a\u0dde', ta: '\u0b95\u0bcc', en: 'kau');
}

/// Boards for the sample words: every kind, a route number, a second line, and long names.
abstract final class Boards {
  static const colomboBus = Sign(id: 'bus-colombo', kind: SignKind.bus, word: '$sampleSet.kolamba', extra: '138');
  static const kandyBus = Sign(id: 'bus-kandy', kind: SignKind.bus, word: '$sampleSet.mahanuwara', extra: '1');
  static const tissaBus = Sign(id: 'bus-tissa', kind: SignKind.bus, word: '$sampleSet.thissamaharamaya', extra: '32');
  static const kotteBus = Sign(id: 'bus-kotte', kind: SignKind.bus, word: '$sampleSet.kotte', extra: '174');
  static const jaffnaBus = Sign(id: 'bus-jaffna', kind: SignKind.bus, word: '$sampleSet.yapanaya');
  static const galleRoad = Sign(
    id: 'street-galle-road',
    kind: SignKind.street,
    word: '$sampleSet.galu-para',
    extra: '\u0d9a\u0ddc\u0dc5\u0db9 03',
  );
  static const tissaStreet = Sign(id: 'street-tissa', kind: SignKind.street, word: '$sampleSet.thissamaharamaya');
  static const bakery = Sign(id: 'shop-bakery', kind: SignKind.shop, word: '$sampleSet.bekariya');
  static const pharmacy = Sign(id: 'shop-pharmacy', kind: SignKind.shop, word: '$sampleSet.famasiya');
  static const postOffice = Sign(id: 'office-post', kind: SignKind.office, word: '$sampleSet.thapal-karyalaya');
  static const secretariat = Sign(id: 'office-secretariat', kind: SignKind.office, word: '$sampleSet.pradeshiya-lekam');
  static const exit = Sign(id: 'notice-exit', kind: SignKind.notice, word: '$sampleSet.pitaweema');
}

/// [letter] as PickLetter asks it, as a letter set's practice makes it: the letter as the Sinhala, its Tamil and
/// English letters as both the meaning and the helper lines, and no clip.
Phrase letterPhrase(LetterItem letter, {int number = 1}) => Phrase(
  id: '$sampleSet.letter-$number',
  si: letter.si,
  meaning: LocalText(ta: letter.ta, en: letter.en),
  lettersTa: letter.ta,
  lettersEn: letter.en,
  clips: const {},
);

/// A PickLetter on [letter] with [others] as the wrong options, the right one at [answer].
PickLetter pickLetter(LetterItem letter, {required List<LetterItem> others, int answer = 0}) => PickLetter(
  phrase: letterPhrase(letter),
  speaker: 'kavya',
  options: [for (final other in others) LocalText(ta: other.ta, en: other.en)]
    ..insert(answer, LocalText(ta: letter.ta, en: letter.en)),
  answer: answer,
);

/// A ReadSign on [word] drawn on [sign] (a plain notice when null) with [others]' meanings as the wrong options, the
/// right one at [answer].
ReadSign readSign(Phrase word, {Sign? sign, required List<Phrase> others, int answer = 0}) => ReadSign(
  phrase: word,
  speaker: 'kavya',
  clip: word.clips['f2'],
  sign: sign,
  options: [for (final other in others) other.meaning]..insert(answer, word.meaning),
  answer: answer,
);

/// A set of six letters (the voiced and "ae" marks among them) and five words, two of them on boards.
const sampleLetterSet = LetterSet(
  id: sampleSet,
  title: LocalText(
    ta: '\u0bae\u0bc1\u0ba4\u0bb2\u0bcd \u0b8e\u0bb4\u0bc1\u0ba4\u0bcd\u0ba4\u0bc1\u0b95\u0bb3\u0bcd',
    en: 'First letters',
  ),
  letters: [Letters.a, Letters.ae, Letters.ka, Letters.ga, Letters.kaa, Letters.gaee],
  words: [Words.colombo, Words.galle, Words.matara, Words.kandy, Words.exit],
);

/// The sample set's boards: Colombo on a bus, Matara on a street plate; its other words go on plain notices.
const sampleBoards = [Boards.colomboBus, Sign(id: 'street-matara', kind: SignKind.street, word: '$sampleSet.mathara')];
