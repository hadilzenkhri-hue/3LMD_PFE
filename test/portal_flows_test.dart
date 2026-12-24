import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:smart_pfe/core/app_state.dart';
import 'package:smart_pfe/data/mock_data.dart';
import 'package:smart_pfe/main.dart';
import 'package:smart_pfe/models/models.dart';

/// End-to-end flows of the student and teacher portals (English UI).
void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  late AppState state;

  Future<void> start(
    WidgetTester tester, {
    String? email,
    UserRole role = UserRole.student,
  }) async {
    tester.view.physicalSize = const Size(1400, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    state = AppState(
      locale: const Locale('en'),
      clock: () => DateTime(2026, 12, 19, 10),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const SmartPfeApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (email != null) {
      expect(state.login(email, MockSeed.demoPassword, role).success, isTrue);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamedAndRemoveUntil('/${role.name}', (_) => false);
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final Finder f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    final Finder f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.enterText(f, text);
    await tester.pump();
  }

  Future<void> demo(WidgetTester tester, UserRole role) async {
    await start(tester);
    await tap(tester, 'demo-${role.name}');
  }

  StudentGroup groupOf(String id) => state.groupById(id)!;

  group('student portal', () {
    testWidgets('direct-teacher request from the form', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.student);
      state.withdrawRequest();
      await tap(tester, 'nav-submit');
      await tap(tester, 'mode-directTeacher');
      await tap(tester, 'pick-T2'); // deselect the preselected first choice
      await tap(tester, 'submit-request');

      expect(groupOf('G1').requestStatus, RequestStatus.pending);
      expect(groupOf('G1').requestedTeacherId, 'T5');
      expect(groupOf('G1').preferenceTeacherIds, <String>['T5']);
      expect(
        find.byKey(const ValueKey<String>('section-status')),
        findsOneWidget,
      );
    });

    testWidgets('explore → details → apply opens the prefilled form', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.student);
      state.withdrawRequest();
      await tap(tester, 'nav-explore');
      await type(tester, 'explore-search', 'flutter');
      expect(find.byKey(const Key('topic-details-TP3')), findsOneWidget);
      expect(find.byKey(const Key('topic-details-TP1')), findsNothing);

      await tap(tester, 'topic-details-TP3');
      expect(find.byKey(const Key('topic-dialog')), findsOneWidget);
      await tap(tester, 'apply-topic');
      expect(
        find.byKey(const ValueKey<String>('section-submit')),
        findsOneWidget,
      );

      await tap(tester, 'submit-request');
      expect(groupOf('G1').requestedTopicId, 'TP3');
      expect(groupOf('G1').requestedTeacherId, 'T2');
    });

    testWidgets('withdraw asks for confirmation', (WidgetTester tester) async {
      await demo(tester, UserRole.student);
      await tap(tester, 'nav-status');
      await tap(tester, 'withdraw');
      await tap(tester, 'cancel');
      expect(groupOf('G1').requestStatus, RequestStatus.pending);

      await tap(tester, 'withdraw');
      await tap(tester, 'confirm');
      expect(groupOf('G1').requestStatus, RequestStatus.draft);
      expect(find.byKey(const Key('new-request')), findsOneWidget);
    });

    testWidgets('proposed topic validates fields, then delegates to admin', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.student);
      state.withdrawRequest();
      await tap(tester, 'nav-submit');
      await tap(tester, 'mode-proposedTopic');
      await type(tester, 'field-title', 'abc');
      await tap(tester, 'submit-request');
      expect(
        find.text('The title must have at least 5 characters.'),
        findsOneWidget,
      );
      expect(groupOf('G1').requestStatus, RequestStatus.draft);

      await type(tester, 'field-title', 'Smart attendance with QR codes');
      await type(
        tester,
        'field-desc',
        'Track attendance in lectures using dynamic QR codes.',
      );
      await tap(tester, 'delegate');
      await tap(tester, 'submit-request');
      expect(groupOf('G1').isDelegatedPending, isTrue);
      expect(
        groupOf('G1').proposedTopicTitle,
        'Smart attendance with QR codes',
      );
    });

    testWidgets(
      'rejected group submits an alternative (not the same teacher)',
      (WidgetTester tester) async {
        await start(tester, email: 'meriem.hamdi@univ-ouargla.dz');
        await tap(tester, 'nav-status');
        expect(find.byKey(const Key('rejection-card')), findsOneWidget);

        await tap(tester, 'alternative');
        expect(find.text('Submit an alternative request'), findsWidgets);
        await tap(tester, 'mode-directTeacher');
        await tap(tester, 'pick-T3');
        await tap(tester, 'submit-request');
        expect(
          find.text(
            'Choose a different topic or supervisor than the one that rejected you.',
          ),
          findsOneWidget,
        );

        await tap(tester, 'pick-T3');
        await tap(tester, 'pick-T1');
        await tap(tester, 'submit-request');
        expect(groupOf('G4').requestStatus, RequestStatus.pending);
        expect(groupOf('G4').requestedTeacherId, 'T1');
      },
    );

    testWidgets('workspace upload validates, then adds the file', (
      WidgetTester tester,
    ) async {
      await start(tester, email: 'khaled.zitouni@univ-ouargla.dz');
      await tap(tester, 'nav-workspace');

      await tap(tester, 'upload-file');
      await type(tester, 'upload-name', 'virus.exe');
      await tap(tester, 'confirm-upload');
      expect(find.byKey(const Key('dialog-error')), findsOneWidget);
      expect(groupOf('G3').uploadedFiles.length, 2);

      await type(tester, 'upload-name', 'chapter_1.pdf');
      await type(tester, 'upload-size', '2');
      await tap(tester, 'confirm-upload');
      expect(groupOf('G3').uploadedFiles.length, 3);
      expect(groupOf('G3').uploadedFiles.last.sizeBytes, 2 * 1024 * 1024);
      expect(find.text('chapter_1.pdf'), findsOneWidget);
    });

    testWidgets('defense convocation download is simulated', (
      WidgetTester tester,
    ) async {
      await start(tester, email: 'khaled.zitouni@univ-ouargla.dz');
      await tap(tester, 'nav-defense');
      await tap(tester, 'download-convocation');
      expect(find.byKey(const Key('result-dialog')), findsOneWidget);
      expect(find.textContaining('convocation_G3_2027.pdf'), findsOneWidget);
      await tap(tester, 'close-dialog');
      expect(find.byKey(const Key('result-dialog')), findsNothing);
    });

    testWidgets('workspace is locked without a supervisor', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.student);
      await tap(tester, 'nav-workspace');
      expect(find.byKey(const Key('workspace-locked')), findsOneWidget);
      await tap(tester, 'nav-defense');
      expect(find.byKey(const Key('defense-not-scheduled')), findsOneWidget);
      final FilledButton convocation = tester.widget<FilledButton>(
        find.byKey(const Key('download-convocation')),
      );
      expect(convocation.onPressed, isNull);
    });
  });

  group('teacher portal', () {
    testWidgets('reject needs a reason', (WidgetTester tester) async {
      await demo(tester, UserRole.teacher);
      await tap(tester, 'nav-requests');
      await tap(tester, 'reject-G2');
      await tap(tester, 'confirm-reject');
      expect(
        find.text('Please give a reason (at least 10 characters).'),
        findsOneWidget,
      );
      expect(groupOf('G2').requestStatus, RequestStatus.teacherReview);

      await type(
        tester,
        'reject-reason',
        'Please narrow the dataset to one region first.',
      );
      await tap(tester, 'confirm-reject');
      expect(groupOf('G2').requestStatus, RequestStatus.rejected);
      expect(find.byKey(const Key('request-G2')), findsNothing);
    });

    testWidgets('accept succeeds, then is blocked when full', (
      WidgetTester tester,
    ) async {
      await start(tester);
      state.login(
        'meriem.hamdi@univ-ouargla.dz',
        MockSeed.demoPassword,
        UserRole.student,
      );
      state.reapplyWithAlternative(teacherId: 'T1');
      state.teacherById('T1')!.maxCapacity =
          2; // exercise the full-capacity branch with one valid seat
      state.logout();
      await tap(tester, 'demo-teacher');
      await tap(tester, 'nav-requests');

      await tap(tester, 'accept-G2');
      expect(state.currentTeacher!.currentLoad, 2);
      await tap(tester, 'accept-G4');
      expect(
        find.text('You have reached your maximum capacity (2 groups).'),
        findsWidgets,
      );
      expect(groupOf('G4').requestStatus, RequestStatus.pending);
    });

    testWidgets('details dialog can mark a request under review', (
      WidgetTester tester,
    ) async {
      await start(tester);
      state.login(
        'meriem.hamdi@univ-ouargla.dz',
        MockSeed.demoPassword,
        UserRole.student,
      );
      state.reapplyWithAlternative(teacherId: 'T1');
      state.logout();
      await tap(tester, 'demo-teacher');
      await tap(tester, 'nav-requests');
      await tap(tester, 'details-G4');
      expect(find.byKey(const Key('request-dialog')), findsOneWidget);
      await tap(tester, 'start-review');
      expect(groupOf('G4').requestStatus, RequestStatus.teacherReview);
    });

    testWidgets('profile validates capacity against current load', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.teacher);
      state.currentTeacher!.currentLoad =
          3; // simulate a supervisor with three existing groups
      await tap(tester, 'nav-profile');
      await type(tester, 'profile-max', '2');
      await tap(tester, 'save-profile');
      expect(
        find.text('The maximum cannot be below your current load (3).'),
        findsOneWidget,
      );
      expect(state.currentTeacher!.maxCapacity, 4);

      await type(tester, 'profile-max', '6');
      await type(tester, 'profile-keywords', 'nlp, arabic, llm');
      await tap(tester, 'save-profile');
      expect(state.currentTeacher!.maxCapacity, 6);
      expect(state.currentTeacher!.keywords, <String>['nlp', 'arabic', 'llm']);
    });

    testWidgets('add, edit and close topics', (WidgetTester tester) async {
      await demo(tester, UserRole.teacher);
      await tap(tester, 'nav-topics');
      final int before = state.topicsOfTeacher('T1').length;

      await tap(tester, 'add-topic');
      await type(tester, 'topic-title', 'Arabic speech recognition');
      await type(tester, 'topic-desc', 'End-to-end ASR for Algerian Darja.');
      await tap(tester, 'save-topic');
      expect(state.topicsOfTeacher('T1').length, before + 1);
      expect(
        state.topicsOfTeacher('T1').last.status,
        TopicStatus.pendingApproval,
      );

      await tap(tester, 'edit-topic-TP1');
      await type(tester, 'topic-title', 'Sentiment analysis of Darja tweets');
      await tap(tester, 'save-topic');
      expect(
        state.topicById('TP1')!.title,
        'Sentiment analysis of Darja tweets',
      );
      expect(state.topicById('TP1')!.status, TopicStatus.pendingApproval);

      await tap(tester, 'close-topic-TP1');
      await tap(tester, 'confirm');
      expect(state.topicById('TP1')!.status, TopicStatus.closed);
    });

    testWidgets('supervision: note, progress and file download', (
      WidgetTester tester,
    ) async {
      await demo(tester, UserRole.teacher);
      await tap(tester, 'nav-supervision');

      await type(
        tester,
        'note-field',
        'Add unit tests before the next meeting.',
      );
      await tap(tester, 'add-note');
      expect(
        groupOf('G3').teacherNotes.last,
        'Add unit tests before the next meeting.',
      );

      await tester.drag(
        find.byKey(const Key('progress-slider')),
        const Offset(2000, 0),
      );
      await tester.pumpAndSettle();
      await tap(tester, 'update-progress');
      expect(groupOf('G3').progressPercent, 100);

      await tap(tester, 'download-specification_v1.pdf');
      expect(find.byKey(const Key('result-dialog')), findsOneWidget);
    });
  });
}
