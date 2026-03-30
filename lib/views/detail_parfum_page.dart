import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';

class DetailParfumPage extends StatefulWidget {
  final Map<String, dynamic> parfum;

  const DetailParfumPage({super.key, required this.parfum});

  @override
  State<DetailParfumPage> createState() => _DetailParfumPageState();
}

class _DetailParfumPageState extends State<DetailParfumPage>
    with TickerProviderStateMixin {
  bool showFullDesc = false;
  double _currentRating = 5;
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Controller untuk review - dipindah ke state agar persist
  late TextEditingController _reviewController;
  final FocusNode _reviewFocusNode = FocusNode();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();

    // Debug: Print parfum data untuk melihat field yang tersedia
    print('DetailParfumPage received data:');
    print('Top Notes: ${widget.parfum['top_notes']}');
    print('Middle Notes: ${widget.parfum['middle_notes']}');
    print('Base Notes: ${widget.parfum['base_notes']}');
    print('Aroma: ${widget.parfum['aroma']}');
    print('All fields: ${widget.parfum.keys.toList()}');
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _reviewController.dispose();
    _reviewFocusNode.dispose();
    super.dispose();
  }

  // Method untuk menutup keyboard
  void _dismissKeyboard() {
    _reviewFocusNode.unfocus();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final parfum = widget.parfum;
    final screenWidth = MediaQuery.of(context).size.width;
    final String desc = parfum['description'] ?? '-';

    return GestureDetector(
      // Tutup keyboard saat tap di luar TextField
      onTap: _dismissKeyboard,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        // Agar layout tidak terganggu keyboard
        resizeToAvoidBottomInset: true,
        body: CustomScrollView(
          // Keyboard dismiss saat scroll
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            _buildSliverAppBar(parfum, screenWidth),
            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(parfum),
                        const SizedBox(height: 32),
                        _buildInfoCards(parfum),
                        const SizedBox(height: 32),
                        _buildDescription(desc),
                        const SizedBox(height: 32),
                        _buildAromaSection(parfum),
                        const SizedBox(height: 32),
                        _buildActionSection(parfum),
                        const SizedBox(height: 40),
                        _buildReviews(parfum['id_parfum'].toString()),
                        // Extra padding untuk keyboard
                        SizedBox(
                          height:
                              MediaQuery.of(context).viewInsets.bottom > 0
                                  ? 120
                                  : 0,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(Map<String, dynamic> parfum, double screenWidth) {
    return SliverAppBar(
      expandedHeight: screenWidth * 0.8,
      floating: false,
      pinned: true,
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF800000),
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0xFFF5F5F5)],
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Hero(
                  tag: 'parfum_${parfum['id_parfum']}',
                  child: Container(
                    margin: const EdgeInsets.all(40),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Image.network(
                        parfum['image_url'] ?? '',
                        fit: BoxFit.cover,
                        errorBuilder:
                            (c, e, s) => Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(32),
                              ),
                              child: Icon(
                                Icons.local_florist,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                            ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(top: 60, right: 20, child: _buildFavoriteButton()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteButton() {
    return FutureBuilder<bool>(
      future: isFavorite(),
      builder: (context, snapshot) {
        final fav = snapshot.data ?? false;
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: toggleFavorite,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  fav ? Icons.favorite : Icons.favorite_border,
                  color: fav ? Colors.red : Colors.grey[600],
                  size: 24,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(Map<String, dynamic> parfum) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Brand badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF800000).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF800000).withOpacity(0.3)),
          ),
          child: Text(
            parfum['merk_parfum'] ?? '-',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF800000),
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          parfum['nama_parfum'] ?? '-',
          style: GoogleFonts.playfairDisplay(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        // Price section
        _buildPriceSection(parfum),
        const SizedBox(height: 16),
        _buildRatingDisplay(),
      ],
    );
  }

  Widget _buildPriceSection(Map<String, dynamic> parfum) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF800000).withOpacity(0.08),
            const Color(0xFF800000).withOpacity(0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF800000).withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF800000).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.sell, color: const Color(0xFF800000), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Harga',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatRupiah(parfum['harga']),
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF800000),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper untuk parse dan format harga
  String _formatRupiah(dynamic price) {
    if (price == null) return 'Harga tidak tersedia';

    double numPrice;
    if (price is num) {
      numPrice = price.toDouble();
    } else if (price is String) {
      final cleanedValue = price.replaceAll(RegExp(r'[^0-9.]'), '');
      numPrice = double.tryParse(cleanedValue) ?? 0.0;
    } else {
      return 'Harga tidak tersedia';
    }

    if (numPrice == 0) return 'Harga tidak tersedia';

    String priceStr = numPrice.toStringAsFixed(0);
    final result = priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'Rp $result';
  }

  Widget _buildRatingDisplay() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('reviews')
              .where(
                'parfum_id',
                isEqualTo: widget.parfum['id_parfum'].toString(),
              )
              .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Row(
            children: [
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    Icons.star_border,
                    color: Colors.grey[400],
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Belum ada rating',
                style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          );
        }

        final reviews = snapshot.data!.docs;
        final totalRating = reviews.fold<double>(
          0,
          (sum, doc) =>
              sum + ((doc.data() as Map<String, dynamic>)['rating'] ?? 0),
        );
        final avgRating = totalRating / reviews.length;

        return Row(
          children: [
            Row(
              children: List.generate(
                5,
                (index) => Icon(
                  index < avgRating ? Icons.star : Icons.star_border,
                  color: Colors.amber[600],
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${avgRating.toStringAsFixed(1)} (${reviews.length} ulasan)',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoCards(Map<String, dynamic> parfum) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.info_outline, color: const Color(0xFF800000), size: 20),
            const SizedBox(width: 8),
            Text(
              'Informasi Produk',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  Icons.wc,
                  'Gender',
                  parfum['gender'] ?? '-',
                  Colors.purple,
                ),
              ),
              _buildVerticalDivider(),
              Expanded(
                child: _buildInfoItem(
                  Icons.opacity,
                  'Konsentrasi',
                  parfum['konsentrasi'] ?? '-',
                  Colors.blue,
                ),
              ),
              _buildVerticalDivider(),
              Expanded(
                child: _buildInfoItem(
                  Icons.straighten,
                  'Ukuran',
                  '${parfum['ukuran'] ?? '-'} ml',
                  Colors.teal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 50, width: 1, color: Colors.grey[200]);
  }

  Widget _buildInfoItem(
    IconData icon,
    String title,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDescription(String desc) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                color: const Color(0xFF800000),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Deskripsi',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            desc,
            maxLines: showFullDesc ? null : 4,
            overflow:
                showFullDesc ? TextOverflow.visible : TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 15,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
          if (desc.length > 100) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                setState(() {
                  showFullDesc = !showFullDesc;
                });
              },
              child: Text(
                showFullDesc ? 'Sembunyikan' : 'Baca Selengkapnya',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF800000),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // === Tambahan: helper parsing notes ===
  List<String> _parseNotes(dynamic raw) {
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
      final cleaned = s.replaceAll('[', '').replaceAll(']', '');
      return cleaned
          .split(RegExp(r','))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  // Helper function untuk parsing links (marketplace dan offline store)
  List<String> _parseLinks(dynamic rawLinks) {
    if (rawLinks == null) return [];

    if (rawLinks is List) {
      return rawLinks
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty && e != 'null')
          .toList();
    }

    if (rawLinks is String) {
      String cleaned = rawLinks.trim();
      if (cleaned.isEmpty || cleaned == '[]' || cleaned == 'null') return [];

      // Parse JSON
      if (cleaned.startsWith('[')) {
        try {
          final decoded = json.decode(cleaned);
          if (decoded is List) {
            return decoded
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        } catch (_) {}

        // Fallback - hapus brackets dan quotes
        cleaned = cleaned.replaceAll(
          RegExp(
            r'[\[\]"'
            "'"
            r']',
          ),
          '',
        );
      }

      return cleaned
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  Widget _buildAromaSection(Map<String, dynamic> parfum) {
    final top = _parseNotes(parfum['top_notes']);
    final mid = _parseNotes(parfum['middle_notes']);
    final base = _parseNotes(parfum['base_notes']);

    if (top.isNotEmpty || mid.isNotEmpty || base.isNotEmpty) {
      return _buildStructuredAromaNotes(top, mid, base);
    }

    final aromaList = _getAromaList(parfum['aroma'] ?? '');
    if (aromaList.isEmpty) return const SizedBox.shrink();
    return _buildGenericAromaNotes(aromaList);
  }

  // Ubah signature: sekarang terima List<String>
  Widget _buildStructuredAromaNotes(
    List<String> top,
    List<String> mid,
    List<String> base,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_florist,
                color: const Color(0xFF800000),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Fragrance Notes',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (top.isNotEmpty) ...[
            _buildNoteCategory(
              'Top Notes',
              top,
              Colors.yellow[100]!,
              Colors.yellow[700]!,
              Icons.wb_sunny_outlined,
            ),
            const SizedBox(height: 20),
          ],
          if (mid.isNotEmpty) ...[
            _buildNoteCategory(
              'Heart Notes',
              mid,
              Colors.pink[100]!,
              Colors.pink[700]!,
              Icons.favorite_border,
            ),
            const SizedBox(height: 20),
          ],
          if (base.isNotEmpty)
            _buildNoteCategory(
              'Base Notes',
              base,
              Colors.brown[100]!,
              Colors.brown[700]!,
              Icons.foundation,
            ),
        ],
      ),
    );
  }

  // Param kedua diganti jadi List<String>
  Widget _buildNoteCategory(
    String title,
    List<String> notes,
    Color bgColor,
    Color textColor,
    IconData icon,
  ) {
    if (notes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: textColor, size: 16),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              notes
                  .map(
                    (n) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: textColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        n,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildGenericAromaNotes(List<String> aromaList) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_florist,
                color: const Color(0xFF800000),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Aroma Notes',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: aromaList.map((aroma) => _buildAromaChip(aroma)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAromaChip(String aroma) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF800000).withOpacity(0.1),
            const Color(0xFF800000).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: const Color(0xFF800000).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Text(
        aroma,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF800000),
        ),
      ),
    );
  }

  List<String> _getAromaList(dynamic aroma) {
    if (aroma is String && aroma.isNotEmpty) {
      return aroma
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

  Widget _buildActionSection(Map<String, dynamic> parfum) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parfum['website'] != null &&
            parfum['website'].toString().isNotEmpty)
          _buildWebsiteSection(parfum),
        if (parfum['marketplace_links'] != null &&
            parfum['marketplace_links'].toString().isNotEmpty) ...[
          const SizedBox(height: 24),
          _buildMarketplaceSection(parfum),
        ],
        if (parfum['offline_store'] != null &&
            parfum['offline_store'].toString().isNotEmpty) ...[
          const SizedBox(height: 24),
          _buildOfflineStoreSection(parfum),
        ],
      ],
    );
  }

  Widget _buildWebsiteSection(Map<String, dynamic> parfum) {
    return _buildActionCard(
      title: 'Website Resmi',
      icon: Icons.language,
      children: [
        _buildActionButton(
          icon: Icons.link,
          label: 'Kunjungi Website',
          onPressed: () => _launchUrl(parfum['website']),
          isPrimary: true,
        ),
      ],
    );
  }

  Widget _buildMarketplaceSection(Map<String, dynamic> parfum) {
    List<String> links = _parseLinks(parfum['marketplace_links']);
    if (links.isEmpty) return const SizedBox.shrink();

    return _buildActionCard(
      title: 'Beli Online',
      icon: Icons.shopping_cart,
      children:
          links
              .map(
                (link) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildActionButton(
                    icon: Icons.shopping_bag,
                    label: _getMarketplaceName(link),
                    onPressed: () => _launchUrl(link),
                    isPrimary: false,
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildOfflineStoreSection(Map<String, dynamic> parfum) {
    List<String> stores = _parseLinks(parfum['offline_store']);
    if (stores.isEmpty) return const SizedBox.shrink();

    return _buildActionCard(
      title: 'Toko Offline',
      icon: Icons.store,
      children:
          stores
              .map(
                (store) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: const Color(0xFF800000),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            store,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildActionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF800000), size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? const Color(0xFF800000) : Colors.white,
          foregroundColor: isPrimary ? Colors.white : const Color(0xFF800000),
          elevation: isPrimary ? 2 : 0,
          side:
              isPrimary
                  ? null
                  : BorderSide(color: const Color(0xFF800000).withOpacity(0.3)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }

  String _getMarketplaceName(String url) {
    if (url.contains('tokopedia')) return 'Tokopedia';
    if (url.contains('shopee')) return 'Shopee';
    if (url.contains('bukalapak')) return 'Bukalapak';
    if (url.contains('blibli')) return 'Blibli';
    if (url.contains('lazada')) return 'Lazada';
    return 'Marketplace';
  }

  Future<void> _launchUrl(String url) async {
    String cleanUrl = url.trim();
    if (!cleanUrl.startsWith('http')) cleanUrl = 'https://$cleanUrl';

    final uri = Uri.tryParse(cleanUrl);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat membuka link')),
          );
        }
      }
    }
  }

  Widget _buildReviews(String parfumId) {
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.reviews, color: const Color(0xFF800000), size: 22),
                const SizedBox(width: 8),
                Text(
                  'Ulasan Pengguna',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (user == null)
              _buildLoginPrompt()
            else ...[
              _buildReviewForm(parfumId),
              const SizedBox(height: 24),
              _buildReviewsList(parfumId, user),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.login, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Silakan login untuk melihat dan menulis ulasan',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewForm(String parfumId) {
    final user = FirebaseAuth.instance.currentUser!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.grey[300],
                backgroundImage:
                    user.photoURL != null ? NetworkImage(user.photoURL!) : null,
                child:
                    user.photoURL == null
                        ? Icon(Icons.person, color: Colors.grey[600], size: 18)
                        : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tulis Ulasan Anda',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              // Tombol untuk clear draft
              if (_reviewController.text.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.clear, color: Colors.grey[500], size: 20),
                  onPressed: () {
                    setState(() {
                      _reviewController.clear();
                      _currentRating = 5;
                    });
                  },
                  tooltip: 'Hapus draft',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Rating:',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          // Rating stars dengan StatefulBuilder
          StatefulBuilder(
            builder:
                (context, setRatingState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (index) {
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setRatingState(() {
                                _currentRating = (index + 1).toDouble();
                              });
                              setState(() {}); // Update parent juga
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              alignment: Alignment.center,
                              child: Icon(
                                index < _currentRating
                                    ? Icons.star
                                    : Icons.star_border,
                                color:
                                    index < _currentRating
                                        ? Colors.amber[600]
                                        : Colors.grey[400],
                                size: 28,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber[50],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.amber[200]!),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              color: Colors.amber[700],
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_currentRating.toInt()}/5',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber[800],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
          ),
          const SizedBox(height: 20),
          // TextField dengan controller yang persist
          TextField(
            controller: _reviewController,
            focusNode: _reviewFocusNode,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            onChanged: (value) {
              // Trigger rebuild untuk menampilkan tombol clear
              setState(() {});
            },
            onSubmitted: (_) {
              // Tutup keyboard saat tekan done
              _dismissKeyboard();
            },
            decoration: InputDecoration(
              hintText: 'Bagikan pengalaman Anda dengan parfum ini...',
              hintStyle: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.grey[500],
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF800000)),
              ),
              contentPadding: const EdgeInsets.all(16),
              // Tombol untuk tutup keyboard di dalam TextField
              suffixIcon:
                  _reviewFocusNode.hasFocus
                      ? IconButton(
                        icon: Icon(
                          Icons.keyboard_hide,
                          color: Colors.grey[500],
                        ),
                        onPressed: _dismissKeyboard,
                        tooltip: 'Tutup keyboard',
                      )
                      : null,
            ),
          ),
          const SizedBox(height: 16),
          // Info draft tersimpan
          if (_reviewController.text.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700], size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Draft tersimpan otomatis',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.blue[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          // Row dengan tombol Tutup Keyboard dan Submit
          Row(
            children: [
              // Tombol tutup keyboard (hanya tampil saat keyboard aktif)
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey[700],
                    side: BorderSide(color: Colors.grey[300]!),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.keyboard_hide, size: 18),
                  label: Text(
                    'Tutup Keyboard',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onPressed: _dismissKeyboard,
                ),
              ),
              const SizedBox(width: 12),
              // Tombol Submit
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF800000),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    disabledBackgroundColor: Colors.grey[300],
                  ),
                  icon:
                      _isSubmitting
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                          : const Icon(Icons.send, size: 18),
                  label: Text(
                    _isSubmitting ? 'Mengirim...' : 'Kirim Ulasan',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed:
                      _isSubmitting ? null : () => _submitReview(parfumId),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsList(String parfumId, User user) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('reviews')
              .where('parfum_id', isEqualTo: parfumId)
              .orderBy('timestamp', descending: true)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final reviews = snapshot.data!.docs;
        if (reviews.isEmpty) {
          return _buildEmptyState();
        }

        return Column(
          children: reviews.map((doc) => _buildReviewCard(doc, user)).toList(),
        );
      },
    );
  }

  Widget _buildReviewCard(DocumentSnapshot doc, User currentUser) {
    final data = doc.data() as Map<String, dynamic>;
    final isMyReview = data['user_id'] == currentUser.uid;
    final rating = (data['rating'] ?? 0).toDouble();
    final timestamp = data['timestamp'] as Timestamp?;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMyReview ? Colors.blue[50] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMyReview ? Colors.blue[200]! : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey[300],
                backgroundImage:
                    data['user_photo'] != null
                        ? NetworkImage(data['user_photo'])
                        : null,
                child:
                    data['user_photo'] == null
                        ? Icon(Icons.person, color: Colors.grey[600], size: 22)
                        : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                data['user_name'] ?? 'User',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isMyReview) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Anda',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(5, (index) {
                                return Icon(
                                  index < rating
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber[600],
                                  size: 16,
                                );
                              }),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${rating.toInt()}/5',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[600],
                              ),
                            ),
                            const Spacer(),
                            if (timestamp != null)
                              Flexible(
                                child: Text(
                                  _formatTimestamp(timestamp),
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.grey[500],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isMyReview)
                PopupMenuButton(
                  icon: Icon(
                    Icons.more_vert,
                    color: Colors.grey[600],
                    size: 18,
                  ),
                  itemBuilder:
                      (context) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete,
                                color: Colors.red[600],
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              const Text('Hapus'),
                            ],
                          ),
                        ),
                      ],
                  onSelected: (value) {
                    if (value == 'delete') {
                      _deleteReview(doc);
                    }
                  },
                ),
            ],
          ),
          if (data['comment'] != null &&
              data['comment'].toString().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              data['comment'],
              style: GoogleFonts.inter(
                fontSize: 15,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline, color: Colors.grey[400], size: 48),
          const SizedBox(height: 12),
          Text(
            'Belum ada ulasan',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Jadilah yang pertama memberikan ulasan untuk parfum ini',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Terjadi kesalahan: $error',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.red[700]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReview(String parfumId) async {
    if (_reviewController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Silakan tulis komentar Anda',
            style: GoogleFonts.inter(),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Tutup keyboard sebelum submit
    _dismissKeyboard();

    setState(() {
      _isSubmitting = true;
    });

    final user = FirebaseAuth.instance.currentUser!;

    try {
      await FirebaseFirestore.instance.collection('reviews').add({
        'parfum_id': parfumId,
        'user_id': user.uid,
        'user_name': user.displayName ?? 'User',
        'user_photo': user.photoURL,
        'rating': _currentRating,
        'comment': _reviewController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Clear form setelah berhasil
      _reviewController.clear();
      setState(() {
        _currentRating = 5;
        _isSubmitting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Ulasan berhasil dikirim!',
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gagal mengirim ulasan: $e',
                    style: GoogleFonts.inter(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (diff.inDays > 0) {
      return '${diff.inDays} hari lalu';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} menit lalu';
    } else {
      return 'Baru saja';
    }
  }

  Future<void> _deleteReview(DocumentSnapshot doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Hapus Ulasan',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            content: Text(
              'Yakin ingin menghapus ulasan ini?',
              style: GoogleFonts.inter(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  'Batal',
                  style: GoogleFonts.inter(color: Colors.grey[600]),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'Hapus',
                  style: GoogleFonts.inter(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      await doc.reference.delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ulasan berhasil dihapus',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> toggleFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(widget.parfum['id_parfum'].toString());

    final doc = await favRef.get();
    if (doc.exists) {
      await favRef.delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Dihapus dari favorit',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } else {
      // Tambahkan timestamp saat menyimpan
      final favoriteData = Map<String, dynamic>.from(widget.parfum);
      favoriteData['timestamp'] = FieldValue.serverTimestamp();

      await favRef.set(favoriteData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ditambahkan ke favorit',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<bool> isFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(widget.parfum['id_parfum'].toString());
    return (await favRef.get()).exists;
  }
}
