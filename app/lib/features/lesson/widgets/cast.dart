import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/rig.dart';
import 'package:kiyo/art/scene.dart';

/// Each character's art, loaded once and shared, as the scenes' are.
abstract final class CastArt {
  static final _loads = <String, Future<CharacterArt?>>{};
  static final _ready = <String, CharacterArt>{};

  /// The character [id] once loaded, otherwise null.
  static CharacterArt? ready(String id) => _ready[id];

  /// Loads the character [id] once; null for an id without a rig.
  static Future<CharacterArt?> load(String id) {
    final ready = _ready[id];
    if (ready != null || !castRigs.containsKey(id)) return SynchronousFuture(ready);
    return _loads[id] ??= CharacterArt.load(id).then((art) => _ready[id] = art);
  }
}

/// What is being said and how far its clip has played, for the speaker's mouth.
class Speech {
  Speech({required this.speaker, required this.take, required String mouth, required this.position})
    : track = MouthTrack.fromDigits(mouth);

  final String speaker;
  final int take;
  final MouthTrack track;
  final PositionReader position;
}

/// The session's current [Speech], for any figure below it: `CastFigure(speech: SessionSpeech.of(context))`.
class SessionSpeech extends InheritedWidget {
  const SessionSpeech({super.key, required this.speech, required super.child});

  final Speech? speech;

  static Speech? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SessionSpeech>()?.speech;

  @override
  bool updateShouldNotify(SessionSpeech oldWidget) =>
      oldWidget.speech?.take != speech?.take || oldWidget.speech?.speaker != speech?.speaker;
}

/// Shows [child] once the [scene] and the [cast] it draws are loaded, so no figure pops in late.
class ArtGate extends StatefulWidget {
  const ArtGate({super.key, required this.scene, required this.cast, required this.child});

  final String? scene;
  final Set<String> cast;
  final Widget child;

  @override
  State<ArtGate> createState() => _ArtGateState();
}

class _ArtGateState extends State<ArtGate> {
  bool _ready = false;

  bool get _loaded {
    final scene = widget.scene;
    final sceneReady = scene == null || !sceneLayers.containsKey(scene) || SceneArt.ready(scene) != null;
    return sceneReady && widget.cast.every((id) => !castRigs.containsKey(id) || CastArt.ready(id) != null);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ArtGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scene != oldWidget.scene || !setEquals(widget.cast, oldWidget.cast)) _load();
  }

  void _load() {
    _ready = _loaded;
    if (_ready) return;
    final scene = widget.scene;
    final loads = <Future<Object?>>[
      if (scene != null) SceneArt.load(scene),
      for (final id in widget.cast) CastArt.load(id),
    ];
    // Art that fails to load is left out rather than holding the lesson up.
    unawaited(
      Future.wait(loads).then<void>((_) {}, onError: (Object _, StackTrace _) {}).whenComplete(() {
        if (mounted) setState(() => _ready = true);
      }),
    );
  }

  @override
  Widget build(BuildContext context) => _ready ? widget.child : const SizedBox.expand();
}

/// A cast member drawn by the character engine: [action] when given, otherwise talking while
/// [speech] is theirs, otherwise idle. Keeps its place empty until its art is loaded.
class CastFigure extends StatelessWidget {
  const CastFigure({super.key, required this.id, this.speech, this.action, this.cue = 0, this.seed = 1});

  final String id;
  final Speech? speech;
  final CharacterAction? action;

  /// Bump to play [action] again.
  final int cue;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final art = CastArt.ready(id);
    if (art == null) return AspectRatio(aspectRatio: Stage.aspectRatio);
    final speech = this.speech;
    final talking = action == null && speech != null && speech.speaker == id;
    return KiyoCharacter(
      art: art,
      action: talking ? CharacterAction.talk : action ?? CharacterAction.idle,
      cue: talking ? speech.take : cue,
      mouthTrack: talking ? speech.track : null,
      talkPosition: talking ? speech.position : null,
      seed: seed,
    );
  }
}
