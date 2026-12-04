enum UserRole {
  staff,
  storeManager,
  generalManager,
}

class UserModel {
  final int? id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String role;
  final int? branchId;
  final String storeBranch;
  final int? departmentId;
  final String department;
  final String employeeId;
  final UserRole userRole;
  final String? avatarUrl;

  const UserModel({
    this.id,
    required this.name,
    this.username = 'staff',
    this.email = '',
    required this.phone,
    required this.role,
    this.branchId,
    required this.storeBranch,
    this.departmentId,
    this.department = 'Sales & Operations',
    required this.employeeId,
    this.userRole = UserRole.staff,
    this.avatarUrl,
  });

  bool get isStaff => userRole == UserRole.staff;
  bool get isStoreManager => userRole == UserRole.storeManager;
  bool get isGeneralManager => userRole == UserRole.generalManager;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'DF';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? username,
    String? email,
    String? phone,
    String? role,
    int? branchId,
    String? storeBranch,
    int? departmentId,
    String? department,
    String? employeeId,
    UserRole? userRole,
    String? avatarUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      branchId: branchId ?? this.branchId,
      storeBranch: storeBranch ?? this.storeBranch,
      departmentId: departmentId ?? this.departmentId,
      department: department ?? this.department,
      employeeId: employeeId ?? this.employeeId,
      userRole: userRole ?? this.userRole,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  // Live Staff profile (/auth/me) as default staff
  static const UserModel defaultStaff = UserModel(
    id: 16,
    name: 'aslam aslam',
    username: 'aslam',
    email: 'aslam@gmail.com',
    phone: '7363556353',
    role: 'Store Operations Staff',
    branchId: 2,
    storeBranch: 'kerala Branch',
    departmentId: 3,
    department: 'Store',
    employeeId: 'DF-STF-16',
    userRole: UserRole.staff,
  );

  // Pre-configured Store Manager user (Marcus Vance)
  static const UserModel defaultSM = UserModel(
    name: 'Marcus Vance',
    username: 'sm',
    email: 'marcus.vance@dayfresh.com',
    phone: '+91 98450 67890',
    role: 'Store Manager (SM)',
    storeBranch: 'DayFresh Hypermarket #104 - City Center',
    department: 'Store Management',
    employeeId: 'DF-SM-104',
    userRole: UserRole.storeManager,
  );

  // Pre-configured General Manager user (Alexander Wright)
  static const UserModel defaultGM = UserModel(
    name: 'Alexander Wright',
    username: 'gm',
    email: 'alexander.wright@dayfresh.com',
    phone: '+91 98950 12345',
    role: 'General Manager (GM)',
    storeBranch: 'DayFresh Regional HQ - Kochi',
    department: 'Executive Operations',
    employeeId: 'DF-GM-001',
    userRole: UserRole.generalManager,
  );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'role': role,
        'branchId': branchId,
        'storeBranch': storeBranch,
        'departmentId': departmentId,
        'department': department,
        'employeeId': employeeId,
        'userRole': userRole.name,
        'avatarUrl': avatarUrl,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) {
    UserRole mappedRole = UserRole.staff;
    final rName = (json['userRole'] ?? json['role'] ?? 'staff').toString().toLowerCase().trim();
    if (rName == 'staff' ||
        rName == 'asm' ||
        rName == 'supervisor' ||
        rName == 'ls' ||
        rName.contains('assistant')) {
      mappedRole = UserRole.staff;
    } else if (rName.contains('gm') || rName.contains('general')) {
      mappedRole = UserRole.generalManager;
    } else if (rName.contains('store') ||
        rName.contains('manager') ||
        rName == 'sm' ||
        rName == 'dm' ||
        rName.contains('dept')) {
      mappedRole = UserRole.storeManager;
    }

    final int? id = json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '');
    return UserModel(
      id: id,
      name: json['name'] as String? ?? (json['username'] as String? ?? 'Staff'),
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? 'Store Operations Staff',
      branchId: json['branchId'] is int
          ? json['branchId'] as int
          : (json['branch_id'] is int
              ? json['branch_id'] as int
              : (json['branch'] is int ? json['branch'] as int : null)),
      storeBranch: json['storeBranch'] as String? ?? (json['branch_name'] as String? ?? ''),
      departmentId: json['departmentId'] is int
          ? json['departmentId'] as int
          : (json['department_id'] is int
              ? json['department_id'] as int
              : (json['department'] is int ? json['department'] as int : null)),
      department: json['department'] as String? ?? (json['department_name'] as String? ?? ''),
      employeeId: json['employeeId'] as String? ?? (id != null ? 'DF-STF-$id' : 'DF-STF'),
      userRole: mappedRole,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  /// Parses the /auth/me or login response user payload
  factory UserModel.fromApi(Map<String, dynamic> json) {
    final rawRole = (json['role'] ?? 'staff').toString().toLowerCase().trim();
    final UserRole mappedRole;
    if (rawRole == 'staff' ||
        rawRole == 'asm' ||
        rawRole == 'supervisor' ||
        rawRole == 'ls' ||
        rawRole.contains('assistant')) {
      mappedRole = UserRole.staff;
    } else if (rawRole.contains('gm') || rawRole.contains('general') || rawRole.contains('admin')) {
      mappedRole = UserRole.generalManager;
    } else if (rawRole.contains('store') ||
        rawRole.contains('manager') ||
        rawRole == 'sm' ||
        rawRole == 'dept_manager' ||
        rawRole == 'dm' ||
        rawRole.contains('dept')) {
      mappedRole = UserRole.storeManager;
    } else {
      mappedRole = UserRole.staff;
    }

    final firstName = json['first_name']?.toString() ?? '';
    final lastName = json['last_name']?.toString() ?? '';
    final fullName = ('$firstName $lastName').trim();
    final username = json['username']?.toString() ?? '';
    final int? id = json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '');
    final int? branchId = json['branch_id'] is int
        ? json['branch_id'] as int
        : (json['branch'] is int
            ? json['branch'] as int
            : int.tryParse((json['branch_id'] ?? json['branch'])?.toString() ?? ''));
    final int? deptId = json['department_id'] is int
        ? json['department_id'] as int
        : (json['department'] is int
            ? json['department'] as int
            : int.tryParse((json['department_id'] ?? json['department'])?.toString() ?? ''));

    final roleLabel = mappedRole == UserRole.generalManager
        ? 'General Manager (GM)'
        : (mappedRole == UserRole.storeManager
            ? 'Store Manager (DM)'
            : (json['role_display']?.toString() ?? 'Store Operations Staff'));

    final branchName = json['branch_name']?.toString().trim().isNotEmpty == true
        ? json['branch_name'].toString().trim()
        : (branchId != null ? 'Branch #$branchId' : 'Main Branch');
    final deptName = json['department_name']?.toString().trim().isNotEmpty == true
        ? json['department_name'].toString().trim()
        : (deptId != null ? 'Department #$deptId' : 'Operations');

    return UserModel(
      id: id ?? 16,
      name: fullName.isNotEmpty ? fullName : (username.isNotEmpty ? username : 'User'),
      username: username,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: roleLabel,
      branchId: branchId,
      storeBranch: branchName,
      departmentId: deptId,
      department: deptName,
      employeeId: mappedRole == UserRole.generalManager
          ? 'DF-GM-${id ?? 1}'
          : (mappedRole == UserRole.storeManager
              ? 'DF-DM-${id ?? 1}'
              : 'DF-STF-${id ?? 16}'),
      userRole: mappedRole,
    );
  }
}
