import 'dart:collection';

import '../../models/models.dart';

/// Pure, deterministic allocation algorithms (no Flutter dependency).
///
/// * Group preferences over teachers = explicit teacher preferences, then the
///   teachers of the preferred topics (duplicates removed). An active request's
///   target teacher is ranked first.
/// * Teacher preferences over groups = specialty match, keyword overlap and how
///   highly the group ranked that teacher (ties broken by group id).
/// * Capacity of a teacher = maxCapacity - currentLoad.
class AllocationEngine {
  AllocationEngine({
    required List<StudentGroup> groups,
    required List<Teacher> teachers,
    required this._topics,
    DateTime Function()? clock,
  })  : groups = (List<StudentGroup>.of(groups)..sort((a, b) => a.id.compareTo(b.id))),
        teachers = (List<Teacher>.of(teachers)..sort((a, b) => a.id.compareTo(b.id))),
        _clock = clock ?? DateTime.now {
    for (final Teacher t in this.teachers) {
      _teachersById[t.id] = t;
    }
    for (final StudentGroup g in this.groups) {
      _prefs[g.id] = _buildPreferences(g);
    }
  }

  /// Candidate groups, sorted by id.
  final List<StudentGroup> groups;

  /// All teachers, sorted by id.
  final List<Teacher> teachers;
  final Map<String, Topic> _topics;
  final DateTime Function() _clock;
  final Map<String, Teacher> _teachersById = <String, Teacher>{};
  final Map<String, List<String>> _prefs = <String, List<String>>{};

  List<String> preferencesOf(String groupId) => _prefs[groupId] ?? const <String>[];

  List<String> _buildPreferences(StudentGroup g) {
    final List<String> out = <String>[];
    void add(String? id) {
      if (id != null && _teachersById.containsKey(id) && !out.contains(id)) out.add(id);
    }

    if (g.requestStatus.isActive) add(g.requestedTeacherId);
    g.preferenceTeacherIds.forEach(add);
    for (final String topicId in g.preferenceTopicIds) {
      add(_topics[topicId]?.teacherId);
    }
    return out;
  }

  /// Number of teacher keywords found in the group's topic texts.
  int keywordHits(Teacher t, StudentGroup g) {
    final String text = <String?>[
      g.proposedTopicTitle,
      g.proposedTopicDesc,
      for (final String id in g.preferenceTopicIds) _topics[id]?.title,
    ].whereType<String>().join(' ').toLowerCase();
    return t.keywords.where((String k) => text.contains(k.toLowerCase())).length;
  }

  /// How much teacher [t] wants group [g] (higher is better).
  double teacherScore(Teacher t, StudentGroup g) {
    double s = 0;
    if (t.specialty == g.specialty) s += 10;
    s += keywordHits(t, g) * 2;
    final int rank = preferencesOf(g.id).indexOf(t.id);
    if (rank >= 0) s += (5 - rank).clamp(0, 5);
    return s;
  }

  int _compareForTeacher(Teacher t, StudentGroup a, StudentGroup b) {
    final int byScore = teacherScore(t, b).compareTo(teacherScore(t, a));
    return byScore != 0 ? byScore : a.id.compareTo(b.id);
  }

  /// Satisfaction of a group with a teacher, 0–1.
  double satisfaction(StudentGroup g, String? teacherId) {
    if (teacherId == null) return 0;
    final Teacher? t = _teachersById[teacherId];
    if (t == null) return 0;
    final List<String> p = preferencesOf(g.id);
    final int rank = p.indexOf(teacherId);
    if (rank >= 0) return (p.length - rank) / p.length;
    final bool sameSpecialty = t.specialty == g.specialty;
    if (p.isEmpty) return sameSpecialty ? 1.0 : 0.5; // delegated: no preference expressed
    return sameSpecialty ? 0.3 : 0.1;
  }

  Map<String, int> _initialLoads() => <String, int>{for (final Teacher t in teachers) t.id: t.currentLoad};

  // ---------------------------------------------------------------------------
  // Algorithms
  // ---------------------------------------------------------------------------

  /// Gale–Shapley, group-proposing, many-to-one with teacher quotas.
  AllocationResult stableMarriage() {
    final Map<String, int> load = _initialLoads();
    final Map<String, String> a = _galeShapley(groups, load);
    return evaluate(AllocationMethod.stableMarriage, a);
  }

  /// Deterministic weighted greedy approximation of the LP objective
  /// `max Σ (wS · satisfaction − wB · utilization)` under capacity constraints.
  AllocationResult lpWeighted(double satisfactionWeight, double balanceWeight) {
    final Map<String, int> load = _initialLoads();
    final Map<String, String> a = _weightedGreedy(
      groups,
      load,
      satisfactionWeight,
      balanceWeight,
      specialtyOnly: false,
    );
    return evaluate(
      AllocationMethod.lp,
      a,
      satisfactionWeight: satisfactionWeight,
      balanceWeight: balanceWeight,
    );
  }

  /// Stable matching first, then weighted balancing of the leftovers among
  /// teachers of the same specialty that still have capacity.
  AllocationResult hybrid(double satisfactionWeight, double balanceWeight) {
    final Map<String, int> load = _initialLoads();
    final Map<String, String> a = _galeShapley(groups, load);
    final List<StudentGroup> leftovers =
        groups.where((StudentGroup g) => !a.containsKey(g.id)).toList();
    a.addAll(_weightedGreedy(
      leftovers,
      load,
      satisfactionWeight,
      balanceWeight,
      specialtyOnly: true,
    ));
    return evaluate(
      AllocationMethod.hybrid,
      a,
      satisfactionWeight: satisfactionWeight,
      balanceWeight: balanceWeight,
    );
  }

  /// Mutates [load] with the accepted assignments.
  Map<String, String> _galeShapley(List<StudentGroup> candidates, Map<String, int> load) {
    final Map<String, int> next = <String, int>{for (final StudentGroup g in candidates) g.id: 0};
    final Map<String, List<StudentGroup>> held = <String, List<StudentGroup>>{
      for (final Teacher t in teachers) t.id: <StudentGroup>[],
    };
    final Queue<StudentGroup> free = Queue<StudentGroup>.of(candidates);

    while (free.isNotEmpty) {
      final StudentGroup g = free.removeFirst();
      final List<String> p = preferencesOf(g.id);
      final int i = next[g.id]!;
      if (i >= p.length) continue; // exhausted its list: stays unassigned
      next[g.id] = i + 1;

      final Teacher t = _teachersById[p[i]]!;
      final int capacity = t.maxCapacity - load[t.id]!;
      if (capacity <= 0) {
        free.add(g);
        continue;
      }
      final List<StudentGroup> list = held[t.id]!..add(g);
      if (list.length > capacity) {
        list.sort((StudentGroup x, StudentGroup y) => _compareForTeacher(t, x, y));
        free.add(list.removeLast());
      }
    }

    final Map<String, String> result = <String, String>{};
    held.forEach((String teacherId, List<StudentGroup> list) {
      for (final StudentGroup g in list) {
        result[g.id] = teacherId;
      }
      load[teacherId] = load[teacherId]! + list.length;
    });
    return result;
  }

  /// Repeatedly picks the best (group, teacher) pair. Mutates [load].
  Map<String, String> _weightedGreedy(
    List<StudentGroup> candidates,
    Map<String, int> load,
    double wS,
    double wB, {
    required bool specialtyOnly,
  }) {
    final List<StudentGroup> pending = List<StudentGroup>.of(candidates);
    final Map<String, String> result = <String, String>{};

    while (pending.isNotEmpty) {
      StudentGroup? bestGroup;
      Teacher? bestTeacher;
      double best = double.negativeInfinity;

      for (final StudentGroup g in pending) {
        final List<String> p = preferencesOf(g.id);
        for (final Teacher t in teachers) {
          if (load[t.id]! >= t.maxCapacity) continue;
          final bool sameSpecialty = t.specialty == g.specialty;
          final bool eligible = specialtyOnly ? sameSpecialty : (sameSpecialty || p.contains(t.id));
          if (!eligible) continue;
          final double utilization = (load[t.id]! + 1) / t.maxCapacity;
          final double score = wS * satisfaction(g, t.id) - wB * utilization;
          if (score > best + 1e-9) {
            best = score;
            bestGroup = g;
            bestTeacher = t;
          }
        }
      }

      if (bestGroup == null || bestTeacher == null) break;
      result[bestGroup.id] = bestTeacher.id;
      load[bestTeacher.id] = load[bestTeacher.id]! + 1;
      pending.remove(bestGroup);
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Metrics
  // ---------------------------------------------------------------------------

  AllocationResult evaluate(
    AllocationMethod method,
    Map<String, String> assignments, {
    Map<String, String> manualOverrides = const <String, String>{},
    double? satisfactionWeight,
    double? balanceWeight,
  }) {
    double satisfactionSum = 0;
    final List<String> unassigned = <String>[];
    for (final StudentGroup g in groups) {
      final String? t = assignments[g.id];
      if (t == null) unassigned.add(g.id);
      satisfactionSum += satisfaction(g, t);
    }

    final Map<String, int> load = _initialLoads();
    for (final String t in assignments.values) {
      if (load.containsKey(t)) load[t] = load[t]! + 1;
    }
    double variance = 0;
    if (teachers.isNotEmpty) {
      final List<double> ratios = <double>[
        for (final Teacher t in teachers) t.maxCapacity == 0 ? 1 : load[t.id]! / t.maxCapacity,
      ];
      final double mean = ratios.reduce((double a, double b) => a + b) / ratios.length;
      variance = ratios
              .map((double r) => (r - mean) * (r - mean))
              .reduce((double a, double b) => a + b) /
          ratios.length;
    }

    return AllocationResult(
      method: method,
      assignments: assignments,
      satisfactionRate: groups.isEmpty ? 0 : satisfactionSum / groups.length * 100,
      loadVariance: variance,
      assignedCount: groups.length - unassigned.length,
      unassignedCount: unassigned.length,
      unassignedGroupIds: unassigned,
      createdAt: _clock(),
      manualOverrides: manualOverrides,
      satisfactionWeight: satisfactionWeight,
      balanceWeight: balanceWeight,
    );
  }
}
