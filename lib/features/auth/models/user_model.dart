class UserModel {
  final int id;
  final String name;
  final String? login;
  final String? photoUrl;
  final int? onWorkStatus;
  final Role? role;
  final bool canReviewDayOffRequests;
  final bool canManageStaff;

  UserModel({
    required this.id,
    required this.name,
    this.login,
    this.photoUrl,
    this.onWorkStatus,
    this.role,
    this.canReviewDayOffRequests = false,
    this.canManageStaff = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      login: json['login'],
      photoUrl: json['photo_url'],
      onWorkStatus: json['on_work_status'],
      role: json['role'] != null ? Role.fromJson(json['role']) : null,
      canReviewDayOffRequests: json['can_review_day_off_requests'] == true,
      canManageStaff: json['can_manage_staff'] == true,
    );
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? login,
    String? photoUrl,
    int? onWorkStatus,
    Role? role,
    bool? canReviewDayOffRequests,
    bool? canManageStaff,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      login: login ?? this.login,
      photoUrl: photoUrl ?? this.photoUrl,
      onWorkStatus: onWorkStatus ?? this.onWorkStatus,
      role: role ?? this.role,
      canReviewDayOffRequests:
          canReviewDayOffRequests ?? this.canReviewDayOffRequests,
      canManageStaff: canManageStaff ?? this.canManageStaff,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'login': login,
      'photo_url': photoUrl,
      'on_work_status': onWorkStatus,
      'role': role?.toJson(),
      'can_review_day_off_requests': canReviewDayOffRequests,
      'can_manage_staff': canManageStaff,
    };
  }
}

class Role {
  final String name;
  final String? displayName;

  Role({required this.name, this.displayName});

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      name: json['name'],
      displayName: json['display_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'display_name': displayName,
    };
  }
}
