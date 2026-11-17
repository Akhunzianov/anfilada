import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../l10n/app_localizations.dart';

class AppThemeSwitch extends ConsumerWidget {
  const AppThemeSwitch({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final mode = ref.watch(themeModeProvider);
    return IconButton(
        key: const ValueKey('theme-toggle'),
        isSelected: mode == ThemeMode.dark,
        tooltip: l10n.commonTheme,
        icon: Icon(mode == ThemeMode.dark
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined),
        onPressed: () async {
          final saved = await ref.read(setThemeModeProvider)(
              mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
          if (!saved && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l10n.storySaveError)));
          }
        });
  }
}
