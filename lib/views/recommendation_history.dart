import 'package:cloud_firestore/cloud_firestore.dart';

class RecommendationHistory {
  final String id;
  final List<String> selectedAromas;
  final String occasion;
  final String rangeUmur;
  final String gender;
  final String konsentrasi;
  final String ketahanan;
  final double harga;
  final List<Map<String, dynamic>> recommendations;
  final DateTime timestamp;

  RecommendationHistory({
    required this.id,
    required this.selectedAromas,
    required this.occasion,
    required this.rangeUmur,
    required this.gender,
    required this.konsentrasi,
    required this.ketahanan,
    required this.harga,
    required this.recommendations,
    required this.timestamp,
  });

  factory RecommendationHistory.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RecommendationHistory(
      id: doc.id,
      selectedAromas: List<String>.from(data['selectedAromas'] ?? []),
      occasion: data['occasion'] ?? '',
      rangeUmur: data['rangeUmur'] ?? '',
      gender: data['gender'] ?? '',
      konsentrasi: data['konsentrasi'] ?? '',
      ketahanan: data['ketahanan'] ?? '',
      harga: (data['harga'] ?? 0).toDouble(),
      recommendations: List<Map<String, dynamic>>.from(data['recommendations'] ?? []),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'selectedAromas': selectedAromas,
      'occasion': occasion,
      'rangeUmur': rangeUmur,
      'gender': gender,
      'konsentrasi': konsentrasi,
      'ketahanan': ketahanan,
      'harga': harga,
      'recommendations': recommendations,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}