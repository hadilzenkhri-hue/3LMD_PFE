import 'package:flutter_test/flutter_test.dart';
import 'package:smart_pfe/core/app_state.dart';
import 'package:smart_pfe/core/l10n/localized_text.dart';
import 'package:smart_pfe/data/mock_data.dart';
import 'package:smart_pfe/models/models.dart';

AppState newState() => AppState(clock: () => DateTime(2026, 12, 19, 10));

void expectOk(ActionResult r) => expect(r.success, isTrue, reason: '$r');

void expectFail(ActionResult r, String key) {
  expect(r.success, isFalse, reason: '$r');
  expect(r.message.key, key);
}

/// Logs in as [email] (any role), runs [body], then logs out.
void as(AppState s, String email, UserRole role, void Function() body) {
  expectOk(s.login(email, MockSeed.demoPassword, role));
  body();
  s.logout();
}

const String meriem = 'meriem.hamdi@univ-ouargla.dz'; // G4, rejected (NET)

void main() {
  group('auth', () {
    test('rejects bad credentials and wrong role', () {
      final AppState s = newState();
      expectFail(s.login('', '', UserRole.student), 'auth.missing');
      expectFail(s.login(MockSeed.demoStudentEmail, 'nope', UserRole.student), 'auth.invalid');
      expectFail(s.login(MockSeed.demoStudentEmail, MockSeed.demoPassword, UserRole.admin), 'auth.wrongRole');
      expect(s.isLoggedIn, isFalse);
    });

    test('demo logins open the matching session', () {
      final AppState s = newState();
      expectOk(s.loginAsDemoStudent());
      expect(s.currentGroup?.id, 'G1');
      expectOk(s.loginAsDemoTeacher());
      expect(s.currentTeacher?.id, 'T1');
      expectOk(s.loginAsDemoAdmin());
      expect(s.currentRole, UserRole.admin);
      s.logout();
      expect(s.isLoggedIn, isFalse);
    });

    test('notifications are filtered by role and target', () {
      final AppState s = newState()..loginAsDemoTeacher();
      expect(s.visibleNotifications.every((NotificationItem n) => n.roleTarget == UserRole.teacher), isTrue);
      expect(s.unreadCount, 1);
      s.markAllNotificationsRead();
      expect(s.unreadCount, 0);
    });
  });

  group('student', () {
    test('cannot submit while a request is active; can withdraw', () {
      final AppState s = newState()..loginAsDemoStudent();
      expectFail(s.submitNewRequest(type: RequestType.directTeacher, teacherId: 'T5'), 'req.alreadyActive');
      expectOk(s.withdrawRequest());
      expect(s.currentGroup!.requestStatus, RequestStatus.draft);
      expectOk(s.submitNewRequest(type: RequestType.directTeacher, teacherId: 'T5'));
      expect(s.currentGroup!.requestedTeacherId, 'T5');
    });

    test('proposed topic needs a teacher or delegation', () {
      final AppState s = newState()..loginAsDemoStudent();
      s.withdrawRequest();
      expectFail(
        s.submitNewRequest(type: RequestType.proposedTopic, proposedTitle: 'Smart campus', proposedDesc: 'A long enough description'),
        'req.teacherOrDelegate',
      );
      expectOk(s.submitNewRequest(
        type: RequestType.proposedTopic,
        proposedTitle: 'Smart campus',
        proposedDesc: 'A long enough description',
        delegateToAdmin: true,
      ));
      expect(s.currentGroup!.isDelegatedPending, isTrue);
    });

    test('closed phase blocks submissions', () {
      final AppState s = newState();
      as(s, MockSeed.demoAdminEmail, UserRole.admin, () => s.togglePhase(AppPhase.studentRequests));
      s.loginAsDemoStudent();
      s.withdrawRequest();
      expectFail(s.submitNewRequest(type: RequestType.directTeacher, teacherId: 'T5'), 'phase.closed');
    });

    test('group members and files are validated', () {
      final AppState s = newState()..loginAsDemoStudent();
      expectOk(s.addGroupMember('Nour Benamor'));
      expectFail(s.addGroupMember('Another Student'), 'group.full');
      expectFail(s.removeGroupMember('Amina Benali'), 'group.cannotRemoveLeader');
      expectFail(s.uploadMockFile('report.pdf', 1000), 'file.noSupervisor');
    });

    test('reapply after rejection targets the alternative', () {
      final AppState s = newState();
      as(s, meriem, UserRole.student, () {
        expectOk(s.reapplyWithAlternative(teacherId: 'T1'));
        expect(s.currentGroup!.requestStatus, RequestStatus.pending);
        expect(s.currentGroup!.requestedTeacherId, 'T1');
      });
    });
  });

  group('student (step 3)', () {
    test('group info is validated and renames the leader member', () {
      final AppState s = newState()..loginAsDemoStudent();
      expectFail(s.updateGroupInfo(groupName: 'Team', leaderName: 'Amina Benali', studentId: '123'), 'group.badStudentId');
      expectFail(s.updateGroupInfo(groupName: 'Team', leaderName: 'Sara Kaci', studentId: '212131000101'), 'group.duplicate');
      expectOk(s.updateGroupInfo(groupName: 'Nakhla 2', leaderName: 'Amina B. Benali', studentId: '212131000999'));
      expect(s.currentGroup!.members.first, 'Amina B. Benali');
      expect(s.currentGroup!.leaderName, 'Amina B. Benali');
    });

    test('submit stores ranked preferences atomically', () {
      final AppState s = newState()..loginAsDemoStudent();
      s.withdrawRequest();
      expectFail(
        s.submitNewRequest(type: RequestType.directTeacher, teacherId: 'T5', preferenceTeacherIds: <String>['T5', 'T5']),
        'prefs.duplicates',
      );
      expect(s.currentGroup!.requestStatus, RequestStatus.draft);
      expectOk(s.submitNewRequest(
        type: RequestType.directTeacher,
        teacherId: 'T5',
        preferenceTeacherIds: <String>['T5', 'T2'],
      ));
      expect(s.currentGroup!.preferenceTeacherIds, <String>['T5', 'T2']);
    });

    test('alternative cannot target the teacher who rejected', () {
      final AppState s = newState();
      as(s, meriem, UserRole.student, () {
        expectFail(s.reapplyWithAlternative(teacherId: 'T3'), 'req.sameAsRejected');
        expectOk(s.reapplyWithAlternative(teacherId: 'T1', preferenceTeacherIds: <String>['T1']));
      });
    });

    test('supervised groups are locked; downloads are simulated', () {
      final AppState s = newState();
      as(s, 'khaled.zitouni@univ-ouargla.dz', UserRole.student, () {
        expectFail(s.addGroupMember('New Person'), 'group.locked');
        expectOk(s.downloadConvocation());
        expectOk(s.downloadFile('G3', 'specification_v1.pdf'));
        expectFail(s.downloadFile('G3', 'missing.pdf'), 'file.notFound');
        expectFail(s.downloadFile('G1', 'x.pdf'), 'supervise.notYours');
      });
      s.loginAsDemoStudent();
      expectFail(s.downloadConvocation(), 'defense.notScheduled');
    });

    test('active phase countdown and preference rank', () {
      final AppState s = newState()..loginAsDemoTeacher();
      expect(s.activePhase!.phase, AppPhase.topicSubmission);
      expect(s.daysLeft(s.activePhase!), 27); // 2026-12-19 → 2027-01-15
      expect(s.preferenceRankOf(s.groupById('G2')!, 'T1'), 1);
      expect(s.preferenceRankOf(s.groupById('G1')!, 'T1'), isNull);
    });
  });

  group('teacher', () {
    test('accept is blocked when full; reject needs a reason', () {
      final AppState s = newState();
      as(s, meriem, UserRole.student, () => s.reapplyWithAlternative(teacherId: 'T1'));
      s.loginAsDemoTeacher(); // T1: 3 / 4
      expectFail(s.rejectIncomingRequest('G4', 'no'), 'review.reasonRequired');
      expectOk(s.acceptIncomingRequest('G2'));
      expect(s.currentTeacher!.currentLoad, 4);
      expect(s.groupById('G2')!.assignedTopicId, 'TP1');
      expectFail(s.acceptIncomingRequest('G4'), 'review.full');
      expectOk(s.rejectIncomingRequest('G4', 'Capacity reached for this year, sorry.'));
      expect(s.groupById('G4')!.requestStatus, RequestStatus.rejected);
    });

    test('profile capacity rules', () {
      final AppState s = newState()..loginAsDemoTeacher();
      expectFail(s.updateTeacherProfile(minCapacity: 5, maxCapacity: 4), 'profile.minAboveMax');
      expectFail(s.updateTeacherProfile(maxCapacity: 2), 'profile.maxBelowLoad');
      expectOk(s.updateTeacherProfile(maxCapacity: 6, keywords: <String>['nlp', ' ']));
      expect(s.currentTeacher!.keywords, <String>['nlp']);
    });

    test('topics go through approval', () {
      final AppState s = newState()..loginAsDemoTeacher();
      expectOk(s.addTopic(title: 'Arabic speech recognition', description: 'End-to-end ASR for Darja', requirements: 'Python'));
      final Topic topic = s.topicsOfTeacher('T1').last;
      expect(topic.status, TopicStatus.pendingApproval);
      s.logout();
      s.loginAsDemoAdmin();
      expectFail(s.rejectTopic(topic.id, 'short'), 'review.reasonRequired');
      expectOk(s.approveTopic(topic.id));
      expect(topic.status, TopicStatus.approved);
    });

    test('notes and progress only for supervised groups', () {
      final AppState s = newState()..loginAsDemoTeacher();
      expectOk(s.addTeacherNote('G3', 'Great progress this week.'));
      expectOk(s.updateGroupProgress('G3', 60));
      expectFail(s.updateGroupProgress('G3', 120), 'supervise.badProgress');
      expectFail(s.addTeacherNote('G1', 'Not mine'), 'supervise.notYours');
    });
  });

  group('allocation', () {
    test('stable marriage follows preferences and quotas', () {
      final AppState s = newState()..loginAsDemoAdmin();
      expectOk(s.runStableMarriageAllocation());
      final AllocationResult r = s.lastAllocation!;
      expect(r.assignments, <String, String>{'G1': 'T2', 'G2': 'T1', 'G4': 'T3', 'G5': 'T4'});
      expect(r.unassignedCount, 0);
      expect(r.satisfactionRate, closeTo(100, 0.01));
    });

    test('competition for the last seat goes to the better-matching group', () {
      final AppState s = newState();
      as(s, meriem, UserRole.student, () => s.reapplyWithAlternative(teacherId: 'T1'));
      s.loginAsDemoAdmin();
      s.runStableMarriageAllocation();
      final Map<String, String> a = s.lastAllocation!.assignments;
      expect(a['G2'], 'T1'); // AI group, ranked T1 first
      expect(a['G4'], 'T3'); // falls back to its next choice
      expect(a.values.where((String t) => t == 'T1').length, 1); // only one seat left
    });

    test('LP and hybrid respect capacities', () {
      final AppState s = newState()..loginAsDemoAdmin();
      for (final ActionResult r in <ActionResult>[
        s.runLpWeightedAllocation(satisfactionWeight: 0.5, balanceWeight: 0.5),
        s.runHybridAllocation(),
      ]) {
        expectOk(r);
        final AllocationResult res = s.lastAllocation!;
        for (final Teacher t in s.teachers) {
          final int added = res.assignments.values.where((String id) => id == t.id).length;
          expect(t.currentLoad + added, lessThanOrEqualTo(t.maxCapacity));
        }
        expect(res.assignedCount + res.unassignedCount, 4);
      }
      expectFail(s.runLpWeightedAllocation(satisfactionWeight: -1), 'alloc.badWeights');
    });

    test('override, approve and export', () {
      final AppState s = newState()..loginAsDemoAdmin();
      s.runStableMarriageAllocation();
      expectFail(s.overrideAllocation('G1', 'T1'), 'req.teacherFull'); // T1's last seat goes to G2
      expectOk(s.overrideAllocation('G1', 'T5'));
      expect(s.lastAllocation!.manualOverrides, <String, String>{'G1': 'T5'});
      expectOk(s.approveFinalAllocation());
      expect(s.groupById('G1')!.assignedTeacherId, 'T5');
      expect(s.groupById('G5')!.requestStatus, RequestStatus.adminAssigned);
      expect(s.teacherById('T1')!.currentLoad, 4);
      expect(s.lastAllocation!.isApproved, isTrue);
      expectFail(s.approveFinalAllocation(), 'alloc.alreadyApproved');
      final String csv = s.exportAllocationCsvSummary()!;
      expect(csv, contains('group_id,group_name'));
      expect(csv, contains('G1,Team Nakhla'));
    });

    test('delegated suggestions rank the best match first', () {
      final AppState s = newState()..loginAsDemoAdmin();
      final List<TeacherSuggestion> list = s.suggestTeachersForDelegated('G5');
      expect(list.length, 3);
      expect(list.first.teacher.id, 'T4');
      expectOk(s.assignDelegatedGroup('G5', 'T4'));
      expect(s.delegatedGroups, isEmpty);
    });
  });

  group('defense', () {
    test('detects room and committee clashes', () {
      final AppState s = newState()..loginAsDemoAdmin();
      final DateTime day = DateTime(2027, 6, 15);
      expectFail(
        s.addDefenseSlot(groupId: 'G6', date: day, time: '09:30', room: 'Amphi A', committee: <String>['T3', 'T5']),
        'defense.roomClash',
      );
      expectFail(
        s.addDefenseSlot(groupId: 'G6', date: day, time: '09:30', room: 'Room 12', committee: <String>['T1', 'T5']),
        'defense.committeeClash',
      );
      expectFail(
        s.addDefenseSlot(groupId: 'G6', date: day, time: '9h', room: 'Room 12', committee: <String>['T3', 'T5']),
        'defense.badTime',
      );
      expectOk(s.addDefenseSlot(groupId: 'G6', date: day, time: '09:30', room: 'Room 12', committee: <String>['T3', 'T5']));
      expect(s.groupById('G6')!.defenseInfo, isNotNull);
      expectFail(
        s.addDefenseSlot(groupId: 'G1', date: day, time: '14:00', room: 'Room 3', committee: <String>['T3', 'T5']),
        'defense.groupNotReady',
      );
    });
  });
}
