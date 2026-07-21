import 'dart:convert';
import 'dart:math';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class FaceProfile {
  final String name;
  final List<double> descriptor;

  FaceProfile({required this.name, required this.descriptor});

  Map<String, dynamic> toJson() => {
        'name': name,
        'descriptor': descriptor,
      };

  factory FaceProfile.fromJson(Map<String, dynamic> map) {
    return FaceProfile(
      name: map['name'] as String,
      descriptor: (map['descriptor'] as List).map((e) => (e as num).toDouble()).toList(),
    );
  }
}

class FaceIdentityService {
  static const String _storageKey = 'known_face_profiles_v1';

  Future<void> saveProfile(FaceProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final profiles = await loadProfiles();
    profiles.removeWhere((p) => p.name.toLowerCase() == profile.name.toLowerCase());
    profiles.add(profile);
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<List<FaceProfile>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => FaceProfile.fromJson(e as Map<String, dynamic>)).toList();
  }

  List<double>? buildDescriptor({
    required img.Image image,
    required Face face,
  }) {
    final rect = face.boundingBox;
    final x = rect.left.round().clamp(0, image.width - 1);
    final y = rect.top.round().clamp(0, image.height - 1);
    final w = rect.width.round().clamp(1, image.width - x);
    final h = rect.height.round().clamp(1, image.height - y);

    if (w < 10 || h < 10) return null;

    final cropped = img.copyCrop(image, x: x, y: y, width: w, height: h);
    final resized = img.copyResize(cropped, width: 32, height: 32, interpolation: img.Interpolation.average);
    final gray = img.grayscale(resized);

    // 8x8 block average descriptor (64 dims)
    const int block = 4; // 32 / 8
    final List<double> descriptor = [];
    for (int by = 0; by < 8; by++) {
      for (int bx = 0; bx < 8; bx++) {
        double sum = 0;
        for (int yy = 0; yy < block; yy++) {
          for (int xx = 0; xx < block; xx++) {
            final px = bx * block + xx;
            final py = by * block + yy;
            final pixel = gray.getPixel(px, py);
            sum += pixel.r.toDouble();
          }
        }
        descriptor.add(sum / (block * block * 255.0));
      }
    }
    return _normalize(descriptor);
  }

  String? identify({
    required List<double> queryDescriptor,
    required List<FaceProfile> profiles,
    double threshold = 0.20,
  }) {
    String? bestName;
    double bestDistance = double.infinity;
    for (final p in profiles) {
      if (p.descriptor.length != queryDescriptor.length) continue;
      final d = _euclidean(p.descriptor, queryDescriptor);
      if (d < bestDistance) {
        bestDistance = d;
        bestName = p.name;
      }
    }
    if (bestName == null) return null;
    return bestDistance <= threshold ? bestName : null;
  }

  double _euclidean(List<double> a, List<double> b) {
    double sum = 0;
    for (int i = 0; i < a.length; i++) {
      final diff = a[i] - b[i];
      sum += diff * diff;
    }
    return sqrt(sum / a.length);
  }

  List<double> _normalize(List<double> v) {
    double norm = 0;
    for (final x in v) {
      norm += x * x;
    }
    norm = sqrt(norm);
    if (norm == 0) return v;
    return v.map((x) => x / norm).toList();
  }
}
