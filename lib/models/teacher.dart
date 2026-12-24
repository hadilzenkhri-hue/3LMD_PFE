/// A supervisor. `currentLoad` counts all supervised groups (including groups
/// outside this demo), so it is stored rather than derived.
class Teacher {
  Teacher({
    required this.id,
    required this.name,
    required this.email,
    required this.rank,
    required this.specialty,
    required List<String> keywords,
    required this.bio,
    required this.minCapacity,
    required this.maxCapacity,
    this.currentLoad = 0,
  }) : keywords = List<String>.of(keywords);

  final String id;
  String name;
  final String email;
  String rank;
  String specialty;
  List<String> keywords;
  String bio;
  int minCapacity;
  int maxCapacity;
  int currentLoad;

  int get remainingCapacity => (maxCapacity - currentLoad).clamp(0, maxCapacity);
  bool get isFull => currentLoad >= maxCapacity;
  bool get isNearFull => !isFull && remainingCapacity <= 1;
  bool get isBelowMinimum => currentLoad < minCapacity;
  double get loadRatio => maxCapacity == 0 ? 1 : currentLoad / maxCapacity;
}
