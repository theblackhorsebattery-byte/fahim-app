class QuestionBank {
  final String id;
  final String title;
  final String subject;
  final String description;
  final String teacherName;
  final String shareCode;
  final bool isTeacherBank;
  final int colorValue;
  final DateTime createdAt;

  const QuestionBank({
    required this.id,
    required this.title,
    required this.subject,
    this.description = '',
    this.teacherName = '',
    required this.shareCode,
    this.isTeacherBank = false,
    this.colorValue = 0xFF0F766E,
    required this.createdAt,
  });

  QuestionBank copyWith({
    String? id,
    String? title,
    String? subject,
    String? description,
    String? teacherName,
    String? shareCode,
    bool? isTeacherBank,
    int? colorValue,
    DateTime? createdAt,
  }) {
    return QuestionBank(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      teacherName: teacherName ?? this.teacherName,
      shareCode: shareCode ?? this.shareCode,
      isTeacherBank: isTeacherBank ?? this.isTeacherBank,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'description': description,
        'teacherName': teacherName,
        'shareCode': shareCode,
        'isTeacherBank': isTeacherBank,
        'colorValue': colorValue,
        'createdAt': createdAt.toIso8601String(),
      };

  factory QuestionBank.fromJson(Map<String, dynamic> json) {
    return QuestionBank(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'بنك أسئلة',
      subject: json['subject'] as String? ?? 'عام',
      description: json['description'] as String? ?? '',
      teacherName: json['teacherName'] as String? ?? '',
      shareCode: json['shareCode'] as String? ?? 'FAH-001',
      isTeacherBank: json['isTeacherBank'] as bool? ?? false,
      colorValue: json['colorValue'] as int? ?? 0xFF0F766E,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
