import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/core/json.dart';
import 'package:rafiqa_quran/core/surahs.dart';

/// مشتركة كما يعيدها الخادم. لا يُعرض رقم الجوال لأي مشتركة أخرى.
class AppUser {
  const AppUser({
    required this.id,
    this.name,
    this.city,
    this.phone,
    this.role = 'LEARNER',
    this.level = 1,
    this.verified = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: textOr(json['id'], ''),
      name: textOrNull(json['name']),
      city: textOrNull(json['city']),
      phone: textOrNull(json['phone']),
      role: textOr(json['role'], 'LEARNER'),
      level: intOr(json['level'], 1),
      verified: boolOr(json['verified'], false),
    );
  }

  final String id;
  final String? name;
  final String? city;
  final String? phone;
  final String role;
  final int level;
  final bool verified;

  String get displayName {
    final String? value = name;
    if (value != null && value.trim().isNotEmpty) {
      return value.trim();
    }
    return 'مشتركة';
  }

  String get initial {
    final String value = displayName;
    if (value.isEmpty) {
      return 'ق';
    }
    return value.substring(0, 1);
  }

  String get cityLabel {
    final String? value = city;
    if (value == null || value.trim().isEmpty) {
      return 'المدينة غير محددة';
    }
    return value.trim();
  }

  bool get isTeacher => role == 'TEACHER' || role == 'ADMIN';
}

/// طلب تسميع تشاركي (حفظ أو مراجعة، صوت أو فيديو).
class RecitationRequest {
  const RecitationRequest({
    required this.id,
    required this.type,
    required this.mediaMode,
    required this.sura,
    required this.ayahFrom,
    required this.ayahTo,
    required this.status,
    this.scheduledAt,
    this.createdAt,
    this.owner,
    this.partner,
  });

  factory RecitationRequest.fromJson(Map<String, dynamic> json) {
    return RecitationRequest(
      id: textOr(json['id'], ''),
      type: textOr(json['type'], 'HIFZ'),
      mediaMode: textOr(json['mediaMode'], 'AUDIO'),
      sura: intOr(json['sura'], 1),
      ayahFrom: intOr(json['ayahFrom'], 1),
      ayahTo: intOr(json['ayahTo'], 1),
      status: textOr(json['status'], 'OPEN'),
      scheduledAt: dateOrNull(json['scheduledAt']),
      createdAt: dateOrNull(json['createdAt']),
      owner: json['owner'] == null ? null : AppUser.fromJson(mapOrEmpty(json['owner'])),
      partner: json['partner'] == null ? null : AppUser.fromJson(mapOrEmpty(json['partner'])),
    );
  }

  final String id;
  final String type;
  final String mediaMode;
  final int sura;
  final int ayahFrom;
  final int ayahTo;
  final String status;
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final AppUser? owner;
  final AppUser? partner;

  bool get isMemorisation => type == 'HIFZ';
  bool get isVideo => mediaMode == 'VIDEO';
  bool get isOpen => status == 'OPEN';
  bool get isAccepted => status == 'ACCEPTED';

  String get typeLabel => isMemorisation ? 'حفظ' : 'مراجعة';
  String get mediaLabel => isVideo ? 'فيديو' : 'صوت';
  String get suraName => Surah.nameOf(sura);
  String get ayahLabel => '${formatNumber(ayahFrom)} - ${formatNumber(ayahTo)}';
  String get rangeLabel => 'سورة $suraName · $ayahLabel';

  String get statusLabel {
    switch (status) {
      case 'OPEN':
        return 'بانتظار رفيقة';
      case 'ACCEPTED':
        return 'مقبول';
      case 'DONE':
        return 'مكتمل';
      case 'CANCELLED':
        return 'ملغى';
      default:
        return 'غير معروف';
    }
  }
}

/// حلقة قرآنية بإحدى المعلمات المتطوعات.
class Halaqa {
  const Halaqa({
    required this.id,
    required this.title,
    required this.schedule,
    required this.memberCount,
    this.specialty,
    this.level,
    this.maxLearners = 10,
    this.status = 'OPEN',
    this.teacher,
  });

  factory Halaqa.fromJson(Map<String, dynamic> json) {
    return Halaqa(
      id: textOr(json['id'], ''),
      title: textOr(json['title'], 'حلقة قرآنية'),
      schedule: textOr(json['schedule'], ''),
      memberCount: intOr(mapOrEmpty(json['_count'])['members'], 0),
      specialty: textOrNull(json['specialty']),
      level: json['level'] == null ? null : intOr(json['level'], 1),
      maxLearners: intOr(json['maxLearners'], 10),
      status: textOr(json['status'], 'OPEN'),
      teacher: json['teacher'] == null ? null : AppUser.fromJson(mapOrEmpty(json['teacher'])),
    );
  }

  final String id;
  final String title;
  final String schedule;
  final int memberCount;
  final String? specialty;
  final int? level;
  final int maxLearners;
  final String status;
  final AppUser? teacher;

  String get teacherName {
    final AppUser? value = teacher;
    if (value == null) {
      return 'معلمة الحلقة';
    }
    return value.displayName;
  }

  String get specialtyLabel {
    final String? value = specialty;
    if (value == null || value.trim().isEmpty) {
      return 'حفظ ومراجعة';
    }
    return value.trim();
  }

  /// عدد المتعلمات وحده (كشف الأعضاء يشمل المعلمة نفسها).
  int get learnerCount {
    final int learners = memberCount - 1;
    if (learners < 0) {
      return 0;
    }
    return learners;
  }

  /// «٧/١٠ متعلمات».
  String get seatsLabel =>
      '${formatNumber(learnerCount)}/${formatNumber(maxLearners)} متعلمات';

  bool get isFull => learnerCount >= maxLearners;
}

/// عضو في الحلقة (المعلمة أو متعلمة).
class HalaqaMember {
  const HalaqaMember({
    required this.id,
    required this.userId,
    required this.role,
    this.user,
  });

  factory HalaqaMember.fromJson(Map<String, dynamic> json) {
    return HalaqaMember(
      id: textOr(json['id'], ''),
      userId: textOr(json['userId'], ''),
      role: textOr(json['role'], 'LEARNER'),
      user: json['user'] == null ? null : AppUser.fromJson(mapOrEmpty(json['user'])),
    );
  }

  final String id;
  final String userId;
  final String role;
  final AppUser? user;

  bool get isTeacher => role == 'TEACHER';

  String get displayName {
    final AppUser? value = user;
    if (value == null) {
      return 'مشتركة';
    }
    return value.displayName;
  }

  String get initial {
    final String value = displayName;
    if (value.isEmpty) {
      return 'ق';
    }
    return value.substring(0, 1);
  }
}

/// تفاصيل الحلقة مع كشف الأسماء.
class HalaqaDetail {
  const HalaqaDetail({required this.halaqa, required this.members});

  factory HalaqaDetail.fromJson(Map<String, dynamic> json) {
    return HalaqaDetail(
      halaqa: Halaqa.fromJson(json),
      members: mapList(json['members'])
          .map((Map<String, dynamic> item) => HalaqaMember.fromJson(item))
          .toList(growable: false),
    );
  }

  final Halaqa halaqa;
  final List<HalaqaMember> members;

  List<HalaqaMember> get learners =>
      members.where((HalaqaMember member) => !member.isTeacher).toList(growable: false);

  bool includes(String userId) =>
      members.any((HalaqaMember member) => member.userId == userId);

  int get freeSeats {
    final int taken = learners.length;
    final int free = halaqa.maxLearners - taken;
    return free < 0 ? 0 : free;
  }
}

/// شارة في ملف الإنجاز.
class Achievement {
  const Achievement({required this.code, required this.title, this.earnedAt});

  factory Achievement.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> badge = mapOrEmpty(json['achievement']);
    return Achievement(
      code: textOr(badge['code'], ''),
      title: textOr(badge['title'], 'شارة'),
      earnedAt: dateOrNull(json['earnedAt']),
    );
  }

  final String code;
  final String title;
  final DateTime? earnedAt;
}

/// ملف المشتركة: الحساب + الشارات + العدادات.
class UserProfile {
  const UserProfile({
    required this.user,
    this.achievements = const <Achievement>[],
    this.requestsCount = 0,
    this.recordingsCount = 0,
    this.halaqatCount = 0,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> counts = mapOrEmpty(json['_count']);
    return UserProfile(
      user: AppUser.fromJson(json),
      achievements: mapList(json['achievements'])
          .map((Map<String, dynamic> item) => Achievement.fromJson(item))
          .toList(growable: false),
      requestsCount: intOr(counts['requests'], 0),
      recordingsCount: intOr(counts['recordings'], 0),
      halaqatCount: intOr(counts['halaqaMembers'], 0),
    );
  }

  final AppUser user;
  final List<Achievement> achievements;
  final int requestsCount;
  final int recordingsCount;
  final int halaqatCount;
}
