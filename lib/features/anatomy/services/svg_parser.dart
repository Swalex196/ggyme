import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';
import 'package:path_drawing/path_drawing.dart';

class MusclePath {
  final String id;
  final String label;
  final Path path;

  MusclePath({
    required this.id,
    required this.label,
    required this.path,
  });
}

class MuscleGroup {
  final String id;
  final String label;
  final String displayName;
  final String targetMuscle; // e.g. "Göğüs", "Bacak", "Sırt", "Karın"
  final List<MusclePath> paths;

  MuscleGroup({
    required this.id,
    required this.label,
    required this.displayName,
    required this.targetMuscle,
    required this.paths,
  });
}

class SvgMuscleParser {
  // Muscle mapping metadata translating SVG group IDs to user friendly names and categories
  static final Map<String, Map<String, String>> _muscleMetadata = {
    'gogus': {'name': 'Göğüs', 'target': 'Göğüs'},
    'karınkası': {'name': 'Karın', 'target': 'Karın'},
    'ustbacak': {'name': 'Ön Bacak', 'target': 'Bacak'},
    'arkabacak': {'name': 'Arka Bacak', 'target': 'Bacak'},
    'kalf': {'name': 'Baldır (Kalf)', 'target': 'Bacak'},
    'lat': {'name': 'Sırt (Genel)', 'target': 'Sırt'},
    'kanat': {'name': 'Sırt (Kanat)', 'target': 'Sırt'},
    'trapez': {'name': 'Sırt (Trapez)', 'target': 'Sırt'},
    'omuz': {'name': 'Omuz (Ön/Yan)', 'target': 'Omuz'},
    'reardelt': {'name': 'Omuz (Arka)', 'target': 'Omuz'},
    'biceps': {'name': 'Ön Kol (Biceps)', 'target': 'Kol'},
    'triceps': {'name': 'Arka Kol (Triceps)', 'target': 'Kol'},
    'onkol': {'name': 'Alt Kol (Forearm)', 'target': 'Kol'},
    'kalca': {'name': 'Kalça', 'target': 'Bacak'},
    'simit': {'name': 'Yan Karın (Oblique)', 'target': 'Karın'},
  };

  /// Parses the SVG transform matrix or translation string into a Flutter Matrix4
  static Matrix4 parseTransform(String? transformStr) {
    if (transformStr == null || transformStr.isEmpty) {
      return Matrix4.identity();
    }

    final matrix = Matrix4.identity();

    // Parse matrix(a, b, c, d, e, f)
    if (transformStr.contains('matrix')) {
      final regExp = RegExp(r'matrix\(([^)]+)\)');
      final match = regExp.firstMatch(transformStr);
      if (match != null) {
        final parts = match.group(1)!
            .split(RegExp(r'[\s,]+'))
            .map((s) => double.tryParse(s.trim()) ?? 0.0)
            .toList();
        if (parts.length >= 6) {
          final double a = parts[0];
          final double b = parts[1];
          final double c = parts[2];
          final double d = parts[3];
          final double e = parts[4];
          final double f = parts[5];

          // Matrix4 in column-major order:
          // [ a, b, 0, 0 ]
          // [ c, d, 0, 0 ]
          // [ 0, 0, 1, 0 ]
          // [ e, f, 0, 1 ]
          return Matrix4(
            a, b, 0, 0,
            c, d, 0, 0,
            0, 0, 1, 0,
            e, f, 0, 1,
          );
        }
      }
    }

    // Parse translate(tx, ty)
    if (transformStr.contains('translate')) {
      final regExp = RegExp(r'translate\(([^)]+)\)');
      final match = regExp.firstMatch(transformStr);
      if (match != null) {
        final parts = match.group(1)!
            .split(RegExp(r'[\s,]+'))
            .map((s) => double.tryParse(s.trim()) ?? 0.0)
            .toList();
        if (parts.isNotEmpty) {
          final double tx = parts[0];
          final double ty = parts.length > 1 ? parts[1] : 0.0;
          matrix.translateByDouble(tx, ty, 0.0, 0.0);
        }
      }
    }

    return matrix;
  }

  /// Loads and parses the SVG from local assets, returning the base silhouette and interactive muscles
  static Future<Map<String, dynamic>> parseMuscleMap(String assetPath) async {
    final String svgContent = await rootBundle.loadString(assetPath);
    return parseSvgString(svgContent);
  }

  /// Parses the SVG content string directly
  static Map<String, dynamic> parseSvgString(String svgContent) {
    final document = XmlDocument.parse(svgContent);
    final svgElement = document.rootElement;

    MuscleGroup? silhouetteGroup;
    final List<MuscleGroup> interactiveGroups = [];

    // We look for all <g> tags that contain paths
    final groups = svgElement.findAllElements('g');

    for (var group in groups) {
      final String? id = group.getAttribute('id');
      final String? label = group.getAttribute('inkscape:label');
      
      // If a group has neither id nor label, it's just a structural container
      if (id == null && label == null) continue;

      final groupName = label ?? id ?? '';
      
      // Extract paths under this group
      final pathElements = group.findElements('path');
      if (pathElements.isEmpty) continue;

      final Matrix4 groupTransform = parseTransform(group.getAttribute('transform'));

      final List<MusclePath> musclePaths = [];

      for (var pathElement in pathElements) {
        final String pathId = pathElement.getAttribute('id') ?? '';
        final String pathLabel = pathElement.getAttribute('inkscape:label') ?? '';
        final String? d = pathElement.getAttribute('d');

        if (d == null || d.trim().isEmpty) continue;

        // Parse path transform if any, and combine with group transform
        final Matrix4 pathTransform = parseTransform(pathElement.getAttribute('transform'));
        final Matrix4 combinedTransform = groupTransform * pathTransform;

        try {
          Path flutterPath = parseSvgPathData(d);
          
          // Apply combined transformations
          if (combinedTransform != Matrix4.identity()) {
            flutterPath = flutterPath.transform(combinedTransform.storage);
          }

          musclePaths.add(MusclePath(
            id: pathId,
            label: pathLabel,
            path: flutterPath,
          ));
        } catch (e) {
          debugPrint('Error parsing path data: $e');
        }
      }

      if (musclePaths.isEmpty) continue;

      if (groupName == 'fullbody') {
        silhouetteGroup = MuscleGroup(
          id: id ?? 'fullbody',
          label: 'fullbody',
          displayName: 'Vücut Silüeti',
          targetMuscle: 'Tüm',
          paths: musclePaths,
        );
      } else if (_muscleMetadata.containsKey(groupName)) {
        final metadata = _muscleMetadata[groupName]!;
        interactiveGroups.add(MuscleGroup(
          id: id ?? groupName,
          label: groupName,
          displayName: metadata['name']!,
          targetMuscle: metadata['target']!,
          paths: musclePaths,
        ));
      }
    }

    return {
      'silhouette': silhouetteGroup,
      'muscles': interactiveGroups,
    };
  }
}
