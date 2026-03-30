import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'detail_parfum_page.dart';
import '../config.dart';

class ScentSearchPage extends StatefulWidget {
  final String? selectedScent;
  const ScentSearchPage({super.key, this.selectedScent});

  @override
  State<ScentSearchPage> createState() => _ScentSearchPageState();
}

class _ScentSearchPageState extends State<ScentSearchPage>
    with SingleTickerProviderStateMixin {
  // Extended scents list - sesuaikan dengan database aroma
  final List<Map<String, dynamic>> scents = [
    {'name': 'Citrus', 'icon': Icons.wb_sunny, 'color': Color(0xFFFFA726)},
    {'name': 'Vanilla', 'icon': Icons.icecream, 'color': Color(0xFFFFD54F)},
    {'name': 'Woody', 'icon': Icons.park, 'color': Color(0xFF8D6E63)},
    {'name': 'Floral', 'icon': Icons.local_florist, 'color': Color(0xFFEC407A)},
    {
      'name': 'Fruity',
      'icon': Icons.emoji_food_beverage,
      'color': Color(0xFFEF5350),
    },
    {'name': 'Fresh', 'icon': Icons.grass, 'color': Color(0xFF66BB6A)},
    {
      'name': 'Spicy',
      'icon': Icons.local_fire_department,
      'color': Color(0xFFFF7043),
    },
    {'name': 'Sweet', 'icon': Icons.cake, 'color': Color(0xFFAB47BC)},
    {'name': 'Aquatic', 'icon': Icons.water, 'color': Color(0xFF42A5F5)},
    {'name': 'Musk', 'icon': Icons.air, 'color': Color(0xFF78909C)},
    {'name': 'Amber', 'icon': Icons.diamond, 'color': Color(0xFFFFB300)},
    {'name': 'Oud', 'icon': Icons.auto_fix_high, 'color': Color(0xFF5D4037)},
    {'name': 'Rose', 'icon': Icons.spa, 'color': Color(0xFFF48FB1)},
    {'name': 'Lavender', 'icon': Icons.eco, 'color': Color(0xFF9575CD)},
    {'name': 'Sandalwood', 'icon': Icons.nature, 'color': Color(0xFFA1887F)},
    {
      'name': 'Jasmine',
      'icon': Icons.filter_vintage,
      'color': Color(0xFFFFF176),
    },
    {'name': 'Bergamot', 'icon': Icons.lens, 'color': Color(0xFFAED581)},
    {'name': 'Patchouli', 'icon': Icons.landscape, 'color': Color(0xFF6D4C41)},
    {
      'name': 'Tobacco',
      'icon': Icons.smoking_rooms,
      'color': Color(0xFF795548),
    },
    {'name': 'Leather', 'icon': Icons.style, 'color': Color(0xFF4E342E)},
    {'name': 'Vetiver', 'icon': Icons.grass, 'color': Color(0xFF558B2F)},
    {'name': 'Cedarwood', 'icon': Icons.forest, 'color': Color(0xFF6D4C41)},
    {'name': 'Green', 'icon': Icons.eco, 'color': Color(0xFF43A047)},
    {'name': 'Powdery', 'icon': Icons.blur_on, 'color': Color(0xFFE1BEE7)},
    {'name': 'Warm Spicy', 'icon': Icons.whatshot, 'color': Color(0xFFE64A19)},
    {
      'name': 'Pink Pepper',
      'icon': Icons.brightness_high,
      'color': Color(0xFFFF8A80),
    },
    {'name': 'Rum', 'icon': Icons.local_bar, 'color': Color(0xFF6D4C41)},
  ];

  List<Map<String, dynamic>> filteredScents = [];
  TextEditingController searchController = TextEditingController();
  List<dynamic> parfums = [];
  bool isLoading = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    filteredScents = scents;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    if (widget.selectedScent != null) {
      fetchParfumsByAroma(widget.selectedScent!);
    }
    _animationController.forward();
  }

  void _filterScents(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredScents = scents;
      } else {
        filteredScents =
            scents
                .where(
                  (s) => s['name'].toString().toLowerCase().contains(
                    query.toLowerCase(),
                  ),
                )
                .toList();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> fetchParfumsByAroma(String aroma) async {
    setState(() {
      isLoading = true;
    });
    try {
      final url = Uri.parse(
        "${AppConfig.baseUrl}/api/parfum/aroma/${Uri.encodeComponent(aroma)}",
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        setState(() {
          parfums = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          parfums = [];
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        parfums = [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        title: Text(
          widget.selectedScent ?? 'Explore Scents',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFF800000),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body:
          widget.selectedScent == null ? _buildScentGrid() : _buildParfumList(),
    );
  }

  Widget _buildScentGrid() {
    return Column(
      children: [
        // Search Bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: searchController,
            onChanged: _filterScents,
            decoration: InputDecoration(
              hintText: 'Search scents...',
              hintStyle: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.grey[400],
              ),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
              suffixIcon:
                  searchController.text.isNotEmpty
                      ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.grey[400]),
                        onPressed: () {
                          searchController.clear();
                          _filterScents('');
                        },
                      )
                      : null,
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ),

        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fragrance Families',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C2C2C),
                      ),
                    ),
                    Text(
                      '${filteredScents.length} scent categories',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Scent Grid
        Expanded(
          child:
              filteredScents.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No scents found',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                  : GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredScents.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.9,
                        ),
                    itemBuilder: (context, i) {
                      final scent = filteredScents[i];
                      return TweenAnimationBuilder(
                        duration: Duration(milliseconds: 200 + (i * 30)),
                        tween: Tween<double>(begin: 0, end: 1),
                        builder: (context, double value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Opacity(
                              opacity: value,
                              child: _buildScentCard(scent),
                            ),
                          );
                        },
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildScentCard(Map<String, dynamic> scent) {
    final Color scentColor = scent['color'] as Color;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScentSearchPage(selectedScent: scent['name']),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, scentColor.withOpacity(0.12)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: scentColor.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: scentColor.withOpacity(0.2), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    scentColor.withOpacity(0.25),
                    scentColor.withOpacity(0.1),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                scent['icon'] as IconData,
                color: scentColor,
                size: 26,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                scent['name'],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  color: scentColor.withOpacity(0.9),
                  letterSpacing: 0.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParfumList() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF800000)),
            SizedBox(height: 16),
            Text(
              'Loading perfumes...',
              style: TextStyle(fontFamily: 'Poppins', color: Colors.grey),
            ),
          ],
        ),
      );
    }

    if (parfums.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No perfumes found',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try exploring other scents',
              style: TextStyle(fontFamily: 'Poppins', color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: parfums.length,
      itemBuilder: (context, i) {
        final parfum = parfums[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child:
                  parfum['image_url'] != null
                      ? Image.network(
                        parfum['image_url'],
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[200],
                            child: const Icon(Icons.image, color: Colors.grey),
                          );
                        },
                      )
                      : Container(
                        width: 60,
                        height: 60,
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, color: Colors.grey),
                      ),
            ),
            title: Text(
              parfum['nama_parfum'] ?? '-',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              parfum['merk_parfum'] ?? '-',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF800000),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailParfumPage(parfum: parfum),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
