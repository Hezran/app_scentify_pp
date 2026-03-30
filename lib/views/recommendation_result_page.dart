import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'detail_parfum_page.dart';
import 'dart:convert';
import 'kuesioner_page.dart';

class RecommendationResultPage extends StatefulWidget {
  final List<Map<String, dynamic>> recommendations;

  const RecommendationResultPage({super.key, required this.recommendations});

  @override
  State<RecommendationResultPage> createState() =>
      _RecommendationResultPageState();
}

class _RecommendationResultPageState extends State<RecommendationResultPage>
    with TickerProviderStateMixin {
  final user = FirebaseAuth.instance.currentUser;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();

    // Debug: Print semua keys dan values
    print('=== DEBUG RECOMMENDATIONS ===');
    for (var rec in widget.recommendations) {
      print('Parfum: ${rec['nama_parfum']}');
      print('All Keys: ${rec.keys.toList()}');
      rec.forEach((key, value) {
        if (key.toLowerCase().contains('aroma') ||
            key.toLowerCase().contains('note') ||
            key.toLowerCase().contains('scent')) {
          print('  $key: $value (type: ${value.runtimeType})');
        }
      });
      print('---');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          if (widget.recommendations.isEmpty)
            _buildEmptyState()
          else
            _buildRecommendationsList(),
        ],
      ),
    );
  }

  Future<bool> isFavorite(String idParfum) async {
    if (user == null) return false;
    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('favorites')
        .doc(idParfum);
    return (await favRef.get()).exists;
  }

  Future<void> toggleFavorite(Map<String, dynamic> parfum) async {
    if (user == null) {
      _showSnackBar('Silakan login terlebih dahulu', Colors.orange);
      return;
    }

    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('favorites')
        .doc(parfum['id_parfum'].toString());

    final doc = await favRef.get();
    if (doc.exists) {
      await favRef.delete();
      _showSnackBar('Dihapus dari favorit', Colors.orange);
    } else {
      // Tambahkan timestamp saat menyimpan
      final favoriteData = Map<String, dynamic>.from(parfum);
      favoriteData['timestamp'] = FieldValue.serverTimestamp();

      await favRef.set(favoriteData);
      _showSnackBar('Ditambahkan ke favorit', Colors.green);
    }
    setState(() {}); // Refresh icon
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<Map<String, dynamic>> _ensureFullParfumData(
    Map<String, dynamic> p,
  ) async {
    // Cek apakah data aroma lengkap
    final hasAromaData =
        (p['top_notes'] != null &&
            p['top_notes'].toString().isNotEmpty &&
            p['top_notes'].toString() != '[]') ||
        (p['middle_notes'] != null &&
            p['middle_notes'].toString().isNotEmpty &&
            p['middle_notes'].toString() != '[]') ||
        (p['base_notes'] != null &&
            p['base_notes'].toString().isNotEmpty &&
            p['base_notes'].toString() != '[]');

    final hasLinks =
        (p['website'] ?? '').toString().isNotEmpty ||
        (p['marketplace_links'] is List &&
            (p['marketplace_links'] as List).isNotEmpty);

    // Jika data tidak lengkap, fetch dari Firestore
    if (!hasLinks || !hasAromaData) {
      try {
        final snap =
            await FirebaseFirestore.instance
                .collection('parfums')
                .where('id_parfum', isEqualTo: p['id_parfum'])
                .limit(1)
                .get();
        if (snap.docs.isNotEmpty) {
          // Merge data Firestore dengan data existing, prioritaskan Firestore untuk field yang kosong
          final firestoreData = snap.docs.first.data();
          p = _mergeParfumData(p, firestoreData);
        }
      } catch (e) {
        print('Fetch Firestore gagal: $e');
      }
    }
    return _prepareParfumData(p);
  }

  // Helper untuk merge data, prioritaskan data yang tidak kosong
  Map<String, dynamic> _mergeParfumData(
    Map<String, dynamic> original,
    Map<String, dynamic> firestoreData,
  ) {
    final merged = Map<String, dynamic>.from(original);

    // List field yang perlu di-merge
    final fieldsToMerge = [
      'top_notes',
      'middle_notes',
      'base_notes',
      'aroma',
      'website',
      'marketplace_links',
      'offline_store',
      'description',
      'image_url',
    ];

    for (final field in fieldsToMerge) {
      final originalValue = original[field];
      final firestoreValue = firestoreData[field];

      // Gunakan data Firestore jika original kosong
      if (_isEmpty(originalValue) && !_isEmpty(firestoreValue)) {
        merged[field] = firestoreValue;
      }
    }

    return merged;
  }

  // Helper untuk cek apakah value kosong
  bool _isEmpty(dynamic value) {
    if (value == null) return true;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ||
          trimmed == '[]' ||
          trimmed.toLowerCase() == 'null';
    }
    if (value is List) return value.isEmpty;
    return false;
  }

  Map<String, dynamic> _prepareParfumData(Map<String, dynamic> parfum) {
    final prepared = Map<String, dynamic>.from(parfum);

    dynamic firstNonNull(List<String> keys) {
      for (final k in keys) {
        if (parfum[k] != null &&
            parfum[k].toString().trim().isNotEmpty &&
            parfum[k].toString() != '[]' &&
            parfum[k].toString().toLowerCase() != 'null') {
          return parfum[k];
        }
      }
      return null;
    }

    prepared['aroma'] = firstNonNull(['aroma', 'all_aroma']) ?? '';

    // Normalisasi list link
    dynamic normList(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw;
      final s = raw.toString();
      if (s.startsWith('[')) {
        try {
          return (jsonDecode(s) as List).map((e) => e.toString()).toList();
        } catch (_) {}
      }
      return s
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    prepared['marketplace_links'] = normList(parfum['marketplace_links']);
    prepared['offline_store'] = normList(parfum['offline_store']);

    return prepared;
  }

  // Helper untuk format harga dengan benar
  String _formatPrice(dynamic price) {
    if (price == null) return '0';

    double numPrice;
    if (price is num) {
      numPrice = price.toDouble();
    } else if (price is String) {
      final cleanedValue = price.replaceAll(RegExp(r'[^0-9.]'), '');
      numPrice = double.tryParse(cleanedValue) ?? 0.0;
    } else {
      return '0';
    }

    if (numPrice == 0) return '0';

    String priceStr = numPrice.toStringAsFixed(0);
    return priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 160,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF800000),
      foregroundColor: Colors.white,
      elevation: 0,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed:
                () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const QuestionnairePage()),
                ),
            tooltip: 'Quiz Ulang',
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF800000), Color(0xFFB71C1C)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 50, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rekomendasi Parfum',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${widget.recommendations.length} parfum cocok untuk Anda',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(32),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF800000).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.search_off,
                    size: 48,
                    color: const Color(0xFF800000).withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Tidak Ada Rekomendasi',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Maaf, tidak ada parfum yang cocok dengan preferensi Anda. Coba ubah kriteria pencarian.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed:
                      () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const QuestionnairePage(),
                        ),
                      ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF800000),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationsList() {
    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300 + (index * 100)),
              curve: Curves.easeOutBack,
              child: _buildParfumCard(widget.recommendations[index], index),
            ),
          );
        }, childCount: widget.recommendations.length),
      ),
    );
  }

  Widget _buildParfumCard(Map<String, dynamic> parfum, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            final full = await _ensureFullParfumData(parfum);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DetailParfumPage(parfum: full)),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildParfumImage(parfum),
                const SizedBox(width: 16),
                Expanded(child: _buildParfumInfo(parfum)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParfumImage(Map<String, dynamic> parfum) {
    return Stack(
      children: [
        Hero(
          tag: 'parfum_${parfum['id_parfum']}_recommendation',
          child: Container(
            width: 85,
            height: 110,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                parfum['image_url'] ?? '',
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) => Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.grey[200]!, Colors.grey[300]!],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.local_florist,
                            size: 28,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'No Image',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
            ),
          ),
        ),
        // Ranking badge
        Positioned(
          top: -2,
          left: -2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF800000),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF800000).withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              '#${widget.recommendations.indexOf(parfum) + 1}',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParfumInfo(Map<String, dynamic> parfum) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF800000).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      parfum['merk_parfum'] ?? '-',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF800000),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    parfum['nama_parfum'] ?? '-',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FutureBuilder<bool>(
              future: isFavorite(parfum['id_parfum'].toString()),
              builder: (context, snapshot) {
                final isFav = snapshot.data ?? false;
                return GestureDetector(
                  onTap: () => toggleFavorite(parfum),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color:
                          isFav
                              ? Colors.red.withOpacity(0.1)
                              : Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? Colors.red : Colors.grey[500],
                      size: 18,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Price
        if (parfum['harga'] != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF800000).withOpacity(0.08),
                  const Color(0xFF800000).withOpacity(0.03),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF800000).withOpacity(0.15),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sell, size: 12, color: const Color(0xFF800000)),
                const SizedBox(width: 4),
                Text(
                  'Rp ${_formatPrice(parfum['harga'])}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF800000),
                  ),
                ),
              ],
            ),
          ),

        // Aroma Notes Preview
        _buildAromaNotesPreview(parfum),

        // Description
        Text(
          parfum['description'] ?? 'Tidak ada deskripsi tersedia.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: Colors.grey[600],
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),

        // Action Row
        Row(
          children: [
            if (parfum['match_percentage'] != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified, size: 12, color: Colors.green[700]),
                    const SizedBox(width: 4),
                    Text(
                      '${parfum['match_percentage']}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            ElevatedButton(
              onPressed: () async {
                final full = await _ensureFullParfumData(parfum);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailParfumPage(parfum: full),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat Detail',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 14),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Widget untuk preview aroma notes - diperbaiki
  Widget _buildAromaNotesPreview(Map<String, dynamic> parfum) {
    // Debug print untuk parfum ini
    print('Building aroma for: ${parfum['nama_parfum']}');

    // Parse notes dengan helper - coba berbagai kemungkinan nama field
    final topNotes = _parseNotesToList(
      parfum['top_notes'] ?? parfum['topNotes'] ?? parfum['top_note'],
    );
    final middleNotes = _parseNotesToList(
      parfum['middle_notes'] ??
          parfum['middleNotes'] ??
          parfum['middle_note'] ??
          parfum['heart_notes'],
    );
    final baseNotes = _parseNotesToList(
      parfum['base_notes'] ?? parfum['baseNotes'] ?? parfum['base_note'],
    );

    print('  Top: $topNotes');
    print('  Middle: $middleNotes');
    print('  Base: $baseNotes');

    // Jika tidak ada notes spesifik, gunakan aroma generic
    if (topNotes.isEmpty && middleNotes.isEmpty && baseNotes.isEmpty) {
      // Coba berbagai kemungkinan nama field untuk aroma
      final aromaList = _getAromaList(
        parfum['aroma'] ??
            parfum['all_aroma'] ??
            parfum['aromas'] ??
            parfum['scent'] ??
            parfum['fragrance'] ??
            parfum['notes'],
      );

      print('  Aroma fallback: $aromaList');

      if (aromaList.isNotEmpty) {
        return Column(
          children: [
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children:
                    aromaList
                        .take(4)
                        .map(
                          (aroma) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.grey[300]!,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              aroma.trim(),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      }
      return const SizedBox.shrink();
    }

    // Gabungkan notes untuk preview
    final notesToShow = <String>[];
    notesToShow.addAll(topNotes.take(2));
    notesToShow.addAll(middleNotes.take(1));
    notesToShow.addAll(baseNotes.take(1));

    if (notesToShow.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children:
                notesToShow
                    .take(4)
                    .map(
                      (note) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.blue[200]!,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          note.trim(),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.blue[700],
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  // Helper untuk parse notes ke List<String>
  List<String> _parseNotesToList(dynamic raw) {
    if (raw == null) return [];

    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
          .toList();
    }

    if (raw is String) {
      final s = raw.trim();
      if (s.isEmpty || s == '[]' || s.toLowerCase() == 'null') return [];

      // Coba parse sebagai JSON array
      if (s.startsWith('[')) {
        try {
          final decoded = jsonDecode(s);
          if (decoded is List) {
            return decoded
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        } catch (_) {
          // Fallback: hapus brackets dan parse manual
          final cleaned = s
              .replaceAll('[', '')
              .replaceAll(']', '')
              .replaceAll('"', '')
              .replaceAll("'", '');
          return cleaned
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }

      // Parse sebagai comma-separated string
      return s
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return [];
  }

  List<String> _getAromaList(dynamic aroma) {
    if (aroma == null) return [];

    if (aroma is String) {
      final s = aroma.trim();
      if (s.isEmpty || s == '[]' || s.toLowerCase() == 'null') return [];

      // Coba parse sebagai JSON array
      if (s.startsWith('[')) {
        try {
          final decoded = jsonDecode(s);
          if (decoded is List) {
            return decoded
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        } catch (_) {}
      }

      return s
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (aroma is List) {
      return aroma
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }
}
