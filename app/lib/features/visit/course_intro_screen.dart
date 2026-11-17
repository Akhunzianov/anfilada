import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

/// The priming lesson read before the visit, so the user walks into the halls knowing
/// what to look for.
class CourseIntroScreen extends ConsumerWidget {
  const CourseIntroScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final course = ref.watch(courseViewProvider(slug));

    return Scaffold(
      appBar:
          AppBar(title: Text(course.valueOrNull?.title ?? l10n.commonLoading)),
      body: course.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(courseProvider(slug)),
        ),
        data: (data) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (data.hasUnverifiedContent) ...[
              UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final section in data.intro) ...[
              _IntroCard(section: section),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              onPressed: () => context.pushReplacement('/course/$slug'),
              child: Text(l10n.visitGoToHalls),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.section});

  final IntroSection section;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (section.picture case final picture?)
            PictureBanner(picture: picture),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(section.heading,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(section.body,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
