import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/rig.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// One character's parts, compiled to pictures once and reused every frame,
/// with the rig that places them.
class CharacterArt {
  CharacterArt._(this.id, this.rig, this._pictures);

  final String id;
  final Rig rig;
  final Map<Part, ui.Picture> _pictures;

  ui.Picture operator [](Part part) => _pictures[part]!;

  /// The asset folder of the character [id]'s parts.
  static String folder(String id) => 'assets/art/$id';

  /// Loads the character [id]: its parts from [folder], its rig from [castRigs].
  static Future<CharacterArt> load(String id, {AssetBundle? bundle}) async {
    final rig = castRigs[id];
    if (rig == null) throw ArgumentError.value(id, 'id', 'no rig in castRigs');
    final pictures = await Future.wait(
      Part.values.map(
        (part) => vg.loadPicture(
          AssetBytesLoader('${folder(id)}/${part.file}.svg', assetBundle: bundle),
          null,
          // Parts share the artboard, so the viewbox clip would only cost.
          clipViewbox: false,
        ),
      ),
    );
    return CharacterArt._(id, rig, {for (final (i, part) in Part.values.indexed) part: pictures[i].picture});
  }

  void dispose() {
    for (final picture in _pictures.values) {
      picture.dispose();
    }
  }
}
