import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_painter.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/particles.dart';
import 'package:kiyo/art/pose.dart';
import 'package:kiyo/art/rig.dart';

/// Reads a clip's playback position; called once a frame while talking,
/// for example `() => player.position`.
typedef PositionReader = Duration Function();

/// An animated character. Change [action] (or bump [cue] to replay it) and
/// the character blends into the new motion. While talking, the mouth
/// follows [mouthTrack], relaxed (see [MouthTrack.relaxed]), at the position
/// [talkPosition] reports.
class KiyoCharacter extends StatefulWidget {
  const KiyoCharacter({
    super.key,
    required this.art,
    this.action = CharacterAction.idle,
    this.cue = 0,
    this.mouthTrack,
    this.talkPosition,
    this.style = CharacterStyle.standard,
    this.seed = 1,
  });

  final CharacterArt art;
  final CharacterAction action;
  final int cue;
  final MouthTrack? mouthTrack;
  final PositionReader? talkPosition;
  final CharacterStyle style;

  /// Seeds blinks and confetti, so each run looks random but renders the same.
  final int seed;

  @override
  State<KiyoCharacter> createState() => _KiyoCharacterState();
}

class _KiyoCharacterState extends State<KiyoCharacter> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final BlinkSchedule _blinks = BlinkSchedule(widget.seed);
  final _pose = ValueNotifier<CharacterPose>(CharacterPose.rest);
  final _burstClock = ValueNotifier<double>(0);

  MouthTrack? _track;
  Duration _actionStart = Duration.zero;
  bool _restart = false;
  CharacterPose? _blendFrom;
  Burst? _burst;
  bool _burstShown = false;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _track = widget.mouthTrack?.relaxed();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still == _still && (still || _ticker.isActive)) return;
    _still = still;
    if (still) {
      _ticker.stop();
      _burst = null;
      _burstShown = false;
      _pose.value = stillPose(widget.action);
    } else {
      _actionStart = Duration.zero;
      _blendFrom = null;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(KiyoCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mouthTrack != oldWidget.mouthTrack) {
      _track = widget.mouthTrack?.relaxed();
    }
    if (widget.action == oldWidget.action && widget.cue == oldWidget.cue) {
      return;
    }
    if (_still) {
      _pose.value = stillPose(widget.action);
    } else {
      // Start on the next tick, so the first frame shown is the motion's
      // first frame.
      _restart = true;
    }
  }

  void _tick(Duration elapsed) {
    if (_restart) {
      _restart = false;
      _actionStart = elapsed;
      _blendFrom = _pose.value;
      _burst = widget.action == CharacterAction.cheer
          ? Burst(seed: widget.seed * 7919 + widget.cue, rig: widget.art.rig, style: widget.style)
          : null;
    }
    final since = elapsed - _actionStart;
    final talking = widget.action == CharacterAction.talk;
    var pose = actionPose(
      widget.action,
      idlePose(elapsed, _blinks),
      since: since,
      track: _track,
      talkPosition: talking ? widget.talkPosition?.call() : null,
    );
    final from = _blendFrom;
    if (from != null) {
      final u = since.inMicroseconds / Motion.blend.inMicroseconds;
      if (u >= 1) {
        _blendFrom = null;
      } else {
        pose = CharacterPose.lerp(from, pose, Motion.blendCurve.transform(u));
      }
    }
    _pose.value = pose;
    _updateBurst(since);
  }

  void _updateBurst(Duration since) {
    final burst = _burst;
    if (burst == null) {
      if (_burstShown) setState(() => _burstShown = false);
      return;
    }
    final t = (since - Motion.burstDelay).inMicroseconds / 1e6;
    final live = t >= 0 && t < burst.duration;
    _burstClock.value = t;
    // The particle layers exist only while pieces are in the air.
    if (live != _burstShown) setState(() => _burstShown = live);
    if (t >= burst.duration) _burst = null;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pose.dispose();
    _burstClock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final burst = _burstShown ? _burst : null;
    return AspectRatio(
      aspectRatio: Stage.aspectRatio,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          if (burst != null) _burstLayer(burst, front: false),
          RepaintBoundary(
            key: const ValueKey('body'),
            child: CustomPaint(
              painter: CharacterPainter(art: widget.art, pose: _pose, style: widget.style),
            ),
          ),
          if (burst != null) _burstLayer(burst, front: true),
        ],
      ),
    );
  }

  Widget _burstLayer(Burst burst, {required bool front}) {
    return IgnorePointer(
      key: ValueKey(front ? 'front' : 'back'),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: BurstPainter(burst: burst, time: _burstClock, front: front),
        ),
      ),
    );
  }
}
