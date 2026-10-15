import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/storage/database.dart';
import '../domain/studio_document.dart';

class StudioArtwork {
  const StudioArtwork(
      {required this.id, required this.document, required this.updated});
  final String id;
  final StudioDocument document;
  final DateTime updated;
}

class StudioStore {
  StudioStore(this.database, this.owner);
  final LocalDatabase database;
  final String owner;
  Future<StudioDocument?> loadDraft() async {
    return load('draft');
  }

  Future<StudioDocument?> load(String id) async {
    final row = await (database.select(database.studioPieces)
          ..where((t) => t.owner.equals(owner) & t.pieceId.equals(id)))
        .getSingleOrNull();
    return row == null ? null : StudioDocument.decode(row.document);
  }

  Future<void> save(String id, StudioDocument document,
      {bool draft = false}) async {
    await database.into(database.studioPieces).insertOnConflictUpdate(
        StudioPiecesCompanion.insert(
            owner: owner,
            pieceId: id,
            title: document.title,
            document: jsonEncode(document.toJson()),
            isDraft: Value(draft),
            updatedMilliseconds: DateTime.now().millisecondsSinceEpoch));
  }

  Future<void> saveDraft(StudioDocument document) =>
      save('draft', document, draft: true);
  Future<List<StudioArtwork>> gallery() async {
    final rows = await (database.select(database.studioPieces)
          ..where((t) => t.owner.equals(owner) & t.isDraft.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedMilliseconds)]))
        .get();
    return [
      for (final row in rows)
        StudioArtwork(
            id: row.pieceId,
            document: StudioDocument.decode(row.document),
            updated:
                DateTime.fromMillisecondsSinceEpoch(row.updatedMilliseconds))
    ];
  }

  Future<void> delete(String id) async {
    await (database.delete(database.studioPieces)
          ..where((t) =>
              t.owner.equals(owner) &
              t.pieceId.equals(id) &
              t.isDraft.equals(false)))
        .go();
  }
}
