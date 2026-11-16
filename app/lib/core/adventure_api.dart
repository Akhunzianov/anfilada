abstract interface class AdventureGameApi {
  Future<Map<String, Object?>> getAdventureState();
  Future<Map<String, Object?>> syncAdventureEvents(
      List<Map<String, Object?>> events);
}
