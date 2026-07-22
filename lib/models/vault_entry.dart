import 'package:flutter/material.dart';

class VaultEntry {
  const VaultEntry({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    this.website,
    this.notes,
    this.category = 'Work',
    this.tags = const [],
    this.favorite = false,
    this.iconName = 'language',
    this.lastOpened,
    this.createdAt,
    this.type = typeLogin,
  });

  /// A username + password website/app login.
  static const typeLogin = 'login';

  /// A standalone secret: a PIN, access code, license key, etc. Has no
  /// username/website — the secret itself lives in [password].
  static const typeSecret = 'secret';

  final String id;
  final String title;
  final String username;
  final String password;
  final String? website;
  final String? notes;
  final String category;
  final List<String> tags;
  final bool favorite;
  final String iconName;
  final DateTime? lastOpened;
  final DateTime? createdAt;
  final String type;

  bool get isSecret => type == typeSecret;

  static String iconNameForCategory(String category) {
    switch (category) {
      case 'Social':
        return 'social';
      case 'Work':
      case 'Munca':
      case 'Developer':
      case 'Dezvoltare':
        return 'work';
      case 'Banking':
      case 'Bancar':
      case 'Finance':
      case 'Finante':
        return 'bank';
      case 'Shopping':
      case 'Cumparaturi':
        return 'shopping';
      case 'Streaming':
        return 'stream';
      case 'Gaming':
      case 'Jocuri':
        return 'gaming';
      case 'Email':
        return 'mail';
      case 'Education':
      case 'Educatie':
        return 'education';
      case 'Health':
      case 'Sanatate':
        return 'health';
      case 'Travel':
      case 'Calatorii':
        return 'travel';
      case 'Utilities':
      case 'Utilitati':
        return 'utilities';
      default:
        return 'language';
    }
  }

  IconData get icon {
    switch (iconName) {
      case 'pin':
        return Icons.pin_rounded;
      case 'google':
        return Icons.g_mobiledata;
      case 'code':
        return Icons.code_rounded;
      case 'bank':
        return Icons.account_balance_rounded;
      case 'stream':
        return Icons.play_circle_outline_rounded;
      case 'shopping':
        return Icons.shopping_bag_outlined;
      case 'mail':
        return Icons.mail_outline_rounded;
      case 'social':
        return Icons.people_alt_outlined;
      case 'work':
        return Icons.work_outline_rounded;
      case 'gaming':
        return Icons.sports_esports_outlined;
      case 'education':
        return Icons.school_outlined;
      case 'health':
        return Icons.health_and_safety_outlined;
      case 'travel':
        return Icons.flight_takeoff_rounded;
      case 'utilities':
        return Icons.build_circle_outlined;
      default:
        return Icons.language_rounded;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'username': username,
      'password': password,
      'website': website,
      'notes': notes,
      'category': category,
      'tags': tags,
      'favorite': favorite,
      'iconName': iconName,
      'lastOpened': lastOpened?.millisecondsSinceEpoch,
      'createdAt': createdAt?.millisecondsSinceEpoch,
      'type': type,
    };
  }

  factory VaultEntry.fromJson(Map<String, dynamic> json) {
    return VaultEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
      website: json['website'] as String?,
      notes: json['notes'] as String?,
      category: json['category'] as String? ?? 'Work',
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [],
      favorite: json['favorite'] as bool? ?? false,
      iconName: json['iconName'] as String? ?? 'language',
      lastOpened: json['lastOpened'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['lastOpened'] as int, isUtc: true)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int, isUtc: true)
          : null,
      type: json['type'] as String? ?? typeLogin,
    );
  }

  VaultEntry copyWith({
    String? id,
    String? title,
    String? username,
    String? password,
    String? website,
    String? notes,
    String? category,
    List<String>? tags,
    bool? favorite,
    String? iconName,
    DateTime? lastOpened,
    DateTime? createdAt,
    String? type,
  }) {
    return VaultEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      website: website ?? this.website,
      notes: notes ?? this.notes,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      favorite: favorite ?? this.favorite,
      iconName: iconName ?? this.iconName,
      lastOpened: lastOpened ?? this.lastOpened,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
    );
  }
}
