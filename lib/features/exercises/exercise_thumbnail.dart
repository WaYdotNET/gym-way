import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/catalog.dart';
import '../../data/database.dart';

/// Square exercise image: the user's photo, else the catalog image, else an
/// icon.
class ExerciseThumbnail extends StatelessWidget {
  const ExerciseThumbnail(this.exercise, {super.key, this.size = 48});

  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 6),
      child: SizedBox.square(dimension: size, child: _image(context)),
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
        size: size / 2,
        color: colors.onSurfaceVariant,
      ),
    );
  }
}
