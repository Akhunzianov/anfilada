import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/outbox.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../expeditions/expedition_tasks.dart';
import '../expeditions/game_controller.dart';
import '../expeditions/game_model.dart';
import '../story/domain/story.dart';
import 'organized_store.dart';

class OrganizerScreen extends ConsumerStatefulWidget {
  const OrganizerScreen({super.key});
  @override
  ConsumerState<OrganizerScreen> createState() => _OrganizerScreenState();
}

class _OrganizerScreenState extends ConsumerState<OrganizerScreen> {
  final code = TextEditingController();
  List<Map<String, Object?>> quests = [];
  String? message;
  bool busy = false;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> action(Future<void> Function(OrganizedStore) work) async {
    setState(() {
      busy = true;
      message = null;
    });
    final store = ref.read(organizedStoreProvider);
    try {
      await work(store);
    } on ApiException catch (error) {
      if (mounted) {
        message = error.code == 'organizer_required'
            ? AppL10n.of(context).orgPermission
            : AppL10n.of(context).orgFailed;
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final store = ref.watch(organizedStoreProvider);
    ref.listen(organizedStoreProvider, (previous, next) {
      if (previous?.owner != next.owner) {
        quests = [];
        message = null;
      }
    });
    final locale = ref.watch(localeProvider);
    return Scaffold(
        appBar: AppBar(title: Text(l.orgTitle)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          Text(l.orgIntro),
          const SizedBox(height: AppSpacing.md),
          TextField(
              controller: code,
              decoration: InputDecoration(labelText: l.orgCode)),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
              onPressed: busy
                  ? null
                  : () => action((store) async {
                        final value = code.text.trim().toLowerCase();
                        if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(value)) {
                          throw const ApiException('invalid_code');
                        }
                        await store.join(value);
                        if (context.mounted) context.go('/organized/$value');
                      }),
              child: Text(l.orgDownload)),
          for (final entry in store.saved.entries)
            ListTile(
                title: Text(
                    (((entry.value! as Map<String, Object?>)['snapshot']!
                            as Map<String, Object?>)['title']!
                        as Map<String, Object?>)[locale]! as String),
                subtitle: Text(l.orgSaved),
                onTap: () => context.go('/organized/${entry.key}'),
                trailing: IconButton(
                    tooltip: l.orgSync,
                    icon: const Icon(Icons.sync),
                    onPressed: busy
                        ? null
                        : () => action((store) async {
                              final accepted = await store.sync(entry.key);
                              message = accepted ? l.orgSynced : l.orgFailed;
                              ref.invalidate(profileProvider);
                            }))),
          const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Divider()),
          OutlinedButton(
              onPressed: busy
                  ? null
                  : () => action((store) async {
                        final result =
                            await store.call('GET', '/organizer/quests');
                        quests = (result['quests']! as List<Object?>)
                            .cast<Map<String, Object?>>();
                      }),
              child: Text(l.orgMyQuests)),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      await showDialog<void>(
                          context: context,
                          builder: (_) =>
                              const Dialog.fullscreen(child: QuestEditor()));
                      if (mounted) setState(() {});
                    },
              child: Text(l.orgCreate)),
          for (final quest in quests)
            ListTile(
                title: Text((quest['title']! as Map<String, Object?>)[locale]!
                    as String),
                onTap: () async {
                  await showDialog<void>(
                      context: context,
                      builder: (_) => Dialog.fullscreen(
                          child: QuestEditor(initial: quest)));
                  if (mounted) setState(() {});
                }),
          if (busy) const LinearProgressIndicator(),
          if (message != null) Text(message!),
        ]));
  }
}

class QuestEditor extends ConsumerStatefulWidget {
  const QuestEditor({this.initial, super.key});
  final Map<String, Object?>? initial;
  @override
  ConsumerState<QuestEditor> createState() => _QuestEditorState();
}

class _QuestEditorState extends ConsumerState<QuestEditor> {
  final fields = List.generate(4, (_) => TextEditingController());
  final tasks = <String>[];
  String mode = 'museum';
  Map<String, Object?>? saved;
  String? notice;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    saved = widget.initial;
    if (saved case final data?) {
      mode = data['mode']! as String;
      tasks.addAll((data['task_ids']! as List<Object?>).cast<String>());
      for (var i = 0; i < 4; i++) {
        fields[i].text = (data[i < 2 ? 'title' : 'intro']!
            as Map<String, Object?>)[i.isEven ? 'ru' : 'en']! as String;
      }
    }
  }

  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  Map<String, Object?> get draft => {
        'title': {'ru': fields[0].text.trim(), 'en': fields[1].text.trim()},
        'intro': {'ru': fields[2].text.trim(), 'en': fields[3].text.trim()},
        'mode': mode,
        'task_ids': [...tasks]
      };
  bool valid() {
    if (fields.any((field) => field.text.trim().isEmpty) ||
        tasks.isEmpty ||
        tasks.length > 12) {
      return false;
    }
    final catalogue = ref.read(adventureCatalogueProvider);
    final seen = <String>{};
    for (final id in tasks) {
      if (!(catalogue.task(id)!['requires'] as List<Object?>? ?? [])
          .every(seen.contains)) {
        return false;
      }
      seen.add(id);
    }
    return true;
  }

  Future<void> execute(String kind) async {
    final l = AppL10n.of(context);
    if (!valid()) {
      setState(() => notice = l.orgInvalid);
      return;
    }
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      final store = ref.read(organizedStoreProvider);
      if (kind == 'preview') {
        setState(() => busy = false);
        await showDialog<void>(
            context: context,
            builder: (_) => Dialog.fullscreen(
                    child: OrganizedRun(snapshot: {
                  ...draft,
                  'catalogue': ref.read(adventureCatalogueProvider).json
                }, preview: true)));
      } else {
        saved = await store.call(
            saved == null ? 'POST' : 'PUT',
            saved == null
                ? '/organizer/quests'
                : '/organizer/quests/${saved!['id']}',
            {...draft, if (saved != null) 'revision': saved!['revision']});
        if (kind == 'publish') {
          final release = await store.call(
              'POST', '/organizer/quests/${saved!['id']}/publish');
          final invite = release['code']! as String;
          if (mounted) {
            await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                        title: Text(l.orgInvite),
                        content: SelectableText(invite),
                        actions: [
                          TextButton(
                              onPressed: () => Clipboard.setData(
                                  ClipboardData(text: invite)),
                              child: Text(l.orgCopy)),
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(l.orgClose))
                        ]));
          }
        }
        notice = l.orgSavedDraft;
      }
    } on ApiException {
      notice = l.orgFailed;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context),
        catalogue = ref.watch(adventureCatalogueProvider);
    ref.listen(organizedStoreProvider, (previous, next) {
      if (previous != null && previous.owner != next.owner) {
        Navigator.of(context).pop();
      }
    });
    final locale = ref.watch(localeProvider);
    return Scaffold(
        appBar: AppBar(title: Text(l.orgCreate)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          for (var i = 0; i < 4; i++)
            TextField(
                controller: fields[i],
                maxLength: i < 2 ? 120 : 2000,
                decoration: InputDecoration(
                    labelText: [
                  l.orgTitleRu,
                  l.orgTitleEn,
                  l.orgIntroRu,
                  l.orgIntroEn
                ][i])),
          DropdownButton<String>(
              value: mode,
              items: [
                DropdownMenuItem(value: 'museum', child: Text(l.orgMuseum)),
                DropdownMenuItem(value: 'home', child: Text(l.orgHome))
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() {
                        mode = value!;
                        tasks.clear();
                      })),
          Text(l.orgTaskOrder),
          for (final (index, id) in tasks.indexed)
            ListTile(
                title: Text(
                    '${index + 1}. ${catalogue.text(catalogue.task(id)!['title'], locale)}'),
                leading: IconButton(
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: busy || index == 0
                        ? null
                        : () => setState(() {
                              final previous = tasks[index - 1];
                              tasks[index - 1] = id;
                              tasks[index] = previous;
                            })),
                trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: busy
                        ? null
                        : () => setState(() => tasks.removeAt(index)))),
          DropdownButton<String>(
              isExpanded: true,
              hint: Text(l.orgAddTask),
              value: null,
              items: [
                for (final task in catalogue.tasks.where((task) =>
                    task['mode'] == mode && !tasks.contains(task['id'])))
                  DropdownMenuItem(
                      value: task['id']! as String,
                      child: Text(catalogue.text(task['title'], locale),
                          overflow: TextOverflow.ellipsis))
              ],
              onChanged: busy || tasks.length >= 12
                  ? null
                  : (id) => setState(() => tasks.add(id!))),
          const SizedBox(height: AppSpacing.md),
          for (final (kind, label) in [
            ('preview', l.orgPreview),
            ('save', l.orgSave),
            ('publish', l.orgPublish)
          ])
            Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: FilledButton(
                    onPressed: busy ? null : () => execute(kind),
                    child: Text(label))),
          if (saved != null)
            OutlinedButton(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        try {
                          final data = await ref
                              .read(organizedStoreProvider)
                              .call('GET',
                                  '/organizer/quests/${saved!['id']}/results');
                          final rows = (data['releases']! as List<Object?>)
                              .cast<Map<String, Object?>>();
                          notice = rows
                              .map((row) => l.orgStats(
                                  row['revision']! as int,
                                  row['joined']! as int,
                                  row['started']! as int,
                                  row['finished']! as int))
                              .join('\n');
                        } on ApiException {
                          notice = l.orgFailed;
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                child: Text(l.orgResults)),
          if (busy) const LinearProgressIndicator(),
          if (notice != null) Text(notice!),
        ]));
  }
}

class OrganizedPlayer extends ConsumerWidget {
  const OrganizedPlayer({required this.code, super.key});
  final String code;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(organizedStoreProvider);
    final run = store.run(code);
    if (run == null) return const OrganizerScreen();
    return OrganizedRun(
        key: ValueKey('${store.owner}.$code'),
        snapshot: run['snapshot']! as Map<String, Object?>,
        code: code);
  }
}

class OrganizedRun extends ConsumerStatefulWidget {
  const OrganizedRun(
      {required this.snapshot, this.code, this.preview = false, super.key});
  final Map<String, Object?> snapshot;
  final String? code;
  final bool preview;
  @override
  ConsumerState<OrganizedRun> createState() => _OrganizedRunState();
}

class _OrganizedRunState extends ConsumerState<OrganizedRun> {
  late List<String> done;
  StoryCheckpoint checkpoint = const StoryCheckpoint();
  bool busy = false;
  String? notice;
  List<String> get taskIds =>
      (widget.snapshot['task_ids']! as List<Object?>).cast<String>();
  @override
  void initState() {
    super.initState();
    final run = widget.preview
        ? null
        : ref.read(organizedStoreProvider).run(widget.code!);
    done = (run?['local'] as List<Object?>? ?? []).cast<String>().toList();
    if (run?['checkpoint'] case final Map<String, Object?> saved?) {
      checkpoint = StoryCheckpoint.fromJson(saved);
    }
  }

  Future<bool> save(StoryCheckpoint next) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      if (!widget.preview) {
        final store = ref.read(organizedStoreProvider),
            run = ref.read(organizedStoreProvider).run(widget.code!)!;
        final pending = (run['pending']! as List<Object?>).toList();
        if (next.solved && !checkpoint.solved) {
          pending.add({
            'idempotency_key': Outbox.newIdempotencyKey(),
            'task_id': taskIds[done.length],
            'answers': next.puzzle,
            'occurred_at': DateTime.now().toUtc().toIso8601String()
          });
        }
        await store.persist(widget.code!,
            {...run, 'checkpoint': next.toJson(), 'pending': pending});
      }
      if (mounted) setState(() => checkpoint = next);
      return true;
    } on ApiException {
      if (mounted) notice = AppL10n.of(context).orgFailed;
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> advance() async {
    setState(() => busy = true);
    try {
      final next = [...done, taskIds[done.length]];
      if (!widget.preview) {
        final store = ref.read(organizedStoreProvider);
        await store.persist(widget.code!,
            {...store.run(widget.code!)!, 'local': next, 'checkpoint': null});
      }
      if (mounted) {
        setState(() {
          done = next;
          checkpoint = const StoryCheckpoint();
        });
      }
    } on ApiException {
      if (mounted) notice = AppL10n.of(context).orgFailed;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context), locale = ref.watch(localeProvider);
    final catalogue = AdventureCatalogue(
        widget.snapshot['catalogue']! as Map<String, Object?>);
    final finished = done.length == taskIds.length;
    final task = finished ? null : catalogue.task(taskIds[done.length])!;
    return Scaffold(
        appBar: AppBar(
            title: Text((widget.snapshot['title']!
                as Map<String, Object?>)[locale]! as String)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          Text((widget.snapshot['intro']! as Map<String, Object?>)[locale]!
              as String),
          if (widget.preview) Text(l.orgPreviewNotice),
          Text('${done.length} / ${taskIds.length}'),
          if (finished)
            Text(l.orgFinished)
          else ...[
            Text(catalogue.text(task!['title'], locale),
                style: Theme.of(context).textTheme.titleLarge),
            Text(catalogue.text(task['brief'], locale)),
            if (task['verified'] != true) Text(l.commonUnverifiedContent),
            ProviderScope(
                overrides: [
                  adventureCatalogueProvider.overrideWithValue(catalogue)
                ],
                child: IgnorePointer(
                    ignoring: busy || checkpoint.solved,
                    child: ExpeditionTask(
                        key: ValueKey(taskIds[done.length]),
                        taskId: taskIds[done.length],
                        checkpoint: checkpoint,
                        save: save))),
            if (checkpoint.solved)
              Text(catalogue.text(task['discovery'], locale)),
            if (checkpoint.solved) const SizedBox(height: AppSpacing.md),
            if (checkpoint.solved)
              FilledButton(
                  onPressed: busy ? null : advance, child: Text(l.orgNext)),
          ],
          if (!widget.preview) ...[
            Text(l.orgPending),
          ],
          if (notice != null) Text(notice!),
        ]));
  }
}
