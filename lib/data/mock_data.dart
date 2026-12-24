import '../core/l10n/localized_text.dart';
import '../models/models.dart';

/// Fresh, mutable demo data. Every call returns new instances so each
/// [AppState] (and each test) starts from the same clean state.
///
/// All people below are fictional.
class MockSeed {
  MockSeed._({
    required this.groups,
    required this.teachers,
    required this.topics,
    required this.defenseSlots,
    required this.phases,
    required this.notifications,
    required this.accounts,
  });

  factory MockSeed.build() {
    final List<Teacher> teachers = _teachers();
    final List<StudentGroup> groups = _groups();
    final DefenseSlot slot = DefenseSlot(
      id: 'D1',
      groupId: 'G3',
      date: DateTime(2027, 6, 15),
      time: '09:00',
      room: 'Amphi A',
      committee: const <String>['T1', 'T4', 'T2'],
    );
    groups.firstWhere((StudentGroup g) => g.id == 'G3').defenseInfo = slot;

    return MockSeed._(
      groups: groups,
      teachers: teachers,
      topics: _topics(),
      defenseSlots: <DefenseSlot>[slot],
      phases: _phases(),
      notifications: _notifications(),
      accounts: _accounts(groups, teachers),
    );
  }

  static const String demoPassword = 'demo1234';
  static const String demoStudentEmail = 'amina.benali@univ-ouargla.dz';
  static const String demoTeacherEmail = 'karim.haddad@univ-ouargla.dz';
  static const String demoAdminEmail = 'admin@univ-ouargla.dz';

  static const String specSE = 'Software Engineering';
  static const String specAI = 'Artificial Intelligence';
  static const String specNET = 'Networks & Security';
  static const List<String> specialties = <String>[specSE, specAI, specNET];

  final List<StudentGroup> groups;
  final List<Teacher> teachers;
  final List<Topic> topics;
  final List<DefenseSlot> defenseSlots;
  final List<PhaseConfig> phases;
  final List<NotificationItem> notifications;
  final List<DemoAccount> accounts;

  static List<Teacher> _teachers() => <Teacher>[
        Teacher(
          id: 'T1',
          name: 'Dr. Karim Haddad',
          email: demoTeacherEmail,
          rank: 'MCA',
          specialty: specAI,
          keywords: const <String>['machine learning', 'nlp', 'arabic', 'chatbot', 'sentiment'],
          bio: 'Researcher in Arabic natural language processing and conversational agents.',
          minCapacity: 2,
          maxCapacity: 4,
          currentLoad: 3, // near full
        ),
        Teacher(
          id: 'T2',
          name: 'Pr. Nadia Saadi',
          email: 'nadia.saadi@univ-ouargla.dz',
          rank: 'Professor',
          specialty: specSE,
          keywords: const <String>['web', 'flutter', 'microservices', 'testing', 'platform'],
          bio: 'Software architecture, web platforms and software quality.',
          minCapacity: 2,
          maxCapacity: 5,
          currentLoad: 1,
        ),
        Teacher(
          id: 'T3',
          name: 'Dr. Samir Belaid',
          email: 'samir.belaid@univ-ouargla.dz',
          rank: 'MCB',
          specialty: specNET,
          keywords: const <String>['iot', 'security', 'intrusion', 'blockchain', 'sdn'],
          bio: 'Network security, IoT and intrusion detection systems.',
          minCapacity: 2,
          maxCapacity: 4,
          currentLoad: 2,
        ),
        Teacher(
          id: 'T4',
          name: 'Dr. Leila Mansouri',
          email: 'leila.mansouri@univ-ouargla.dz',
          rank: 'MCA',
          specialty: specAI,
          keywords: const <String>['computer vision', 'mri', 'segmentation', 'palm', 'images'],
          bio: 'Computer vision applied to medical and agricultural imaging.',
          minCapacity: 2,
          maxCapacity: 5,
          currentLoad: 1,
        ),
        Teacher(
          id: 'T5',
          name: 'Dr. Rachid Ouali',
          email: 'rachid.ouali@univ-ouargla.dz',
          rank: 'MAA',
          specialty: specSE,
          keywords: const <String>['mobile', 'databases', 'erp', 'ux', 'transport'],
          bio: 'Mobile development, information systems and databases.',
          minCapacity: 2,
          maxCapacity: 4,
          currentLoad: 1,
        ),
      ];

  static List<Topic> _topics() => <Topic>[
        Topic(
          id: 'TP1',
          title: 'Sentiment analysis of Algerian dialect tweets',
          description: 'Build a dataset and a transformer-based classifier for Darja sentiment.',
          requirements: 'Python, machine learning basics',
          specialty: specAI,
          teacherId: 'T1',
          maxStudents: 2,
          status: TopicStatus.approved,
        ),
        Topic(
          id: 'TP2',
          title: 'University orientation chatbot using RAG',
          description: 'A bilingual chatbot answering student questions from official documents.',
          requirements: 'Python, NLP, REST APIs',
          specialty: specAI,
          teacherId: 'T1',
          status: TopicStatus.approved,
          assignedGroupId: 'G3',
        ),
        Topic(
          id: 'TP3',
          title: 'Flutter web platform for graduation project management',
          description: 'Role-based platform for topics, requests, allocation and defenses.',
          requirements: 'Flutter, Dart, UI design',
          specialty: specSE,
          teacherId: 'T2',
          status: TopicStatus.approved,
        ),
        Topic(
          id: 'TP4',
          title: 'Microservices-based e-learning backend',
          description: 'Design and deploy a scalable backend with containers and an API gateway.',
          requirements: 'Java or Node.js, Docker',
          specialty: specSE,
          teacherId: 'T2',
          maxStudents: 2,
        ),
        Topic(
          id: 'TP5',
          title: 'Intrusion detection in IoT networks with machine learning',
          description: 'Evaluate lightweight ML models for detecting attacks on IoT traffic.',
          requirements: 'Networking, Python',
          specialty: specNET,
          teacherId: 'T3',
          status: TopicStatus.approved,
        ),
        Topic(
          id: 'TP6',
          title: 'Blockchain-based diploma verification',
          description: 'Smart contracts to certify and verify university diplomas.',
          requirements: 'Solidity, web development',
          specialty: specNET,
          teacherId: 'T3',
          status: TopicStatus.rejected,
          rejectionReason: 'Overlaps with a project defended in 2025; please refocus the scope.',
        ),
        Topic(
          id: 'TP7',
          title: 'Brain tumor segmentation from MRI images',
          description: 'U-Net based segmentation with an evaluation on a public dataset.',
          requirements: 'Python, deep learning',
          specialty: specAI,
          teacherId: 'T4',
          status: TopicStatus.approved,
        ),
        Topic(
          id: 'TP8',
          title: 'Date palm disease detection from leaf images',
          description: 'Detect common date palm diseases of the Ouargla region from photos.',
          requirements: 'Python, computer vision',
          specialty: specAI,
          teacherId: 'T4',
        ),
        Topic(
          id: 'TP9',
          title: 'Mobile app for Ouargla public transport',
          description: 'Real-time bus lines, stops and schedules for Ouargla city.',
          requirements: 'Flutter or Kotlin, maps APIs',
          specialty: specSE,
          teacherId: 'T5',
          status: TopicStatus.approved,
          assignedGroupId: 'G6',
        ),
        Topic(
          id: 'TP10',
          title: 'ERP module for small agricultural cooperatives',
          description: 'Stock, sales and member management for local cooperatives.',
          requirements: 'Databases, web development',
          specialty: specSE,
          teacherId: 'T5',
          status: TopicStatus.closed,
        ),
      ];

  static List<StudentGroup> _groups() => <StudentGroup>[
        StudentGroup(
          id: 'G1',
          groupName: 'Team Nakhla',
          leaderName: 'Amina Benali',
          studentId: '212131000101',
          members: const <String>['Amina Benali', 'Sara Kaci'],
          specialty: specSE,
          preferenceTopicIds: const <String>['TP3', 'TP9'],
          preferenceTeacherIds: const <String>['T2', 'T5'],
          requestType: RequestType.existingTopic,
          requestedTopicId: 'TP3',
          requestedTeacherId: 'T2',
          requestStatus: RequestStatus.pending,
          submittedAt: DateTime(2026, 12, 10, 10, 30),
        ),
        StudentGroup(
          id: 'G2',
          groupName: 'DeepSahara',
          leaderName: 'Yacine Boukhari',
          studentId: '212131000202',
          members: const <String>['Yacine Boukhari', 'Imane Laib'],
          specialty: specAI,
          preferenceTopicIds: const <String>['TP1', 'TP7'],
          preferenceTeacherIds: const <String>['T1', 'T4'],
          requestType: RequestType.existingTopic,
          requestedTopicId: 'TP1',
          requestedTeacherId: 'T1',
          requestStatus: RequestStatus.teacherReview,
          submittedAt: DateTime(2026, 12, 8, 14),
        ),
        StudentGroup(
          id: 'G3',
          groupName: 'Oasis Bots',
          leaderName: 'Khaled Zitouni',
          studentId: '212131000303',
          members: const <String>['Khaled Zitouni', 'Rania Djeffal', 'Walid Saidi'],
          specialty: specAI,
          preferenceTopicIds: const <String>['TP2'],
          preferenceTeacherIds: const <String>['T1'],
          requestType: RequestType.existingTopic,
          requestedTopicId: 'TP2',
          requestedTeacherId: 'T1',
          requestStatus: RequestStatus.approved,
          assignedTopicId: 'TP2',
          assignedTeacherId: 'T1',
          progressPercent: 45,
          uploadedFiles: <UploadedFile>[
            UploadedFile(name: 'specification_v1.pdf', sizeBytes: 482000, date: DateTime(2026, 11, 20)),
            UploadedFile(name: 'state_of_the_art.docx', sizeBytes: 1250000, date: DateTime(2026, 12, 5)),
          ],
          teacherNotes: const <String>[
            'Good literature review; add a comparison table of RAG frameworks.',
            'Prepare a first prototype before the January meeting.',
          ],
          submittedAt: DateTime(2026, 11, 2, 9),
        ),
        StudentGroup(
          id: 'G4',
          groupName: 'NetGuard',
          leaderName: 'Meriem Hamdi',
          studentId: '212131000404',
          members: const <String>['Meriem Hamdi', 'Anis Touati'],
          specialty: specNET,
          preferenceTopicIds: const <String>['TP5'],
          preferenceTeacherIds: const <String>['T3'],
          requestType: RequestType.proposedTopic,
          requestedTeacherId: 'T3',
          proposedTopicTitle: 'Full SOC platform for the university network',
          proposedTopicDesc: 'A complete security operations center with SIEM and incident response.',
          requestStatus: RequestStatus.rejected,
          rejectionReason:
              'The scope is too broad for a licence project; narrow it to intrusion detection for one IoT protocol.',
          submittedAt: DateTime(2026, 12, 1, 11),
        ),
        StudentGroup(
          id: 'G5',
          groupName: 'Palm Vision',
          leaderName: 'Abdelkader Rahmani',
          studentId: '212131000505',
          members: const <String>['Abdelkader Rahmani'],
          specialty: specAI,
          preferenceTopicIds: const <String>['TP7'],
          requestType: RequestType.proposedTopic,
          proposedTopicTitle: 'Detecting Bayoud disease in date palms with drone images',
          proposedTopicDesc: 'Use drone images and computer vision to detect palm diseases early.',
          delegateTeacherToAdmin: true,
          requestStatus: RequestStatus.pending,
          submittedAt: DateTime(2026, 12, 12, 16),
        ),
        StudentGroup(
          id: 'G6',
          groupName: 'TransitDZ',
          leaderName: 'Lina Ferhat',
          studentId: '212131000606',
          members: const <String>['Lina Ferhat', 'Oussama Brahimi'],
          specialty: specSE,
          preferenceTopicIds: const <String>['TP9'],
          requestType: RequestType.proposedTopic,
          proposedTopicTitle: 'Public transport app for Ouargla',
          proposedTopicDesc: 'Bus lines and schedules on mobile.',
          delegateTeacherToAdmin: true,
          requestStatus: RequestStatus.adminAssigned,
          assignedTopicId: 'TP9',
          assignedTeacherId: 'T5',
          progressPercent: 20,
          uploadedFiles: <UploadedFile>[
            UploadedFile(name: 'requirements.pdf', sizeBytes: 310000, date: DateTime(2026, 12, 2)),
          ],
          submittedAt: DateTime(2026, 11, 15, 10),
        ),
      ];

  static List<PhaseConfig> _phases() => <PhaseConfig>[
        PhaseConfig(phase: AppPhase.topicSubmission, deadline: DateTime(2027, 1, 15), isOpen: true),
        PhaseConfig(phase: AppPhase.studentRequests, deadline: DateTime(2027, 2, 1), isOpen: true),
        PhaseConfig(phase: AppPhase.teacherReview, deadline: DateTime(2027, 2, 15), isOpen: true),
        PhaseConfig(phase: AppPhase.allocation, deadline: DateTime(2027, 3, 1)),
        PhaseConfig(phase: AppPhase.defense, deadline: DateTime(2027, 6, 30)),
      ];

  static List<NotificationItem> _notifications() => <NotificationItem>[
        NotificationItem(
          id: 'N1',
          title: const LocalizedText('notif.topicsPending.title'),
          message: const LocalizedText('notif.topicsPending.body', <String, String>{'count': '2'}),
          timestamp: DateTime(2026, 12, 18, 9, 15),
          roleTarget: UserRole.admin,
        ),
        NotificationItem(
          id: 'N2',
          title: const LocalizedText('notif.delegated.title'),
          message: const LocalizedText('notif.delegated.body', <String, String>{'group': 'Palm Vision'}),
          timestamp: DateTime(2026, 12, 12, 16, 5),
          roleTarget: UserRole.admin,
        ),
        NotificationItem(
          id: 'N3',
          title: const LocalizedText('notif.newRequest.title'),
          message: const LocalizedText('notif.newRequest.body', <String, String>{'group': 'DeepSahara'}),
          timestamp: DateTime(2026, 12, 8, 14, 2),
          roleTarget: UserRole.teacher,
          targetId: 'T1',
        ),
        NotificationItem(
          id: 'N4',
          title: const LocalizedText('notif.capacity.title'),
          message: const LocalizedText('notif.capacity.body', <String, String>{'load': '3', 'max': '4'}),
          timestamp: DateTime(2026, 12, 9, 8),
          roleTarget: UserRole.teacher,
          targetId: 'T1',
          isRead: true,
        ),
        NotificationItem(
          id: 'N5',
          title: const LocalizedText('notif.submitted.title'),
          message: const LocalizedText('notif.submitted.body', <String, String>{'teacher': 'Pr. Nadia Saadi'}),
          timestamp: DateTime(2026, 12, 10, 10, 31),
          roleTarget: UserRole.student,
          targetId: 'G1',
        ),
        NotificationItem(
          id: 'N6',
          title: const LocalizedText('notif.deadline.title'),
          message: const LocalizedText('notif.deadline.body', <String, String>{'date': '2027-02-01'}),
          timestamp: DateTime(2026, 12, 15, 8),
          roleTarget: UserRole.student,
        ),
        NotificationItem(
          id: 'N7',
          title: const LocalizedText('notif.rejected.title'),
          message: const LocalizedText('notif.rejected.body', <String, String>{'teacher': 'Dr. Samir Belaid'}),
          timestamp: DateTime(2026, 12, 3, 13),
          roleTarget: UserRole.student,
          targetId: 'G4',
        ),
      ];

  static List<DemoAccount> _accounts(List<StudentGroup> groups, List<Teacher> teachers) {
    String studentEmail(StudentGroup g) =>
        '${g.leaderName.toLowerCase().replaceAll(' ', '.')}@univ-ouargla.dz';
    return <DemoAccount>[
      for (final StudentGroup g in groups)
        DemoAccount(email: studentEmail(g), password: demoPassword, role: UserRole.student, linkedId: g.id),
      for (final Teacher t in teachers)
        DemoAccount(email: t.email, password: demoPassword, role: UserRole.teacher, linkedId: t.id),
      const DemoAccount(
        email: demoAdminEmail,
        password: demoPassword,
        role: UserRole.admin,
        linkedId: 'admin',
      ),
    ];
  }
}
