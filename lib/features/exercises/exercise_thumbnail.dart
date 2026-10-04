import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/catalog.dart';
import '../../data/database.dart';

/// Exercise image: the user's photo, else the catalog image, else an icon.
class ExerciseThumbnail extends StatelessWidget {
  /// A rounded square of [size].
  const ExerciseThumbnail(this.exercise, {super.key, double this.size = 48});

  /// Fills its parent, for example a card header.
  const ExerciseThumbnail.fill(this.exercise, {super.key}) : size = null;

  final Exercise exercise;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final side = size;
    if (side == null) return SizedBox.expand(child: _image(context));
    return ClipRRect(
      borderRadius: BorderRadius.circular(side / 6),
      child: SizedBox.square(dimension: side, child: _image(context)),
    );
  }

  Widget _image(BuildContext context) {
    final photoFile = exercise.photoFile;
    if (photoFile != null) {
      return Image.file(
        AppScope.of(context).photos.fileFor(photoFile),
        fit: BoxFit.cover,
        errorBuilder: _fallback,
      );
    }
    final catalogId = exercise.catalogId;
    if (catalogId != null) {
      return Image.asset(
        catalogImageAsset(catalogId),
        fit: BoxFit.cover,
        errorBuilder: _fallback,
      );
    }
    return _icon(context);
  }

  Widget _fallback(BuildContext context, Object error, StackTrace? stack) =>
      _icon(context);

  Widget _icon(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.fitness_center,
        size: (size ?? 96) / 2,
        color: colors.onSurfaceVariant,
      ),
    );
  }
}
