// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ggyme/features/anatomy/services/svg_parser.dart';

void main() {
  test('SVG Muscle Parser Test', () {
    // Read the SVG file from the assets/maps directory using standard File I/O
    final file = File('assets/maps/anatomi.svg');
    expect(file.existsSync(), isTrue, reason: 'anatomi.svg must exist in assets/maps/');

    final svgContent = file.readAsStringSync();
    expect(svgContent, isNotEmpty);

    final result = SvgMuscleParser.parseSvgString(svgContent);
    expect(result, isNotNull);
    
    // Check silhouette
    final MuscleGroup? silhouette = result['silhouette'];
    expect(silhouette, isNotNull, reason: 'Silhouette must be parsed');
    expect(silhouette!.label, equals('fullbody'));
    expect(silhouette.paths, isNotEmpty);
    print('Parsed silhouette successfully: ${silhouette.paths.length} paths');

    // Check muscles
    final List<MuscleGroup> muscles = result['muscles'];
    expect(muscles, isNotEmpty, reason: 'Muscle groups must be parsed');
    print('Parsed ${muscles.length} muscle groups successfully!');

    // Let's print out all parsed muscle groups
    for (var muscle in muscles) {
      print('Muscle Group: ID=${muscle.id}, Label=${muscle.label}, Name=${muscle.displayName}, Paths=${muscle.paths.length}');
    }

    // Verify some specific muscles exist
    final gogus = muscles.firstWhere((m) => m.label == 'gogus');
    expect(gogus, isNotNull);
    expect(gogus.displayName, equals('Göğüs'));
    expect(gogus.targetMuscle, equals('Göğüs'));

    final karin = muscles.firstWhere((m) => m.label == 'karınkası');
    expect(karin, isNotNull);
    expect(karin.displayName, equals('Karın'));
    expect(karin.targetMuscle, equals('Karın'));
  });
}
