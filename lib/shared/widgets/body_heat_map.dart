import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/app_settings.dart';
import '../../domain/stats.dart';
import '../../features/exercises/labels.dart';

/// Sets at which a muscle overlay reaches full opacity.
const _fullHeatSets = 10.0;

/// Opacity of the overlay of a muscle with [sets] sets: 0.25 for a trace,
/// up to 1 at [_fullHeatSets] sets or more.
double heatOpacity(double sets) =>
    0.25 + 0.75 * math.min(sets / _fullHeatSets, 1);

/// The grey body of [figure] with the overlay of each muscle in [volumes]
/// that has sets, more opaque the more sets it got. The overlays only show
/// where the volume is: the legend next to the map gives it in words.
class BodyHeatMap extends StatelessWidget {
  const BodyHeatMap({
    super.key,
    required this.figure,
    required this.volumes,
    this.height = 200,
  });

  final BodyFigure figure;
  final List<MuscleVolume> volumes;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            muscleBodyAsset(figure),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
          ),
          for (final volume in volumes)
            if (volume.sets > 0) _overlay(volume),
        ],
      ),
    );
  }

  /// A muscle key without a map draws nothing, so the body stays visible.
  Widget _overlay(MuscleVolume volume) => Opacity(
    opacity: heatOpacity(volume.sets),
    child: SvgPicture.asset(
      muscleMapAsset(volume.muscle, figure),
      fit: BoxFit.contain,
      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
    ),
  );
}
