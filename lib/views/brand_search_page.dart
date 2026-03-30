import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'detail_parfum_page.dart';
import '../config.dart';

class BrandSearchPage extends StatefulWidget {
  final String? selectedBrand;
  const BrandSearchPage({super.key, this.selectedBrand});

  @override
  State<BrandSearchPage> createState() => _BrandSearchPageState();
}

class _BrandSearchPageState extends State<BrandSearchPage>
    with SingleTickerProviderStateMixin {
  // Extended brands list
  final List<Map<String, dynamic>> brands = [
    {'name': 'Calvin Klein', 'color': Color(0xFF1A237E), 'icon': Icons.diamond},
    {'name': 'Versace', 'color': Color(0xFFFFD700), 'icon': Icons.auto_awesome},
    {'name': 'Dior', 'color': Color(0xFF9C27B0), 'icon': Icons.stars},
    {
      'name': 'Chanel',
      'color': Color(0xFF212121),
      'icon': Icons.workspace_premium,
    },
    {
      'name': 'Afnan',
      'color': Color(0xFF00695C),
      'icon': Icons.local_fire_department,
    },
    {
      'name': 'Jean Paul Gaultier',
      'color': Color(0xFFE65100),
      'icon': Icons.face,
    },
    {'name': 'HMNS', 'color': Color(0xFF0097A7), 'icon': Icons.psychology},
    {'name': 'Creed', 'color': Color(0xFF2E7D32), 'icon': Icons.shield},
    {
      'name': 'Salvatore Ferragamo',
      'color': Color(0xFFC62828),
      'icon': Icons.style,
    },
    {'name': 'Nautica', 'color': Color(0xFF1565C0), 'icon': Icons.sailing},
    {
      'name': 'Louis Vuitton',
      'color': Color(0xFF5D4037),
      'icon': Icons.luggage,
    },
    {'name': 'Gatsby', 'color': Color(0xFF4527A0), 'icon': Icons.nightlife},
    {'name': 'French Avenue', 'color': Color(0xFF558B2F), 'icon': Icons.park},
    {'name': 'Tom Ford', 'color': Color(0xFF37474F), 'icon': Icons.bolt},
    {
      'name': 'Armani',
      'color': Color(0xFF263238),
      'icon': Icons.diamond_outlined,
    },
    {'name': 'Burberry', 'color': Color(0xFFBF360C), 'icon': Icons.checkroom},
    {'name': 'Gucci', 'color': Color(0xFF1B5E20), 'icon': Icons.eco},
    {'name': 'Prada', 'color': Color(0xFF311B92), 'icon': Icons.shopping_bag},
    {'name': 'Bvlgari', 'color': Color(0xFFB71C1C), 'icon': Icons.circle},
    {'name': 'Montblanc', 'color': Color(0xFF000000), 'icon': Icons.edit},
    {
      'name': 'Dolce & Gabbana',
      'color': Color(0xFF880E4F),
      'icon': Icons.favorite,
    },
    {'name': 'Hugo Boss', 'color': Color(0xFF424242), 'icon': Icons.business},
    {
      'name': 'Yves Saint Laurent',
      'color': Color(0xFF6A1B9A),
      'icon': Icons.star,
    },
    {'name': 'Givenchy', 'color': Color(0xFF1A237E), 'icon': Icons.hexagon},
    {'name': 'Bonjour', 'color': Color(0xFF00838F), 'icon': Icons.wb_sunny},
    {'name': 'Lattafa', 'color': Color(0xFF6D4C41), 'icon': Icons.mosque},
    {'name': 'Armaf', 'color': Color(0xFF004D40), 'icon': Icons.local_florist},
    {
      'name': 'Al Haramain',
      'color': Color(0xFF827717),
      'icon': Icons.auto_fix_high,
    },
    {'name': 'Rasasi', 'color': Color(0xFF4E342E), 'icon': Icons.spa},
    {
      'name': 'Swiss Arabian',
      'color': Color(0xFFC2185B),
      'icon': Icons.landscape,
    },
  ];

  List<Map<String, dynamic>> filteredBrands = [];
  TextEditingController searchController = TextEditingController();
  List<dynamic> parfums = [];
  bool isLoading = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    filteredBrands = brands;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    if (widget.selectedBrand != null) {
      fetchParfumsByBrand(widget.selectedBrand!);
    }
    _animationController.forward();
  }

  void _filterBrands(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredBrands = brands;
      } else {
        filteredBrands =
            brands
                .where(
                  (b) => b['name'].toString().toLowerCase().contains(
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

  Future<void> fetchParfumsByBrand(String brand) async {
    setState(() {
      isLoading = true;
    });
    try {
      final url = Uri.parse("${AppConfig.baseUrl}/api/parfum/brand/$brand");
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
          widget.selectedBrand ?? 'Explore Brands',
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
          widget.selectedBrand == null ? _buildBrandGrid() : _buildParfumList(),
    );
  }

  Widget _buildBrandGrid() {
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
            onChanged: _filterBrands,
            decoration: InputDecoration(
              hintText: 'Search brands...',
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
                          _filterBrands('');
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Premium Brands',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C2C2C),
                    ),
                  ),
                  Text(
                    '${filteredBrands.length} brands available',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Brand Grid
        Expanded(
          child:
              filteredBrands.isEmpty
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
                          'No brands found',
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
                    itemCount: filteredBrands.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                    itemBuilder: (context, i) {
                      final brand = filteredBrands[i];
                      return AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          final delay = (i % 9) * 0.05;
                          final animValue = Curves.easeOut.transform(
                            (_animationController.value - delay).clamp(
                              0.0,
                              1.0,
                            ),
                          );

                          return Transform.scale(
                            scale: animValue,
                            child: Opacity(
                              opacity: animValue,
                              child: _buildBrandCard(brand),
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

  Widget _buildBrandCard(Map<String, dynamic> brand) {
    final Color brandColor = brand['color'] as Color;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BrandSearchPage(selectedBrand: brand['name']),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, brandColor.withOpacity(0.08)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: brandColor.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: brandColor.withOpacity(0.15), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    brandColor.withOpacity(0.15),
                    brandColor.withOpacity(0.08),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                brand['icon'] as IconData,
                color: brandColor,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                brand['name'],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  color: brandColor.withOpacity(0.9),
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
              'Loading brand perfumes...',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.grey,
                fontSize: 16,
              ),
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
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            ),
            const SizedBox(height: 24),
            Text(
              'No perfumes available',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This brand doesn\'t have any perfumes in our collection yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Brand Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF800000).withOpacity(0.1), Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              Text(
                widget.selectedBrand!,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF800000),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${parfums.length} perfume${parfums.length != 1 ? 's' : ''} available',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        // Perfume List
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: parfums.length,
            itemBuilder: (context, i) {
              final parfum = parfums[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(20),
                  leading: Hero(
                    tag: 'parfum_${parfum['id'] ?? i}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child:
                          parfum['image_url'] != null
                              ? Image.network(
                                parfum['image_url'],
                                width: 70,
                                height: 70,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.image,
                                      color: Colors.grey,
                                      size: 32,
                                    ),
                                  );
                                },
                              )
                              : Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.image,
                                  color: Colors.grey,
                                  size: 32,
                                ),
                              ),
                    ),
                  ),
                  title: Text(
                    parfum['nama_parfum'] ?? '-',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Color(0xFF2C2C2C),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        parfum['merk_parfum'] ?? '-',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (parfum['konsentrasi'] != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF800000).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            parfum['konsentrasi'],
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: Color(0xFF800000),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF800000).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: Color(0xFF800000),
                    ),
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
          ),
        ),
      ],
    );
  }
}
