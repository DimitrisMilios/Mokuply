import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/constants/store_specs.dart';
import 'mockup_screen.dart';
import 'template_assets.dart';

/// A named set of screens shown in the template gallery: a built-in starter
/// (see `BuiltInTemplates`) or one the user saved or imported.
@immutable
class ProjectTemplate {
  final String id;
  final String title;
  final String category;
  final String description;
  final List<Color> previewGradient;

  /// Asset path of a rendered strip of the set, shown in the gallery card.
  /// Built-in templates only; saved and imported ones fall back to the
  /// gradient tray, so it is not serialised.
  final String? previewImage;
  final StoreTarget platform;
  final List<MockupScreen> initialScreenshots;

  const ProjectTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.previewGradient,
    this.previewImage,
    required this.platform,
    required this.initialScreenshots,
  });

  Map<String, dynamic> toJson({AssetWriter? assets}) {
    return {
      'id': id,
      'title': title,
      'category': category,
      'description': description,
      'previewGradient': previewGradient.map((c) => c.toARGB32()).toList(),
      'platform': platform.name,
      'initialScreenshots': initialScreenshots.map((s) => s.toJson(assets: assets)).toList(),
    };
  }

  factory ProjectTemplate.fromJson(Map<String, dynamic> json, {AssetReader? assets}) {
    return ProjectTemplate(
      id: json['id'] as String? ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Custom Template',
      category: json['category'] as String? ?? 'Custom',
      description: json['description'] as String? ?? '',
      previewGradient: (json['previewGradient'] as List?)
              ?.map((c) => Color(c as int))
              .toList() ??
          const [Color(0xFFEFF6FF), Color(0xFFDBEAFE), Color(0xFF3B82F6)],
      platform: StoreTarget.values.firstWhere(
        (e) => e.name == json['platform'],
        orElse: () => StoreTarget.appStore,
      ),
      initialScreenshots: (json['initialScreenshots'] as List?)
              ?.map((s) => MockupScreen.fromJson(s as Map<String, dynamic>, assets: assets))
              .toList() ??
          const [],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectTemplate &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          category == other.category &&
          description == other.description &&
          listEquals(previewGradient, other.previewGradient) &&
          previewImage == other.previewImage &&
          platform == other.platform &&
          listEquals(initialScreenshots, other.initialScreenshots);

  @override
  int get hashCode => Object.hash(
        id,
        title,
        category,
        description,
        Object.hashAll(previewGradient),
        previewImage,
        platform,
        Object.hashAll(initialScreenshots),
      );
}
