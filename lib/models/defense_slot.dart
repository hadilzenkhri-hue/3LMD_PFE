/// A scheduled graduation project defense.
class DefenseSlot {
  DefenseSlot({
    required this.id,
    required this.groupId,
    required DateTime date,
    required this.time,
    required this.room,
    required List<String> committee,
  })  : date = DateTime(date.year, date.month, date.day),
        committee = List<String>.unmodifiable(committee);

  /// Every defense is assumed to last this long.
  static const int durationMinutes = 60;

  static final RegExp timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  final String id;
  final String groupId;

  /// Date only (time of day stripped).
  final DateTime date;

  /// 24h "HH:mm".
  final String time;
  final String room;

  /// Teacher ids of the jury members.
  final List<String> committee;

  int get startMinutes {
    final List<String> parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  /// True when both slots are on the same day and their time ranges overlap.
  bool overlaps(DefenseSlot other) {
    if (date != other.date) return false;
    return (startMinutes - other.startMinutes).abs() < durationMinutes;
  }
}
