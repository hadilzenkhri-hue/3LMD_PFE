// ignore_for_file: curly_braces_in_flow_control_structures

import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../models/models.dart';
import 'allocation/allocation_engine.dart';
import 'l10n/localized_text.dart';

typedef Args = Map<String, String>;

/// A teacher suggested by the system for a delegated group.
class TeacherSuggestion {
  const TeacherSuggestion({
    required this.teacher,
    required this.score,
    required this.reasons,
  });

  final Teacher teacher;

  /// 0–100.
  final int score;
  final List<LocalizedText> reasons;
}

/// Central application state: UI preferences, session, mock data and all
/// business rules. Every action mutates the data, calls [notifyListeners]
/// and returns an [ActionResult] whose message the UI can show.
class AppState extends ChangeNotifier {
  AppState({
    this._locale = const Locale('ar'),
    this._themeMode = ThemeMode.light,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final MockSeed seed = MockSeed.build();
    _groups.addAll(seed.groups);
    _teachers.addAll(seed.teachers);
    _topics.addAll(seed.topics);
    _defenseSlots.addAll(seed.defenseSlots);
    _phases.addAll(seed.phases);
    _notifications.addAll(seed.notifications);
    _accounts.addAll(seed.accounts);
    _syncTeacherLoads();
  }

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
  ];
  static const Set<String> allowedFileExtensions = <String>{
    'pdf',
    'docx',
    'pptx',
    'zip',
  };
  static const int maxFileBytes = 20 * 1024 * 1024;

  final DateTime Function() _clock;
  int _seq = 100;
  String _nextId(String prefix) => '$prefix${_seq++}';

  // ---------------------------------------------------------------------------
  // UI preferences
  // ---------------------------------------------------------------------------

  Locale _locale;
  ThemeMode _themeMode;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get isArabic => _locale.languageCode == 'ar';
  bool get isDark => _themeMode == ThemeMode.dark;

  void setLocale(Locale locale) {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
  }

  void toggleLocale() =>
      setLocale(isArabic ? const Locale('en') : const Locale('ar'));

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() => setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);

  // ---------------------------------------------------------------------------
  // Data (read-only views)
  // ---------------------------------------------------------------------------

  final List<StudentGroup> _groups = <StudentGroup>[];
  final List<Teacher> _teachers = <Teacher>[];
  final List<Topic> _topics = <Topic>[];
  final List<DefenseSlot> _defenseSlots = <DefenseSlot>[];
  final List<PhaseConfig> _phases = <PhaseConfig>[];
  final List<NotificationItem> _notifications = <NotificationItem>[];
  final List<DemoAccount> _accounts = <DemoAccount>[];
  final Map<AllocationMethod, AllocationResult> _allocationBenchmarks =
      <AllocationMethod, AllocationResult>{};
  AllocationResult? _lastAllocation;

  List<StudentGroup> get groups => UnmodifiableListView<StudentGroup>(_groups);
  List<Teacher> get teachers => UnmodifiableListView<Teacher>(_teachers);
  List<Topic> get topics => UnmodifiableListView<Topic>(_topics);
  List<DefenseSlot> get defenseSlots =>
      UnmodifiableListView<DefenseSlot>(_defenseSlots);
  List<PhaseConfig> get phases => UnmodifiableListView<PhaseConfig>(_phases);
  List<DemoAccount> get accounts =>
      UnmodifiableListView<DemoAccount>(_accounts);
  AllocationResult? get lastAllocation => _lastAllocation;
  Map<AllocationMethod, AllocationResult> get allocationBenchmarks =>
      UnmodifiableMapView<AllocationMethod, AllocationResult>(
        _allocationBenchmarks,
      );

  StudentGroup? groupById(String? id) =>
      _groups.where((StudentGroup g) => g.id == id).firstOrNull;
  Teacher? teacherById(String? id) =>
      _teachers.where((Teacher t) => t.id == id).firstOrNull;
  Topic? topicById(String? id) =>
      _topics.where((Topic t) => t.id == id).firstOrNull;
  PhaseConfig phase(AppPhase p) =>
      _phases.firstWhere((PhaseConfig c) => c.phase == p);
  bool isPhaseOpen(AppPhase p) => phase(p).isOpen;

  DateTime get now => _clock();

  /// Known specialties (for dropdowns).
  List<String> get specialties => <String>{
    ...MockSeed.specialties,
    for (final Teacher t in _teachers) t.specialty,
    for (final Topic t in _topics) t.specialty,
  }.toList()..sort();

  /// First open phase whose deadline has not passed, if any.
  PhaseConfig? get activePhase {
    final DateTime today = now;
    return _phases
        .where((PhaseConfig p) => p.isOpen && !p.deadline.isBefore(today))
        .firstOrNull;
  }

  /// Whole days left until [p]'s deadline (0 on the last day).
  int daysLeft(PhaseConfig p) {
    final DateTime n = now;
    return DateTime(
      p.deadline.year,
      p.deadline.month,
      p.deadline.day,
    ).difference(DateTime(n.year, n.month, n.day)).inDays;
  }

  List<Topic> get approvedTopics =>
      _topics.where((Topic t) => t.status == TopicStatus.approved).toList();
  List<Topic> get pendingTopics => _topics
      .where((Topic t) => t.status == TopicStatus.pendingApproval)
      .toList();
  List<StudentGroup> get delegatedGroups =>
      _groups.where((StudentGroup g) => g.isDelegatedPending).toList();

  /// Groups the allocation engine may assign: submitted, without a supervisor.
  /// Requests that are currently eligible for the allocation engine. Rejected
  /// and draft requests are deliberately excluded until they are resubmitted.
  List<StudentGroup> get allocationCandidates => _groups
      .where((StudentGroup g) => !g.hasSupervisor && g.requestStatus.isActive)
      .toList();

  /// All groups that do not currently have a supervisor, including rejected
  /// and draft groups which are not yet eligible for automated allocation.
  List<StudentGroup> get unassignedGroups =>
      _groups.where((StudentGroup g) => !g.hasSupervisor).toList();

  int supervisedGroupCount(String teacherId) => _groups
      .where((StudentGroup g) => g.assignedTeacherId == teacherId)
      .length;

  /// Keep the stored teacher capacity synchronized with actual assignments.
  /// This is called after loading seed data and after every assignment change.
  void _syncTeacherLoads() {
    for (final Teacher teacher in _teachers) {
      teacher.currentLoad = supervisedGroupCount(teacher.id);
    }
  }

  List<Topic> topicsOfTeacher(String teacherId) =>
      _topics.where((Topic t) => t.teacherId == teacherId).toList();
  List<StudentGroup> groupsSupervisedBy(String teacherId) => _groups
      .where((StudentGroup g) => g.assignedTeacherId == teacherId)
      .toList();
  List<StudentGroup> incomingRequestsFor(String teacherId) => _groups
      .where(
        (StudentGroup g) =>
            g.requestedTeacherId == teacherId && g.requestStatus.isActive,
      )
      .toList();

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  UserRole? _role;
  String? _userId;

  UserRole? get currentRole => _role;
  String? get currentUserId => _userId;
  bool get isLoggedIn => _role != null;
  StudentGroup? get currentGroup =>
      _role == UserRole.student ? groupById(_userId) : null;
  Teacher? get currentTeacher =>
      _role == UserRole.teacher ? teacherById(_userId) : null;

  /// Null for the admin (the UI shows a translated label).
  String? get currentDisplayName =>
      currentGroup?.leaderName ?? currentTeacher?.name;

  ActionResult login(String email, String password, UserRole role) {
    final String e = email.trim().toLowerCase();
    if (e.isEmpty || password.isEmpty) return ActionResult.fail('auth.missing');
    final DemoAccount? account = _accounts
        .where((DemoAccount a) => a.email == e)
        .firstOrNull;
    if (account == null || account.password != password)
      return ActionResult.fail('auth.invalid');
    if (account.role != role) {
      return ActionResult.fail('auth.wrongRole', <String, String>{
        'role': '@role.${account.role.name}',
      });
    }
    return _startSession(account);
  }

  ActionResult loginAsDemoStudent() =>
      login(MockSeed.demoStudentEmail, MockSeed.demoPassword, UserRole.student);
  ActionResult loginAsDemoTeacher() =>
      login(MockSeed.demoTeacherEmail, MockSeed.demoPassword, UserRole.teacher);
  ActionResult loginAsDemoAdmin() =>
      login(MockSeed.demoAdminEmail, MockSeed.demoPassword, UserRole.admin);

  ActionResult _startSession(DemoAccount account) {
    _role = account.role;
    _userId = account.linkedId;
    notifyListeners();
    return ActionResult.ok('auth.welcome', <String, String>{
      'name': currentDisplayName ?? '@role.admin',
    });
  }

  ActionResult logout() {
    _role = null;
    _userId = null;
    notifyListeners();
    return ActionResult.ok('auth.loggedOut');
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  List<NotificationItem> get visibleNotifications {
    if (_role == null) return const <NotificationItem>[];
    final List<NotificationItem> list =
        _notifications
            .where(
              (NotificationItem n) =>
                  n.roleTarget == _role &&
                  (n.targetId == null || n.targetId == _userId),
            )
            .toList()
          ..sort(
            (NotificationItem a, NotificationItem b) =>
                b.timestamp.compareTo(a.timestamp),
          );
    return list;
  }

  int get unreadCount =>
      visibleNotifications.where((NotificationItem n) => !n.isRead).length;

  void markNotificationRead(String id) {
    final NotificationItem? n = _notifications
        .where((NotificationItem n) => n.id == id)
        .firstOrNull;
    if (n == null || n.isRead) return;
    n.isRead = true;
    notifyListeners();
  }

  ActionResult markAllNotificationsRead() {
    for (final NotificationItem n in visibleNotifications) {
      n.isRead = true;
    }
    return _done('notif.allRead');
  }

  void _notify(
    UserRole role,
    String? targetId,
    String key, [
    Args args = const <String, String>{},
  ]) {
    _notifications.add(
      NotificationItem(
        id: _nextId('N'),
        title: LocalizedText('notif.$key.title', args),
        message: LocalizedText('notif.$key.body', args),
        timestamp: _clock(),
        roleTarget: role,
        targetId: targetId,
      ),
    );
  }

  ActionResult _done(String key, [Args args = const <String, String>{}]) {
    notifyListeners();
    return ActionResult.ok(key, args);
  }

  // ---------------------------------------------------------------------------
  // Student actions
  // ---------------------------------------------------------------------------

  /// Submits a request. Preference lists, when given, replace the group's
  /// ordered preferences (validated before anything changes).
  ActionResult submitNewRequest({
    required RequestType type,
    String? topicId,
    String? teacherId,
    String? proposedTitle,
    String? proposedDesc,
    String? proposedRequirements,
    bool delegateToAdmin = false,
    List<String>? preferenceTopicIds,
    List<String>? preferenceTeacherIds,
  }) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (!isPhaseOpen(AppPhase.studentRequests))
      return ActionResult.fail('phase.closed');
    if (g.hasSupervisor) return ActionResult.fail('req.alreadyAssigned');
    if (g.requestStatus.isActive) return ActionResult.fail('req.alreadyActive');
    final ActionResult? prefsError = _preferencesError(
      preferenceTopicIds ?? g.preferenceTopicIds,
      preferenceTeacherIds ?? g.preferenceTeacherIds,
    );
    if (prefsError != null) return prefsError;

    String? targetTeacher;
    String? targetTopic;
    switch (type) {
      case RequestType.existingTopic:
        final Topic? topic = topicById(topicId);
        if (topic == null) return ActionResult.fail('req.topicRequired');
        if (!topic.isAvailable)
          return ActionResult.fail('req.topicUnavailable');
        if (topic.specialty != g.specialty)
          return ActionResult.fail('req.specialtyMismatch');
        if (g.members.length > topic.maxStudents) {
          return ActionResult.fail('req.groupTooLarge', <String, String>{
            'max': '${topic.maxStudents}',
          });
        }
        final Teacher? owner = teacherById(topic.teacherId);
        if (owner == null) return ActionResult.fail('req.teacherRequired');
        if (owner.isFull)
          return ActionResult.fail('req.teacherFull', <String, String>{
            'teacher': owner.name,
          });
        targetTopic = topic.id;
        targetTeacher = owner.id;
      case RequestType.directTeacher:
        final Teacher? t = teacherById(teacherId);
        if (t == null) return ActionResult.fail('req.teacherRequired');
        if (t.isFull)
          return ActionResult.fail('req.teacherFull', <String, String>{
            'teacher': t.name,
          });
        targetTeacher = t.id;
      case RequestType.proposedTopic:
        final String title = proposedTitle?.trim() ?? '';
        final String desc = proposedDesc?.trim() ?? '';
        if (title.length < 5) return ActionResult.fail('req.titleTooShort');
        if (desc.length < 10) return ActionResult.fail('req.descTooShort');
        if (!delegateToAdmin) {
          final Teacher? t = teacherById(teacherId);
          if (t == null) return ActionResult.fail('req.teacherOrDelegate');
          if (t.isFull)
            return ActionResult.fail('req.teacherFull', <String, String>{
              'teacher': t.name,
            });
          targetTeacher = t.id;
        }
        g.proposedTopicTitle = title;
        g.proposedTopicDesc = desc;
        g.proposedTopicRequirements = proposedRequirements?.trim();
    }

    if (preferenceTopicIds != null)
      g.preferenceTopicIds = List<String>.of(preferenceTopicIds);
    if (preferenceTeacherIds != null)
      g.preferenceTeacherIds = List<String>.of(preferenceTeacherIds);
    g
      ..requestType = type
      ..requestedTopicId = targetTopic
      ..requestedTeacherId = targetTeacher
      ..delegateTeacherToAdmin =
          type == RequestType.proposedTopic && delegateToAdmin
      ..requestStatus = RequestStatus.pending
      ..rejectionReason = null
      ..submittedAt = _clock();

    if (targetTeacher != null) {
      _notify(UserRole.teacher, targetTeacher, 'newRequest', <String, String>{
        'group': g.groupName,
      });
      return _done('req.submitted', <String, String>{
        'teacher': teacherById(targetTeacher)!.name,
      });
    }
    _notify(UserRole.admin, null, 'delegated', <String, String>{
      'group': g.groupName,
    });
    return _done('req.submittedToAdmin');
  }

  ActionResult withdrawRequest() {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (!g.requestStatus.isActive)
      return ActionResult.fail('req.nothingToWithdraw');
    final String? teacher = g.requestedTeacherId;
    g
      ..requestStatus = RequestStatus.draft
      ..requestedTeacherId = null
      ..requestedTopicId = null
      ..delegateTeacherToAdmin = false;
    if (teacher != null) {
      _notify(UserRole.teacher, teacher, 'withdrawn', <String, String>{
        'group': g.groupName,
      });
    }
    return _done('req.withdrawn');
  }

  /// After a rejection: target another topic or teacher; with neither, the
  /// existing proposal is delegated to the administration.
  ActionResult reapplyWithAlternative({
    String? topicId,
    String? teacherId,
    List<String>? preferenceTopicIds,
    List<String>? preferenceTeacherIds,
  }) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (g.requestStatus != RequestStatus.rejected)
      return ActionResult.fail('req.notRejected');
    final String? rejectedBy = g.requestedTeacherId;
    if (topicId != null) {
      if (topicId == g.requestedTopicId)
        return ActionResult.fail('req.sameAsRejected');
      return submitNewRequest(
        type: RequestType.existingTopic,
        topicId: topicId,
        preferenceTopicIds: preferenceTopicIds,
        preferenceTeacherIds: preferenceTeacherIds,
      );
    }
    if (teacherId != null) {
      if (teacherId == rejectedBy)
        return ActionResult.fail('req.sameAsRejected');
      return g.proposedTopicTitle != null
          ? submitNewRequest(
              type: RequestType.proposedTopic,
              teacherId: teacherId,
              proposedTitle: g.proposedTopicTitle,
              proposedDesc: g.proposedTopicDesc,
              proposedRequirements: g.proposedTopicRequirements,
              preferenceTopicIds: preferenceTopicIds,
              preferenceTeacherIds: preferenceTeacherIds,
            )
          : submitNewRequest(
              type: RequestType.directTeacher,
              teacherId: teacherId,
              preferenceTopicIds: preferenceTopicIds,
              preferenceTeacherIds: preferenceTeacherIds,
            );
    }
    if (g.proposedTopicTitle == null)
      return ActionResult.fail('req.alternativeRequired');
    return submitNewRequest(
      type: RequestType.proposedTopic,
      proposedTitle: g.proposedTopicTitle,
      proposedDesc: g.proposedTopicDesc,
      delegateToAdmin: true,
    );
  }

  static final RegExp studentIdPattern = RegExp(r'^\d{12}$');

  /// Edits group name, leader name and leader student ID.
  ActionResult updateGroupInfo({
    required String groupName,
    required String leaderName,
    required String studentId,
  }) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (g.hasSupervisor) return ActionResult.fail('group.locked');
    final String name = groupName.trim();
    final String leader = leaderName.trim();
    final String sid = studentId.trim();
    if (name.length < 3) return ActionResult.fail('group.groupNameRequired');
    if (leader.length < 3) return ActionResult.fail('group.nameRequired');
    if (!studentIdPattern.hasMatch(sid))
      return ActionResult.fail('group.badStudentId');
    final bool clash = g.members.any(
      (String m) =>
          m != g.leaderName && m.toLowerCase() == leader.toLowerCase(),
    );
    if (clash) return ActionResult.fail('group.duplicate');
    final int i = g.members.indexOf(g.leaderName);
    if (i >= 0) {
      g.members[i] = leader;
    } else {
      g.members.insert(0, leader);
    }
    g
      ..groupName = name
      ..leaderName = leader
      ..studentId = sid;
    return _done('group.infoSaved');
  }

  ActionResult addGroupMember(String name) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (g.hasSupervisor) return ActionResult.fail('group.locked');
    final String n = name.trim();
    if (n.length < 3) return ActionResult.fail('group.nameRequired');
    if (g.members.length >= StudentGroup.maxMembers) {
      return ActionResult.fail('group.full', <String, String>{
        'max': '${StudentGroup.maxMembers}',
      });
    }
    if (g.members.any((String m) => m.toLowerCase() == n.toLowerCase())) {
      return ActionResult.fail('group.duplicate');
    }
    g.members.add(n);
    return _done('group.added', <String, String>{'name': n});
  }

  ActionResult removeGroupMember(String name) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (g.hasSupervisor) return ActionResult.fail('group.locked');
    if (name == g.leaderName)
      return ActionResult.fail('group.cannotRemoveLeader');
    if (!g.members.remove(name)) return ActionResult.fail('group.notMember');
    return _done('group.removed', <String, String>{'name': name});
  }

  ActionResult updatePreferences({
    required List<String> topicIds,
    required List<String> teacherIds,
  }) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (g.hasSupervisor) return ActionResult.fail('req.alreadyAssigned');
    final ActionResult? error = _preferencesError(topicIds, teacherIds);
    if (error != null) return error;
    g
      ..preferenceTopicIds = List<String>.of(topicIds)
      ..preferenceTeacherIds = List<String>.of(teacherIds);
    return _done('prefs.saved');
  }

  ActionResult? _preferencesError(
    List<String> topicIds,
    List<String> teacherIds,
  ) {
    if (topicIds.length > StudentGroup.maxPreferences ||
        teacherIds.length > StudentGroup.maxPreferences) {
      return ActionResult.fail('prefs.tooMany', <String, String>{
        'max': '${StudentGroup.maxPreferences}',
      });
    }
    if (topicIds.toSet().length != topicIds.length ||
        teacherIds.toSet().length != teacherIds.length) {
      return ActionResult.fail('prefs.duplicates');
    }
    if (topicIds.any(
      (String id) => topicById(id)?.status != TopicStatus.approved,
    )) {
      return ActionResult.fail('prefs.invalidTopic');
    }
    if (teacherIds.any((String id) => teacherById(id) == null)) {
      return ActionResult.fail('prefs.invalidTeacher');
    }
    return null;
  }

  /// 1-based rank of [teacherId] in the group's wishes (teacher list first,
  /// then topics), or null when not ranked.
  int? preferenceRankOf(StudentGroup g, String teacherId) {
    final int direct = g.preferenceTeacherIds.indexOf(teacherId);
    if (direct >= 0) return direct + 1;
    final int viaTopic = g.preferenceTopicIds.indexWhere(
      (String id) => topicById(id)?.teacherId == teacherId,
    );
    return viaTopic >= 0 ? viaTopic + 1 : null;
  }

  /// Simulated download of a deliverable (own group or supervised group).
  ActionResult downloadFile(String groupId, String fileName) {
    final StudentGroup? g = groupById(groupId);
    final bool allowed =
        g != null &&
        ((_role == UserRole.student && _userId == g.id) ||
            (_role == UserRole.teacher && g.assignedTeacherId == _userId) ||
            _isAdmin);
    if (!allowed) return ActionResult.fail('supervise.notYours');
    if (!g.uploadedFiles.any((UploadedFile f) => f.name == fileName))
      return ActionResult.fail('file.notFound');
    return ActionResult.ok('file.downloadReady', <String, String>{
      'file': fileName,
    });
  }

  /// Simulated generation of the defense convocation PDF.
  ActionResult downloadConvocation() {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    final DefenseSlot? d = g.defenseInfo;
    if (d == null) return ActionResult.fail('defense.notScheduled');
    return ActionResult.ok('defense.convocationReady', <String, String>{
      'file': 'convocation_${g.id}_${d.date.year}.pdf',
    });
  }

  ActionResult uploadMockFile(String fileName, int sizeBytes) {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    if (!g.hasSupervisor) return ActionResult.fail('file.noSupervisor');
    final String name = fileName.trim();
    final int dot = name.lastIndexOf('.');
    final String ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
    if (dot <= 0 || !allowedFileExtensions.contains(ext)) {
      return ActionResult.fail('file.badType', <String, String>{
        'types': allowedFileExtensions.join(', '),
      });
    }
    if (sizeBytes <= 0 || sizeBytes > maxFileBytes)
      return ActionResult.fail('file.tooLarge');
    g.uploadedFiles.add(
      UploadedFile(name: name, sizeBytes: sizeBytes, date: _clock()),
    );
    _notify(
      UserRole.teacher,
      g.assignedTeacherId,
      'fileUploaded',
      <String, String>{'group': g.groupName, 'file': name},
    );
    return _done('file.uploaded', <String, String>{'file': name});
  }

  ActionResult refreshStatus() {
    final StudentGroup? g = currentGroup;
    if (g == null) return ActionResult.fail('auth.notStudent');
    notifyListeners();
    return ActionResult.ok('req.statusIs', <String, String>{
      'status': '@status.${g.requestStatus.name}',
    });
  }

  // ---------------------------------------------------------------------------
  // Teacher actions
  // ---------------------------------------------------------------------------

  ActionResult updateTeacherProfile({
    String? name,
    String? rank,
    String? specialty,
    List<String>? keywords,
    String? bio,
    int? minCapacity,
    int? maxCapacity,
  }) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    final int min = minCapacity ?? t.minCapacity;
    final int max = maxCapacity ?? t.maxCapacity;
    if (min < 0 || max < 1) return ActionResult.fail('profile.invalidCapacity');
    if (min > max) return ActionResult.fail('profile.minAboveMax');
    if (max < t.currentLoad) {
      return ActionResult.fail('profile.maxBelowLoad', <String, String>{
        'load': '${t.currentLoad}',
      });
    }
    if (name != null && name.trim().length < 3)
      return ActionResult.fail('profile.nameRequired');
    t
      ..name = name?.trim() ?? t.name
      ..rank = rank?.trim() ?? t.rank
      ..specialty = specialty ?? t.specialty
      ..keywords =
          keywords
              ?.map((String k) => k.trim())
              .where((String k) => k.isNotEmpty)
              .toList() ??
          t.keywords
      ..bio = bio?.trim() ?? t.bio
      ..minCapacity = min
      ..maxCapacity = max;
    return _done('profile.saved');
  }

  ActionResult addTopic({
    required String title,
    required String description,
    required String requirements,
    String? specialty,
    int maxStudents = 3,
  }) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    if (!isPhaseOpen(AppPhase.topicSubmission))
      return ActionResult.fail('phase.closed');
    final ActionResult? invalid = _validateTopic(
      title,
      description,
      maxStudents,
    );
    if (invalid != null) return invalid;
    final Topic topic = Topic(
      id: _nextId('TP'),
      title: title.trim(),
      description: description.trim(),
      requirements: requirements.trim(),
      specialty: specialty ?? t.specialty,
      teacherId: t.id,
      maxStudents: maxStudents,
    );
    _topics.add(topic);
    _notify(UserRole.admin, null, 'topicSubmitted', <String, String>{
      'teacher': t.name,
      'topic': topic.title,
    });
    return _done('topic.added');
  }

  ActionResult? _validateTopic(
    String title,
    String description,
    int maxStudents,
  ) {
    if (title.trim().length < 5) return ActionResult.fail('req.titleTooShort');
    if (description.trim().length < 10)
      return ActionResult.fail('req.descTooShort');
    if (maxStudents < 1 || maxStudents > StudentGroup.maxMembers) {
      return ActionResult.fail('topic.badMaxStudents', <String, String>{
        'max': '${StudentGroup.maxMembers}',
      });
    }
    return null;
  }

  /// Editing an approved or rejected topic sends it back for approval.
  ActionResult updateTopic(
    String topicId, {
    String? title,
    String? description,
    String? requirements,
    String? specialty,
    int? maxStudents,
  }) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    final Topic? topic = topicById(topicId);
    if (topic == null || topic.teacherId != t.id)
      return ActionResult.fail('topic.notOwner');
    if (topic.status == TopicStatus.closed)
      return ActionResult.fail('topic.closed');
    if (topic.assignedGroupId != null)
      return ActionResult.fail('topic.alreadyAssigned');
    final ActionResult? invalid = _validateTopic(
      title ?? topic.title,
      description ?? topic.description,
      maxStudents ?? topic.maxStudents,
    );
    if (invalid != null) return invalid;
    topic
      ..title = title?.trim() ?? topic.title
      ..description = description?.trim() ?? topic.description
      ..requirements = requirements?.trim() ?? topic.requirements
      ..specialty = specialty ?? topic.specialty
      ..maxStudents = maxStudents ?? topic.maxStudents
      ..status = TopicStatus.pendingApproval
      ..rejectionReason = null
      ..adminNote = null;
    _notify(UserRole.admin, null, 'topicSubmitted', <String, String>{
      'teacher': t.name,
      'topic': topic.title,
    });
    return _done('topic.updated');
  }

  ActionResult closeTopic(String topicId) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    final Topic? topic = topicById(topicId);
    if (topic == null || topic.teacherId != t.id)
      return ActionResult.fail('topic.notOwner');
    if (topic.status == TopicStatus.closed)
      return ActionResult.fail('topic.closed');
    topic.status = TopicStatus.closed;
    return _done('topic.closedOk');
  }

  StudentGroup? _incoming(String groupId) {
    final StudentGroup? g = groupById(groupId);
    final Teacher? t = currentTeacher;
    if (g == null || t == null) return null;
    if (g.requestedTeacherId != t.id || !g.requestStatus.isActive) return null;
    return g;
  }

  /// Marks an incoming request as being reviewed.
  ActionResult startReview(String groupId) {
    final StudentGroup? g = _incoming(groupId);
    if (g == null) return ActionResult.fail('review.notFound');
    g.requestStatus = RequestStatus.teacherReview;
    return _done('review.started');
  }

  ActionResult acceptIncomingRequest(String groupId) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    if (!isPhaseOpen(AppPhase.teacherReview))
      return ActionResult.fail('phase.closed');
    final StudentGroup? g = _incoming(groupId);
    if (g == null) return ActionResult.fail('review.notFound');
    if (t.isFull) {
      return ActionResult.fail('review.full', <String, String>{
        'max': '${t.maxCapacity}',
      });
    }
    final Topic? topic = topicById(g.requestedTopicId);
    if (topic != null && !topic.isAvailable)
      return ActionResult.fail('req.topicUnavailable');

    g
      ..requestStatus = RequestStatus.approved
      ..assignedTeacherId = t.id
      ..assignedTopicId = topic?.id
      ..rejectionReason = null;
    topic?.assignedGroupId = g.id;
    _syncTeacherLoads();
    _notify(UserRole.student, g.id, 'accepted', <String, String>{
      'teacher': t.name,
    });
    return _done('review.accepted', <String, String>{'group': g.groupName});
  }

  ActionResult rejectIncomingRequest(String groupId, String reason) {
    final Teacher? t = currentTeacher;
    if (t == null) return ActionResult.fail('auth.notTeacher');
    if (!isPhaseOpen(AppPhase.teacherReview))
      return ActionResult.fail('phase.closed');
    final StudentGroup? g = _incoming(groupId);
    if (g == null) return ActionResult.fail('review.notFound');
    final String r = reason.trim();
    if (r.length < 10) return ActionResult.fail('review.reasonRequired');
    g
      ..requestStatus = RequestStatus.rejected
      ..rejectionReason = r;
    _notify(UserRole.student, g.id, 'rejected', <String, String>{
      'teacher': t.name,
    });
    return _done('review.rejected', <String, String>{'group': g.groupName});
  }

  StudentGroup? _supervised(String groupId) {
    final StudentGroup? g = groupById(groupId);
    final Teacher? t = currentTeacher;
    if (g == null || t == null || g.assignedTeacherId != t.id) return null;
    return g;
  }

  ActionResult addTeacherNote(String groupId, String note) {
    final StudentGroup? g = _supervised(groupId);
    if (g == null) return ActionResult.fail('supervise.notYours');
    final String n = note.trim();
    if (n.isEmpty) return ActionResult.fail('supervise.noteRequired');
    g.teacherNotes.add(n);
    _notify(UserRole.student, g.id, 'note', <String, String>{
      'teacher': currentTeacher!.name,
    });
    return _done('supervise.noteAdded');
  }

  ActionResult updateGroupProgress(String groupId, int percent) {
    final StudentGroup? g = _supervised(groupId);
    if (g == null) return ActionResult.fail('supervise.notYours');
    if (percent < 0 || percent > 100)
      return ActionResult.fail('supervise.badProgress');
    g.progressPercent = percent;
    return _done('supervise.progressSaved', <String, String>{
      'percent': '$percent',
    });
  }

  // ---------------------------------------------------------------------------
  // Admin actions
  // ---------------------------------------------------------------------------

  bool get _isAdmin => _role == UserRole.admin;

  /// Deadlines must follow the phase order.
  ActionResult updateDeadlines(Map<AppPhase, DateTime> deadlines) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final List<DateTime> merged = <DateTime>[
      for (final PhaseConfig c in _phases) deadlines[c.phase] ?? c.deadline,
    ];
    for (int i = 1; i < merged.length; i++) {
      if (!merged[i].isAfter(merged[i - 1]))
        return ActionResult.fail('phase.badOrder');
    }
    for (int i = 0; i < _phases.length; i++) {
      _phases[i].deadline = merged[i];
    }
    return _done('phase.deadlinesSaved');
  }

  ActionResult togglePhase(AppPhase p) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final PhaseConfig c = phase(p)..isOpen = !phase(p).isOpen;
    if (c.isOpen && (p == AppPhase.studentRequests || p == AppPhase.defense)) {
      _notify(UserRole.student, null, 'phaseOpened', <String, String>{
        'phase': '@phase.${p.name}',
      });
    }
    return _done(c.isOpen ? 'phase.opened' : 'phase.closedOk', <String, String>{
      'phase': '@phase.${p.name}',
    });
  }

  Topic? _pendingTopic(String topicId) {
    final Topic? t = topicById(topicId);
    return t != null && t.status == TopicStatus.pendingApproval ? t : null;
  }

  ActionResult approveTopic(String topicId) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final Topic? topic = _pendingTopic(topicId);
    if (topic == null) return ActionResult.fail('topic.notPending');
    topic
      ..status = TopicStatus.approved
      ..adminNote = null
      ..rejectionReason = null;
    _notify(
      UserRole.teacher,
      topic.teacherId,
      'topicApproved',
      <String, String>{'topic': topic.title},
    );
    return _done('topic.approved');
  }

  ActionResult rejectTopic(String topicId, String reason) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final Topic? topic = _pendingTopic(topicId);
    if (topic == null) return ActionResult.fail('topic.notPending');
    final String r = reason.trim();
    if (r.length < 10) return ActionResult.fail('review.reasonRequired');
    topic
      ..status = TopicStatus.rejected
      ..rejectionReason = r;
    _notify(
      UserRole.teacher,
      topic.teacherId,
      'topicRejected',
      <String, String>{'topic': topic.title},
    );
    return _done('topic.rejected');
  }

  /// Keeps the topic pending and asks the owner for changes.
  ActionResult requestTopicModification(String topicId, String note) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final Topic? topic = _pendingTopic(topicId);
    if (topic == null) return ActionResult.fail('topic.notPending');
    final String n = note.trim();
    if (n.length < 10) return ActionResult.fail('review.reasonRequired');
    topic.adminNote = n;
    _notify(
      UserRole.teacher,
      topic.teacherId,
      'topicModification',
      <String, String>{'topic': topic.title},
    );
    return _done('topic.modificationRequested');
  }

  /// Top 3 teachers for a delegated group: specialty (50), keywords (up to 30)
  /// and free capacity (up to 20). Full teachers are excluded.
  List<TeacherSuggestion> suggestTeachersForDelegated(String groupId) {
    final StudentGroup? g = groupById(groupId);
    if (g == null) return const <TeacherSuggestion>[];
    final AllocationEngine engine = _engine(<StudentGroup>[g]);
    final List<TeacherSuggestion> list = <TeacherSuggestion>[];
    for (final Teacher t in _teachers.where((Teacher t) => !t.isFull)) {
      final bool sameSpecialty = t.specialty == g.specialty;
      final int hits = engine.keywordHits(t, g);
      final double free = t.remainingCapacity / t.maxCapacity;
      final int score =
          ((sameSpecialty ? 50 : 0) + (hits * 15).clamp(0, 30) + free * 20)
              .round();
      list.add(
        TeacherSuggestion(
          teacher: t,
          score: score,
          reasons: <LocalizedText>[
            LocalizedText(
              sameSpecialty
                  ? 'suggest.sameSpecialty'
                  : 'suggest.otherSpecialty',
            ),
            if (hits > 0)
              LocalizedText('suggest.keywords', <String, String>{
                'count': '$hits',
              }),
            LocalizedText('suggest.seats', <String, String>{
              'count': '${t.remainingCapacity}',
            }),
          ],
        ),
      );
    }
    list.sort((TeacherSuggestion a, TeacherSuggestion b) {
      final int byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.teacher.id.compareTo(b.teacher.id);
    });
    return list.take(3).toList();
  }

  ActionResult assignDelegatedGroup(String groupId, String teacherId) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final StudentGroup? g = groupById(groupId);
    if (g == null || !g.isDelegatedPending)
      return ActionResult.fail('delegate.notFound');
    final Teacher? t = teacherById(teacherId);
    if (t == null) return ActionResult.fail('req.teacherRequired');
    if (t.isFull)
      return ActionResult.fail('req.teacherFull', <String, String>{
        'teacher': t.name,
      });
    _assign(g, t);
    return _done('delegate.assigned', <String, String>{
      'group': g.groupName,
      'teacher': t.name,
    });
  }

  void _assign(StudentGroup g, Teacher t) {
    g
      ..assignedTeacherId = t.id
      ..requestStatus = RequestStatus.adminAssigned
      ..rejectionReason = null;
    final Topic? topic =
        <Topic?>[
              topicById(g.requestedTopicId),
              for (final String id in g.preferenceTopicIds) topicById(id),
            ]
            .whereType<Topic>()
            .where((Topic tp) => tp.teacherId == t.id && tp.isAvailable)
            .firstOrNull;
    if (topic != null) {
      g.assignedTopicId = topic.id;
      topic.assignedGroupId = g.id;
    }
    _syncTeacherLoads();
    _notify(UserRole.student, g.id, 'assigned', <String, String>{
      'teacher': t.name,
    });
    _notify(UserRole.teacher, t.id, 'groupAssigned', <String, String>{
      'group': g.groupName,
    });
  }

  // ---------------------------------------------------------------------------
  // Allocation engine
  // ---------------------------------------------------------------------------

  AllocationEngine _engine([List<StudentGroup>? candidates]) =>
      AllocationEngine(
        groups: candidates ?? allocationCandidates,
        teachers: _teachers,
        topics: <String, Topic>{for (final Topic t in _topics) t.id: t},
        clock: _clock,
      );

  ActionResult? _checkAllocationPreconditions() {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    if (allocationCandidates.isEmpty)
      return ActionResult.fail('alloc.noCandidates');
    return null;
  }

  ActionResult? _checkWeights(double s, double b) {
    if (s < 0 || b < 0 || s + b <= 0)
      return ActionResult.fail('alloc.badWeights');
    return null;
  }

  ActionResult _storeAllocation(AllocationResult r) {
    _lastAllocation = r;
    return _done('alloc.done', <String, String>{
      'method': '@alloc.method.${r.method.name}',
      'assigned': '${r.assignedCount}',
      'unassigned': '${r.unassignedCount}',
    });
  }

  ActionResult runStableMarriageAllocation() {
    final ActionResult? err = _checkAllocationPreconditions();
    if (err != null) return err;
    return _storeAllocation(_engine().stableMarriage());
  }

  ActionResult runLpWeightedAllocation({
    double satisfactionWeight = 0.7,
    double balanceWeight = 0.3,
  }) {
    final ActionResult? err =
        _checkAllocationPreconditions() ??
        _checkWeights(satisfactionWeight, balanceWeight);
    if (err != null) return err;
    return _storeAllocation(
      _engine().lpWeighted(satisfactionWeight, balanceWeight),
    );
  }

  ActionResult runHybridAllocation({
    double satisfactionWeight = 0.7,
    double balanceWeight = 0.3,
  }) {
    final ActionResult? err =
        _checkAllocationPreconditions() ??
        _checkWeights(satisfactionWeight, balanceWeight);
    if (err != null) return err;
    return _storeAllocation(
      _engine().hybrid(satisfactionWeight, balanceWeight),
    );
  }

  /// Runs all three methods against the same current candidate set and weights.
  /// Results are kept separately so the reports page can compare them without
  /// applying any assignment to the live groups.
  ActionResult runAllocationComparison({
    double satisfactionWeight = 0.7,
    double balanceWeight = 0.3,
  }) {
    final ActionResult? error =
        _checkAllocationPreconditions() ??
        _checkWeights(satisfactionWeight, balanceWeight);
    if (error != null) return error;
    _allocationBenchmarks
      ..clear()
      ..[AllocationMethod.stableMarriage] = _engine().stableMarriage()
      ..[AllocationMethod.lp] = _engine().lpWeighted(
        satisfactionWeight,
        balanceWeight,
      )
      ..[AllocationMethod.hybrid] = _engine().hybrid(
        satisfactionWeight,
        balanceWeight,
      );
    return _done('reports.comparisonReady');
  }

  String? exportComparisonCsv() {
    if (_allocationBenchmarks.isEmpty) return null;
    final StringBuffer csv = StringBuffer()
      ..writeln('method,satisfaction_rate,load_variance,assigned,unassigned');
    for (final AllocationMethod method in AllocationMethod.values) {
      final AllocationResult? result = _allocationBenchmarks[method];
      if (result == null) continue;
      csv.writeln(
        '${method.name},${result.satisfactionRate.toStringAsFixed(1)},'
        '${result.loadVariance.toStringAsFixed(4)},'
        '${result.assignedCount},${result.unassignedCount}',
      );
    }
    return csv.toString();
  }

  ActionResult overrideAllocation(String groupId, String teacherId) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final AllocationResult? r = _lastAllocation;
    if (r == null) return ActionResult.fail('alloc.none');
    if (r.isApproved) return ActionResult.fail('alloc.alreadyApproved');
    final AllocationEngine engine = _engine();
    if (!engine.groups.any((StudentGroup g) => g.id == groupId))
      return ActionResult.fail('delegate.notFound');
    final Teacher? t = teacherById(teacherId);
    if (t == null) return ActionResult.fail('req.teacherRequired');
    final int planned = r.assignments.entries
        .where(
          (MapEntry<String, String> e) =>
              e.value == teacherId && e.key != groupId,
        )
        .length;
    if (t.currentLoad + planned >= t.maxCapacity) {
      return ActionResult.fail('req.teacherFull', <String, String>{
        'teacher': t.name,
      });
    }
    final Map<String, String> assignments = Map<String, String>.of(
      r.assignments,
    )..[groupId] = teacherId;
    _lastAllocation = engine.evaluate(
      r.method,
      assignments,
      manualOverrides: Map<String, String>.of(r.manualOverrides)
        ..[groupId] = teacherId,
      satisfactionWeight: r.satisfactionWeight,
      balanceWeight: r.balanceWeight,
    );
    return _done('alloc.overridden', <String, String>{
      'group': groupById(groupId)!.groupName,
      'teacher': t.name,
    });
  }

  ActionResult approveFinalAllocation() {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final AllocationResult? r = _lastAllocation;
    if (r == null) return ActionResult.fail('alloc.none');
    if (r.isApproved) return ActionResult.fail('alloc.alreadyApproved');
    int applied = 0;
    int skipped = 0;
    r.assignments.forEach((String groupId, String teacherId) {
      final StudentGroup? g = groupById(groupId);
      final Teacher? t = teacherById(teacherId);
      // Data may have changed since the run: re-check before applying.
      if (g == null || t == null || g.hasSupervisor || t.isFull) {
        skipped++;
        return;
      }
      _assign(g, t);
      applied++;
    });
    _lastAllocation = r.copyWith(isApproved: true);
    return _done('alloc.approved', <String, String>{
      'applied': '$applied',
      'skipped': '$skipped',
    });
  }

  /// CSV of the last allocation, or null when none was run.
  String? exportAllocationCsvSummary() {
    final AllocationResult? r = _lastAllocation;
    if (r == null) return null;
    final AllocationEngine engine = _engine(<StudentGroup>[
      for (final String id in <String>{
        ...r.assignments.keys,
        ...r.unassignedGroupIds,
      })
        if (groupById(id) != null) groupById(id)!,
    ]);
    String cell(Object? v) {
      final String s = '${v ?? ''}';
      return s.contains(RegExp('[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final StringBuffer b = StringBuffer()
      ..writeln('method,${r.method.name}')
      ..writeln('satisfaction_rate,${r.satisfactionRate.toStringAsFixed(1)}')
      ..writeln('load_variance,${r.loadVariance.toStringAsFixed(4)}')
      ..writeln('assigned,${r.assignedCount}')
      ..writeln('unassigned,${r.unassignedCount}')
      ..writeln('approved,${r.isApproved}')
      ..writeln()
      ..writeln(
        'group_id,group_name,specialty,teacher_id,teacher_name,preference_rank,manual_override',
      );
    for (final StudentGroup g in engine.groups) {
      final String? tId = r.assignments[g.id];
      final int rank = tId == null
          ? -1
          : engine.preferencesOf(g.id).indexOf(tId);
      b.writeln(
        <Object?>[
          g.id,
          g.groupName,
          g.specialty,
          tId,
          teacherById(tId)?.name,
          rank >= 0 ? rank + 1 : '',
          r.manualOverrides.containsKey(g.id),
        ].map(cell).join(','),
      );
    }
    return b.toString();
  }

  // ---------------------------------------------------------------------------
  // Admin account management (prototype-local RBAC accounts)
  // ---------------------------------------------------------------------------

  ActionResult addAccount({
    required String email,
    required String password,
    required UserRole role,
    required String linkedId,
  }) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final String normalizedEmail = email.trim().toLowerCase();
    final String secret = password.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizedEmail)) {
      return ActionResult.fail('account.invalidEmail');
    }
    if (secret.length < 6) return ActionResult.fail('account.passwordTooShort');
    if (_accounts.any(
      (DemoAccount a) => a.email.toLowerCase() == normalizedEmail,
    )) {
      return ActionResult.fail('account.duplicateEmail');
    }
    final ActionResult? linkError = _validateAccountLink(role, linkedId);
    if (linkError != null) return linkError;
    // A student group may have several member accounts; a supervisor
    // profile keeps one teacher account. Admin accounts are independently
    // authorized and may be multiple.
    if (role == UserRole.teacher &&
        _accounts.any(
          (DemoAccount a) => a.role == role && a.linkedId == linkedId,
        )) {
      return ActionResult.fail('account.entityAlreadyLinked');
    }
    _accounts.add(
      DemoAccount(
        email: normalizedEmail,
        password: secret,
        role: role,
        linkedId: linkedId,
      ),
    );
    return _done('account.created');
  }

  ActionResult updateAccount({
    required String currentEmail,
    required String email,
    required String password,
    required UserRole role,
    required String linkedId,
  }) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final int index = _accounts.indexWhere(
      (DemoAccount a) => a.email == currentEmail,
    );
    if (index < 0) return ActionResult.fail('account.notFound');
    final String normalizedEmail = email.trim().toLowerCase();
    final String suppliedPassword = password.trim();
    final DemoAccount old = _accounts[index];
    final String secret = suppliedPassword.isEmpty
        ? old.password
        : suppliedPassword;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizedEmail)) {
      return ActionResult.fail('account.invalidEmail');
    }
    if (secret.length < 6) return ActionResult.fail('account.passwordTooShort');
    if (_accounts.any(
      (DemoAccount a) =>
          a.email.toLowerCase() == normalizedEmail && a.email != currentEmail,
    )) {
      return ActionResult.fail('account.duplicateEmail');
    }
    final ActionResult? linkError = _validateAccountLink(role, linkedId);
    if (linkError != null) return linkError;
    if (role == UserRole.teacher &&
        _accounts.any(
          (DemoAccount a) =>
              a.email != currentEmail &&
              a.role == role &&
              a.linkedId == linkedId,
        )) {
      return ActionResult.fail('account.entityAlreadyLinked');
    }
    if (old.role == UserRole.admin &&
        role != UserRole.admin &&
        _accounts.where((DemoAccount a) => a.role == UserRole.admin).length <=
            1) {
      return ActionResult.fail('account.lastAdmin');
    }
    _accounts[index] = DemoAccount(
      email: normalizedEmail,
      password: secret,
      role: role,
      linkedId: linkedId,
    );
    return _done('account.updated');
  }

  ActionResult deleteAccount(String email) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final int index = _accounts.indexWhere((DemoAccount a) => a.email == email);
    if (index < 0) return ActionResult.fail('account.notFound');
    final DemoAccount account = _accounts[index];
    if (account.role == _role && account.linkedId == _userId) {
      return ActionResult.fail('account.cannotDeleteSelf');
    }
    if (account.role == UserRole.admin &&
        _accounts.where((DemoAccount a) => a.role == UserRole.admin).length <=
            1) {
      return ActionResult.fail('account.lastAdmin');
    }
    _accounts.removeAt(index);
    return _done('account.deleted');
  }

  ActionResult? _validateAccountLink(UserRole role, String linkedId) {
    if (role == UserRole.student && groupById(linkedId) == null) {
      return ActionResult.fail('account.invalidLink');
    }
    if (role == UserRole.teacher && teacherById(linkedId) == null) {
      return ActionResult.fail('account.invalidLink');
    }
    if (role == UserRole.admin && linkedId != 'admin') {
      return ActionResult.fail('account.invalidLink');
    }
    return null;
  }

  String accountDisplayName(DemoAccount account) => switch (account.role) {
    UserRole.student =>
      groupById(account.linkedId)?.groupName ?? account.linkedId,
    UserRole.teacher => teacherById(account.linkedId)?.name ?? account.linkedId,
    UserRole.admin => 'Administration',
  };

  // ---------------------------------------------------------------------------
  // Defense scheduling
  // ---------------------------------------------------------------------------

  ActionResult? _validateDefenseSlot(DefenseSlot slot, {String? ignoreSlotId}) {
    final StudentGroup? group = groupById(slot.groupId);
    if (group == null || !group.hasSupervisor)
      return ActionResult.fail('defense.groupNotReady');
    if (slot.room.trim().isEmpty)
      return ActionResult.fail('defense.roomRequired');
    if (!DefenseSlot.timePattern.hasMatch(slot.time))
      return ActionResult.fail('defense.badTime');
    if (slot.committee.length < 2 ||
        slot.committee.toSet().length != slot.committee.length ||
        slot.committee.any((String id) => teacherById(id) == null)) {
      return ActionResult.fail('defense.badCommittee');
    }
    for (final DefenseSlot other in _defenseSlots.where(
      (DefenseSlot d) => d.id != ignoreSlotId && slot.overlaps(d),
    )) {
      if (other.room.toLowerCase() == slot.room.toLowerCase()) {
        return ActionResult.fail('defense.roomClash', <String, String>{
          'room': slot.room,
          'time': other.time,
        });
      }
      final String? clash = slot.committee
          .where(other.committee.contains)
          .firstOrNull;
      if (clash != null) {
        return ActionResult.fail('defense.committeeClash', <String, String>{
          'teacher': teacherById(clash)?.name ?? clash,
          'time': other.time,
        });
      }
    }
    return null;
  }

  ActionResult addDefenseSlot({
    required String groupId,
    required DateTime date,
    required String time,
    required String room,
    required List<String> committee,
  }) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final StudentGroup? group = groupById(groupId);
    if (group == null || !group.hasSupervisor)
      return ActionResult.fail('defense.groupNotReady');
    if (group.defenseInfo != null)
      return ActionResult.fail('defense.alreadyScheduled');
    final DefenseSlot slot = DefenseSlot(
      id: _nextId('D'),
      groupId: groupId,
      date: date,
      time: time.trim(),
      room: room.trim(),
      committee: committee.toSet().toList(),
    );
    final ActionResult? error = _validateDefenseSlot(slot);
    if (error != null) return error;
    _defenseSlots.add(slot);
    group.defenseInfo = slot;
    _notify(UserRole.student, group.id, 'defenseScheduled', <String, String>{
      'room': slot.room,
      'time': slot.time,
    });
    for (final String id in slot.committee) {
      _notify(UserRole.teacher, id, 'jury', <String, String>{
        'group': group.groupName,
        'time': slot.time,
      });
    }
    return _done('defense.scheduled');
  }

  ActionResult updateDefenseSlot({
    required String defenseId,
    required DateTime date,
    required String time,
    required String room,
    required List<String> committee,
  }) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final int index = _defenseSlots.indexWhere(
      (DefenseSlot d) => d.id == defenseId,
    );
    if (index < 0) return ActionResult.fail('defense.notFound');
    final DefenseSlot old = _defenseSlots[index];
    final DefenseSlot updated = DefenseSlot(
      id: old.id,
      groupId: old.groupId,
      date: date,
      time: time.trim(),
      room: room.trim(),
      committee: committee.toSet().toList(),
    );
    final ActionResult? error = _validateDefenseSlot(
      updated,
      ignoreSlotId: old.id,
    );
    if (error != null) return error;
    _defenseSlots[index] = updated;
    groupById(old.groupId)?.defenseInfo = updated;
    return _done('defense.updated');
  }

  ActionResult deleteDefenseSlot(String defenseId) {
    if (!_isAdmin) return ActionResult.fail('auth.notAdmin');
    final int index = _defenseSlots.indexWhere(
      (DefenseSlot d) => d.id == defenseId,
    );
    if (index < 0) return ActionResult.fail('defense.notFound');
    final DefenseSlot removed = _defenseSlots.removeAt(index);
    final StudentGroup? group = groupById(removed.groupId);
    if (group?.defenseInfo?.id == removed.id) group!.defenseInfo = null;
    return _done('defense.deleted');
  }
}
