import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../quests/quest_providers.dart';
import 'battle_providers.dart';

final _placeProvider = StateProvider.autoDispose<String?>((ref) => null);
final _courseProvider = StateProvider.autoDispose<String?>((ref) => null);

/// Before a battle: pick the museum, then the theme (a course of that museum).
class BattleSetupScreen extends ConsumerWidget {
  const BattleSetupScreen({required this.mode, super.key});

  final BattleMode mode;

  Future<void> _start(
      BuildContext context, WidgetRef ref, String course) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final code = await ref.read(createBattleProvider)(course, mode);
      if (context.mounted) context.pushReplacement('/battle/$code');
    } on ApiException catch (e) {
      final message = switch (e.code) {
        'server_required' => l10n.battleNeedsServer,
        'battle_no_questions' => l10n.battleNoQuestions,
        _ => l10n.authServerUnreachable,
      };
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final courses = ref.watch(coursesViewProvider).valueOrNull ?? const [];
    final places = {for (final c in courses) c.place}.toList();
    final place =
        ref.watch(_placeProvider) ?? (places.length == 1 ? places.first : null);
    final themes = [
      for (final c in courses)
        if (c.place == place) c,
    ];
    final course = ref.watch(_courseProvider) ??
        (themes.length == 1 ? themes.first.slug : null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
            mode == BattleMode.live ? l10n.battleLive : l10n.battleTurnBased),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.battleChooseMuseum, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          for (final p in places) ...[
            _Choice(
              selected: p == place,
              leading: const IconBadge(icon: Icons.account_balance),
              title: p == 'hermitage' ? l10n.homeHermitage : p,
              onTap: () {
                ref.read(_placeProvider.notifier).state = p;
                ref.read(_courseProvider.notifier).state = null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          _Choice(
            selected: false,
            leading: const IconBadge(
                icon: Icons.lock_outline, color: AppColors.muted),
            title: l10n.homeMorePlacesSoon,
          ),
          if (place != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.battleChooseTheme, style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final theme in themes) ...[
              _ThemeChoice(
                course: theme,
                selected: theme.slug == course,
                onTap: () =>
                    ref.read(_courseProvider.notifier).state = theme.slug,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed:
                course == null ? null : () => _start(context, ref, course),
            icon: const Text('⚔️'),
            label: Text(l10n.battleStart),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.leading,
    required this.title,
    this.onTap,
  });

  final bool selected;
  final Widget leading;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.goldLight : AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.all,
        side: BorderSide(
          color: selected ? AppColors.palaceGold : AppColors.shadow,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: AppRadius.all,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              leading,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: onTap == null ? AppColors.muted : null),
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.palaceGreen),
            ],
          ),
        ),
      ),
    );
  }
}

/// A course as a battle theme, with its cover and how many questions it can ask.
class _ThemeChoice extends ConsumerWidget {
  const _ThemeChoice({
    required this.course,
    required this.selected,
    required this.onTap,
  });

  final Course course;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final questions = content.exercises(course.slug, locale).length +
        ref
            .watch(questsProvider(course.slug))
            .where((q) => q.mode == QuestMode.anywhere)
            .length;
    final cover = course.cover;
    return _Choice(
      selected: selected,
      onTap: onTap,
      leading: cover == null
          ? const IconBadge(icon: Icons.palette_outlined)
          : ClipRRect(
              borderRadius: AppRadius.button,
              child: Image.asset(cover.asset,
                  width: 56, height: 56, fit: BoxFit.cover),
            ),
      title: '${course.title}\n${l10n.battleThemeQuestions(questions)}',
    );
  }
}
