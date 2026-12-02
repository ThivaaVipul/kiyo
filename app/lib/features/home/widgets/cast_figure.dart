import 'package:flutter/widgets.dart';

import 'package:kiyo/art/character.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/rig.dart';

/// A cast member by id (content/cast.yaml), animated by [KiyoCharacter]. It loads its own art and stays an empty
/// stage of the same size until the art is ready.
class CastFigure extends StatefulWidget {
  const CastFigure({super.key, required this.id, this.action = CharacterAction.idle, this.seed = 1});

  final String id;
  final CharacterAction action;

  /// Seeds blinks, so figures side by side don't blink together.
  final int seed;

  @override
  State<CastFigure> createState() => _CastFigureState();
}

class _CastFigureState extends State<CastFigure> {
  CharacterArt? _art;

  @override
  void initState() {
    super.initState();
    CharacterArt.load(widget.id).then((art) {
      if (mounted) {
        setState(() => _art = art);
      } else {
        art.dispose();
      }
    });
  }

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = _art;
    if (art == null) return AspectRatio(aspectRatio: Stage.aspectRatio);
    return KiyoCharacter(art: art, action: widget.action, seed: widget.seed);
  }
}
