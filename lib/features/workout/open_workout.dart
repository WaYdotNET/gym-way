import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import 'active_session_screen.dart';
import 'rest_countdown.dart';
import 'rest_timer.dart';

/// Shows the workout of [sessionId] on top of the current screen.
Future<void> openWorkout(BuildContext context, int sessionId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActiveSessionScreen(sessionId: sessionId),
      ),
    );

/// `⏱ Recupero 00:59 · Chest press` while a rest of [session] runs, else
/// `null`.
Widget? restLine(
  BuildContext context,
  WorkoutSession session,
  RestState? rest,
  Duration left,
) {
  if (rest == null || rest.sessionId != session.id) return null;
  final text = context.l10n.workoutRestLeft(
    formatCountdown(left),
    rest.exerciseName,
  );
  return Row(
    children: [
      const Icon(Icons.timer_outlined, size: 18),
      const SizedBox(width: 4),
      Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
    ],
  );
}

/// The open workout above the navigation bar of every tab. A tap reopens
/// the workout.
class OpenWorkoutBar extends StatelessWidget {
  const OpenWorkoutBar({super.key, required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.primaryContainer,
      child: RestCountdown(
        builder: (context, rest, left) => ListTile(
          minTileHeight: 56,
          iconColor: colors.onPrimaryContainer,
          textColor: colors.onPrimaryContainer,
          leading: const Icon(Icons.fitness_center),
          title: Text(session.dayLabel, overflow: TextOverflow.ellipsis),
          subtitle: restLine(context, session, rest, left),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openWorkout(context, session.id),
        ),
      ),
    );
  }
}
