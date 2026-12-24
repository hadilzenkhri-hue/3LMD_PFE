import 'enums.dart';

/// Output of one allocation run. Immutable: overrides produce a new result.
class AllocationResult {
  AllocationResult({
    required this.method,
    required Map<String, String> assignments,
    required this.satisfactionRate,
    required this.loadVariance,
    required this.assignedCount,
    required this.unassignedCount,
    required List<String> unassignedGroupIds,
    required this.createdAt,
    Map<String, String> manualOverrides = const <String, String>{},
    this.satisfactionWeight,
    this.balanceWeight,
    this.isApproved = false,
  })  : assignments = Map<String, String>.unmodifiable(assignments),
        unassignedGroupIds = List<String>.unmodifiable(unassignedGroupIds),
        manualOverrides = Map<String, String>.unmodifiable(manualOverrides);

  final AllocationMethod method;

  /// groupId -> teacherId
  final Map<String, String> assignments;

  /// Mean group satisfaction, 0–100.
  final double satisfactionRate;

  /// Population variance of teacher utilization (load / maxCapacity) after allocation.
  final double loadVariance;
  final int assignedCount;
  final int unassignedCount;
  final List<String> unassignedGroupIds;

  /// groupId -> teacherId set manually by the admin.
  final Map<String, String> manualOverrides;
  final double? satisfactionWeight;
  final double? balanceWeight;
  final DateTime createdAt;
  final bool isApproved;

  AllocationResult copyWith({bool? isApproved}) => AllocationResult(
        method: method,
        assignments: assignments,
        satisfactionRate: satisfactionRate,
        loadVariance: loadVariance,
        assignedCount: assignedCount,
        unassignedCount: unassignedCount,
        unassignedGroupIds: unassignedGroupIds,
        createdAt: createdAt,
        manualOverrides: manualOverrides,
        satisfactionWeight: satisfactionWeight,
        balanceWeight: balanceWeight,
        isApproved: isApproved ?? this.isApproved,
      );
}
