import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'detail_parfum_page.dart';

class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key});

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage>
    with TickerProviderStateMixin {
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
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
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

  Future<void> _confirmDelete(
    DocumentReference docRef,
    String parfumName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.delete_outline, color: Colors.red[600], size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hapus Favorit',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Yakin ingin menghapus "$parfumName" dari favorit?',
              style: GoogleFonts.inter(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Batal',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Hapus',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await docRef.delete();
      if (mounted) {
        _showSnackBar('Dihapus dari favorit', Colors.orange);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    print('Current user: ${user?.uid}'); // Debug log

    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        body: _buildLoginPrompt(),
      );
    }

    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites');

    print(
      'Favorites collection path: users/${user.uid}/favorites',
    ); // Debug log

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: _buildContent(favRef),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF800000),
      foregroundColor: Colors.white,
      elevation: 0,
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
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Icon(Icons.favorite, color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'Parfum Favorit',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Koleksi parfum pilihan Anda',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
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
                Icons.login,
                size: 48,
                color: const Color(0xFF800000),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Login Diperlukan',
              style: GoogleFonts.playfairDisplay(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Silakan login terlebih dahulu untuk melihat daftar parfum favorit Anda.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
            // Hapus tombol "Kembali"
          ],
        ),
      ),
    );
  }

  Widget _buildContent(CollectionReference favRef) {
    return StreamBuilder<QuerySnapshot>(
      stream: favRef.snapshots(), // Hapus orderBy untuk sementara
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.hasError) {
          print('Error loading favorites: ${snapshot.error}');
          return _buildErrorState();
        }

        final docs = snapshot.data?.docs ?? [];
        print('Found ${docs.length} favorite documents'); // Debug log

        if (docs.isEmpty) {
          return _buildEmptyState();
        }

        // Sort di client side jika ada timestamp
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;

          final aTimestamp = aData['timestamp'] as Timestamp?;
          final bTimestamp = bData['timestamp'] as Timestamp?;

          if (aTimestamp != null && bTimestamp != null) {
            return bTimestamp.compareTo(aTimestamp);
          } else if (aTimestamp != null) {
            return -1;
          } else if (bTimestamp != null) {
            return 1;
          }
          return 0;
        });

        return _buildFavoritesList(docs);
      },
    );
  }

  Widget _buildLoadingState() {
    return Container(
      height: 400,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF800000)),
            const SizedBox(height: 16),
            Text(
              'Memuat favorit...',
              style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Gagal memuat daftar favorit. Silakan coba lagi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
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
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF800000).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_border,
              size: 64,
              color: const Color(0xFF800000).withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Belum Ada Favorit',
            style: GoogleFonts.playfairDisplay(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mulai tambahkan parfum ke favorit Anda dengan menekan ikon ❤️ pada parfum yang disukai.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          // Hapus tombol "Jelajahi Parfum" karena sudah ada navbar
        ],
      ),
    );
  }

  Widget _buildFavoritesList(List<QueryDocumentSnapshot> docs) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header dengan jumlah favorit
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF800000).withOpacity(0.1),
                  const Color(0xFF800000).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF800000).withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.favorite, color: const Color(0xFF800000), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${docs.length} parfum dalam favorit',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF800000),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF800000),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${docs.length}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // List parfum favorit
          ...docs.asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            return AnimatedContainer(
              duration: Duration(milliseconds: 300 + (index * 100)),
              curve: Curves.easeOutBack,
              child: _buildFavoriteCard(doc, index),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(QueryDocumentSnapshot doc, int index) {
    final parfum = doc.data() as Map<String, dynamic>;

    // Debug logging
    print('Favorite card data: ${parfum.keys}');
    print('Parfum name: ${parfum['nama_parfum']}');
    print('Parfum ID: ${parfum['id_parfum']}');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Dismissible(
        key: Key(doc.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.red,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.delete, color: Colors.white, size: 32),
              const SizedBox(height: 4),
              Text(
                'Hapus',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        onDismissed: (direction) async {
          await doc.reference.delete();
          _showSnackBar('Dihapus dari favorit', Colors.orange);
        },
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _navigateToDetail(parfum),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildParfumImage(parfum),
                  const SizedBox(width: 20),
                  Expanded(child: _buildParfumInfo(parfum, doc)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Method baru untuk navigasi dengan fetch data terbaru
  Future<void> _navigateToDetail(Map<String, dynamic> favoriteParfum) async {
    // Tampilkan loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Color(0xFF800000)),
                  const SizedBox(height: 16),
                  Text(
                    'Memuat detail parfum...',
                    style: GoogleFonts.inter(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
    );

    try {
      // Coba fetch data terbaru dari database utama
      final parfumId = favoriteParfum['id_parfum'];
      Map<String, dynamic> latestParfum = favoriteParfum;

      if (parfumId != null) {
        // Cari di collection 'parfums' berdasarkan id_parfum
        final querySnapshot =
            await FirebaseFirestore.instance
                .collection('parfums')
                .where('id_parfum', isEqualTo: parfumId)
                .limit(1)
                .get();

        if (querySnapshot.docs.isNotEmpty) {
          latestParfum = querySnapshot.docs.first.data();
          print('Fetched latest parfum data from database');
        } else {
          // Fallback: coba dengan document ID
          final docSnapshot =
              await FirebaseFirestore.instance
                  .collection('parfums')
                  .doc(parfumId.toString())
                  .get();

          if (docSnapshot.exists) {
            latestParfum = docSnapshot.data()!;
            print('Fetched latest parfum data by doc ID');
          } else {
            print('Using cached favorite data (parfum not found in database)');
          }
        }
      }

      // Tutup loading dialog
      if (mounted) Navigator.pop(context);

      // Navigasi ke detail page dengan data terbaru
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailParfumPage(parfum: latestParfum),
          ),
        );
      }
    } catch (e) {
      // Tutup loading dialog
      if (mounted) Navigator.pop(context);

      print('Error fetching latest parfum: $e');

      // Fallback: gunakan data dari favorites
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailParfumPage(parfum: favoriteParfum),
          ),
        );
      }
    }
  }

  Widget _buildParfumImage(Map<String, dynamic> parfum) {
    return Hero(
      tag: 'parfum_${parfum['id_parfum']}_favorite',
      child: Container(
        width: 80,
        height: 100,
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
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_florist,
                        size: 24,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No Image',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildParfumInfo(
    Map<String, dynamic> parfum,
    QueryDocumentSnapshot doc,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Brand
        Text(
          parfum['merk_parfum'] ?? '-',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF800000),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),

        // Name
        Text(
          parfum['nama_parfum'] ?? '-',
          style: GoogleFonts.playfairDisplay(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            height: 1.2,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),

        // Price (jika ada)
        if (parfum['harga'] != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF800000).withOpacity(0.1),
                  const Color(0xFF800000).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF800000).withOpacity(0.2),
              ),
            ),
            child: Text(
              'Rp ${_formatPrice(parfum['harga'])}',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF800000),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Favorite badge
        Row(
          children: [
            Icon(Icons.favorite, color: Colors.red, size: 16),
            const SizedBox(width: 6),
            Text(
              'Favorit',
              style: GoogleFonts.inter(
                color: Colors.red,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const Spacer(),

            // Delete button
            Container(
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                  size: 20,
                ),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'Hapus dari favorit',
                onPressed:
                    () => _confirmDelete(
                      doc.reference,
                      parfum['nama_parfum'] ?? 'parfum ini',
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Description
        if (parfum['description'] != null) ...[
          Text(
            parfum['description'],
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.grey[600],
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Action button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _navigateToDetail(parfum),
            icon: const Icon(Icons.visibility, size: 16),
            label: Text(
              'Lihat Detail',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF800000),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0';
    final priceStr = price.toString();
    return priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
