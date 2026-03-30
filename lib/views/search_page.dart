import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'detail_parfum_page.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with TickerProviderStateMixin {
  List<dynamic> _allResults = [];
  List<dynamic> _filteredResults = [];
  bool _isLoading = false;
  String _keyword = "";
  Timer? _debounce;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();

  // Filter states
  String _sortBy =
      'default'; // default, price_low, price_high, brand_az, brand_za
  RangeValues _priceRange = const RangeValues(0, 10000000);
  double _maxPrice = 10000000;
  double _minPrice = 0;
  List<String> _allBrands = [];
  List<String> _selectedBrands = [];
  String? _selectedGender;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));

    fetchAllParfums();
    _fadeController.forward();
  }

  Future<void> fetchAllParfums() async {
    setState(() {
      _isLoading = true;
      _allResults = [];
      _filteredResults = [];
    });

    try {
      final url = Uri.parse("${AppConfig.baseUrl}/api/parfum");
      debugPrint('Fetching from: $url');

      final response = await http
          .get(url)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Connection timeout');
            },
          );

      debugPrint('Response status: ${response.statusCode}');

      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body) as List;
        debugPrint('Parsed ${data.length} parfums');

        // Extract unique brands
        Set<String> brands = {};
        double maxP = 0;
        double minP = double.infinity;

        for (var item in data) {
          final brand = item['merk_parfum']?.toString() ?? '';
          if (brand.isNotEmpty) brands.add(brand);

          // FIX: Konversi harga dengan benar (bisa String atau num)
          final price = _parsePrice(item['harga']);
          if (price > maxP) maxP = price;
          if (price < minP && price > 0) minP = price;
        }

        setState(() {
          _allResults = data;
          _filteredResults = data;
          _allBrands =
              brands.toList()
                ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
          _maxPrice = maxP > 0 ? maxP : 10000000;
          _minPrice = minP < double.infinity ? minP : 0;
          _priceRange = RangeValues(_minPrice, _maxPrice);
        });
      } else {
        debugPrint('Failed with status: ${response.statusCode}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal memuat data: Status ${response.statusCode}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error fetching perfumes: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Helper function untuk parse harga dari berbagai tipe data
  double _parsePrice(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      // Hapus karakter non-numeric kecuali titik
      final cleanedValue = value.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleanedValue) ?? 0.0;
    }
    return 0.0;
  }

  void _applyFilters() {
    List<dynamic> results = List.from(_allResults);

    // Filter by keyword
    if (_keyword.isNotEmpty) {
      results =
          results.where((item) {
            final name = (item['nama_parfum'] ?? '').toString().toLowerCase();
            final brand = (item['merk_parfum'] ?? '').toString().toLowerCase();
            final aroma = (item['aroma'] ?? '').toString().toLowerCase();
            final keyword = _keyword.toLowerCase();
            return name.contains(keyword) ||
                brand.contains(keyword) ||
                aroma.contains(keyword);
          }).toList();
    }

    // Filter by price range - FIX: gunakan _parsePrice
    results =
        results.where((item) {
          final price = _parsePrice(item['harga']);
          return price >= _priceRange.start && price <= _priceRange.end;
        }).toList();

    // Filter by selected brands
    if (_selectedBrands.isNotEmpty) {
      results =
          results.where((item) {
            final brand = (item['merk_parfum'] ?? '').toString();
            return _selectedBrands.contains(brand);
          }).toList();
    }

    // Filter by gender
    if (_selectedGender != null) {
      results =
          results.where((item) {
            final gender = (item['gender'] ?? '').toString().toLowerCase();
            if (_selectedGender == 'Pria') {
              return gender.contains('pria') || gender.contains('unisex');
            } else if (_selectedGender == 'Wanita') {
              return gender.contains('wanita') || gender.contains('unisex');
            } else if (_selectedGender == 'Unisex') {
              return gender.contains('unisex');
            }
            return true;
          }).toList();
    }

    // Sort results - FIX: gunakan _parsePrice
    switch (_sortBy) {
      case 'price_low':
        results.sort(
          (a, b) => _parsePrice(a['harga']).compareTo(_parsePrice(b['harga'])),
        );
        break;
      case 'price_high':
        results.sort(
          (a, b) => _parsePrice(b['harga']).compareTo(_parsePrice(a['harga'])),
        );
        break;
      case 'brand_az':
        results.sort(
          (a, b) => (a['merk_parfum'] ?? '').toString().toLowerCase().compareTo(
            (b['merk_parfum'] ?? '').toString().toLowerCase(),
          ),
        );
        break;
      case 'brand_za':
        results.sort(
          (a, b) => (b['merk_parfum'] ?? '').toString().toLowerCase().compareTo(
            (a['merk_parfum'] ?? '').toString().toLowerCase(),
          ),
        );
        break;
      case 'name_az':
        results.sort(
          (a, b) => (a['nama_parfum'] ?? '').toString().toLowerCase().compareTo(
            (b['nama_parfum'] ?? '').toString().toLowerCase(),
          ),
        );
        break;
    }

    setState(() {
      _filteredResults = results;
    });
  }

  void onSearchChanged(String val) {
    _keyword = val;
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _applyFilters();
    });
  }

  void _resetFilters() {
    setState(() {
      _sortBy = 'default';
      _priceRange = RangeValues(_minPrice, _maxPrice);
      _selectedBrands = [];
      _selectedGender = null;
      _keyword = '';
      _searchController.clear();
      _filteredResults = _allResults;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _fadeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildSearchSection(),
                  _buildActiveFilters(),
                  _buildSortChips(),
                ],
              ),
            ),
          ),
          _buildResultsGrid(),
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
              colors: [Color(0xFF800000), Color(0xFF600000)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 50, 24, 20),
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
                          Icons.search,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore Perfumes',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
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

  Widget _buildSearchSection() {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari parfum, brand, atau aroma...',
                  hintStyle: GoogleFonts.inter(
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: Colors.grey[500],
                    size: 22,
                  ),
                  suffixIcon:
                      _keyword.isNotEmpty
                          ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: Colors.grey[500],
                              size: 20,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _keyword = '');
                              _applyFilters();
                            },
                          )
                          : null,
                  filled: true,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                style: GoogleFonts.inter(fontSize: 14),
                onChanged: onSearchChanged,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildFilterButton(),
        ],
      ),
    );
  }

  Widget _buildFilterButton() {
    final hasActiveFilters =
        _selectedBrands.isNotEmpty ||
        _selectedGender != null ||
        _priceRange.start > _minPrice ||
        _priceRange.end < _maxPrice;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF800000),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF800000).withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _showFilterBottomSheet,
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(Icons.tune, color: Colors.white, size: 22),
              ),
            ),
          ),
        ),
        if (hasActiveFilters)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.amber,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActiveFilters() {
    List<Widget> chips = [];

    if (_selectedGender != null) {
      chips.add(
        _buildFilterChip(_selectedGender!, () {
          setState(() => _selectedGender = null);
          _applyFilters();
        }),
      );
    }

    for (var brand in _selectedBrands) {
      chips.add(
        _buildFilterChip(brand, () {
          setState(() => _selectedBrands.remove(brand));
          _applyFilters();
        }),
      );
    }

    if (_priceRange.start > _minPrice || _priceRange.end < _maxPrice) {
      chips.add(
        _buildFilterChip(
          'Rp ${_formatPrice(_priceRange.start)} - Rp ${_formatPrice(_priceRange.end)}',
          () {
            setState(() => _priceRange = RangeValues(_minPrice, _maxPrice));
            _applyFilters();
          },
        ),
      );
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Aktif',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              GestureDetector(
                onTap: _resetFilters,
                child: Text(
                  'Reset Semua',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF800000),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF800000).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF800000).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF800000),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Color(0xFF800000)),
          ),
        ],
      ),
    );
  }

  Widget _buildSortChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Text(
              'Urutkan:',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(width: 12),
            _buildSortChip('default', 'Semua', Icons.grid_view),
            const SizedBox(width: 8),
            _buildSortChip('price_low', 'Harga Terendah', Icons.arrow_downward),
            const SizedBox(width: 8),
            _buildSortChip('price_high', 'Harga Tertinggi', Icons.arrow_upward),
            const SizedBox(width: 8),
            _buildSortChip('brand_az', 'Brand A-Z', Icons.sort_by_alpha),
            const SizedBox(width: 8),
            _buildSortChip('name_az', 'Nama A-Z', Icons.abc),
          ],
        ),
      ),
    );
  }

  Widget _buildSortChip(String value, String label, IconData icon) {
    final isSelected = _sortBy == value;
    return GestureDetector(
      onTap: () {
        setState(() => _sortBy = value);
        _applyFilters();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF800000) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF800000) : Colors.grey[300]!,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: const Color(0xFF800000).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsGrid() {
    if (_isLoading) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                color: Color(0xFF800000),
                strokeWidth: 3,
              ),
              const SizedBox(height: 20),
              Text(
                'Mencari parfum terbaik...',
                style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredResults.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _keyword.isEmpty ? Icons.spa : Icons.search_off,
                  size: 64,
                  color: Colors.grey[400],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _keyword.isEmpty ? 'Mulai Jelajahi' : 'Tidak Ditemukan',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _keyword.isEmpty
                      ? 'Cari parfum favorit Anda'
                      : 'Coba kata kunci lain atau reset filter',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
                ),
              ),
              if (_keyword.isNotEmpty || _selectedBrands.isNotEmpty) ...[
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                    'Reset Filter',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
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
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.58,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final parfum = _filteredResults[index];
          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 200 + (index * 30)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Transform.scale(
                scale: value,
                child: Opacity(
                  opacity: value,
                  child: ParfumCard(parfum: parfum),
                ),
              );
            },
          );
        }, childCount: _filteredResults.length),
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setModalState) {
              return Container(
                height: MediaQuery.of(context).size.height * 0.85,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    // Handle bar
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Filter & Sortir',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                _priceRange = RangeValues(_minPrice, _maxPrice);
                                _selectedBrands = [];
                                _selectedGender = null;
                              });
                            },
                            child: Text(
                              'Reset',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF800000),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Gender Filter
                            Text(
                              'Gender',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              children:
                                  ['Pria', 'Wanita', 'Unisex'].map((gender) {
                                    final isSelected =
                                        _selectedGender == gender;
                                    return GestureDetector(
                                      onTap: () {
                                        setModalState(() {
                                          _selectedGender =
                                              isSelected ? null : gender;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              isSelected
                                                  ? const Color(0xFF800000)
                                                  : Colors.grey[100],
                                          borderRadius: BorderRadius.circular(
                                            25,
                                          ),
                                          border: Border.all(
                                            color:
                                                isSelected
                                                    ? const Color(0xFF800000)
                                                    : Colors.grey[300]!,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              gender == 'Pria'
                                                  ? Icons.male
                                                  : gender == 'Wanita'
                                                  ? Icons.female
                                                  : Icons.people,
                                              size: 18,
                                              color:
                                                  isSelected
                                                      ? Colors.white
                                                      : Colors.grey[700],
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              gender,
                                              style: GoogleFonts.inter(
                                                color:
                                                    isSelected
                                                        ? Colors.white
                                                        : Colors.grey[700],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 28),

                            // Price Range
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Rentang Harga',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF800000,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Rp ${_formatPrice(_priceRange.start)} - Rp ${_formatPrice(_priceRange.end)}',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF800000),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SliderTheme(
                              data: SliderThemeData(
                                activeTrackColor: const Color(0xFF800000),
                                inactiveTrackColor: Colors.grey[300],
                                thumbColor: const Color(0xFF800000),
                                overlayColor: const Color(
                                  0xFF800000,
                                ).withOpacity(0.2),
                                rangeThumbShape:
                                    const RoundRangeSliderThumbShape(
                                      enabledThumbRadius: 10,
                                    ),
                              ),
                              child: RangeSlider(
                                values: _priceRange,
                                min: _minPrice,
                                max: _maxPrice,
                                divisions: 50,
                                onChanged: (values) {
                                  setModalState(() {
                                    _priceRange = values;
                                  });
                                },
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Rp ${_formatPrice(_minPrice)}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                Text(
                                  'Rp ${_formatPrice(_maxPrice)}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),

                            // Brand Filter
                            Text(
                              'Brand (${_selectedBrands.length} dipilih)',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                itemCount: _allBrands.length,
                                itemBuilder: (context, index) {
                                  final brand = _allBrands[index];
                                  final isSelected = _selectedBrands.contains(
                                    brand,
                                  );
                                  return ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 0,
                                    ),
                                    leading: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color:
                                            isSelected
                                                ? const Color(0xFF800000)
                                                : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color:
                                              isSelected
                                                  ? const Color(0xFF800000)
                                                  : Colors.grey[400]!,
                                          width: 2,
                                        ),
                                      ),
                                      child:
                                          isSelected
                                              ? const Icon(
                                                Icons.check,
                                                size: 16,
                                                color: Colors.white,
                                              )
                                              : null,
                                    ),
                                    title: Text(
                                      brand,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight:
                                            isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                      ),
                                    ),
                                    onTap: () {
                                      setModalState(() {
                                        if (isSelected) {
                                          _selectedBrands.remove(brand);
                                        } else {
                                          _selectedBrands.add(brand);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Apply button
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _applyFilters();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF800000),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Terapkan Filter',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000000) {
      return '${(price / 1000000).toStringAsFixed(1)}jt';
    } else if (price >= 1000) {
      return '${(price / 1000).toStringAsFixed(0)}rb';
    }
    return price.toStringAsFixed(0);
  }
}

class ParfumCard extends StatelessWidget {
  final Map<String, dynamic> parfum;
  const ParfumCard({super.key, required this.parfum});

  // FIX: Helper untuk parse harga
  double _parsePrice(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleanedValue = value.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleanedValue) ?? 0.0;
    }
    return 0.0;
  }

  String _formatRupiah(dynamic price) {
    final numPrice = _parsePrice(price);
    if (numPrice == 0) return 'Rp -';

    // Format dengan pemisah ribuan
    String priceStr = numPrice.toStringAsFixed(0);
    final result = priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'Rp $result';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailParfumPage(parfum: parfum),
          ),
        );
      },
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with gender icons
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Concentration badge
                  if ((parfum['konsentrasi'] ?? '').toString().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        parfum['konsentrasi'],
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber[800],
                        ),
                      ),
                    )
                  else
                    const SizedBox(),
                  // Gender icons
                  Row(
                    children: [
                      if ((parfum['gender'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains('pria'))
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.male,
                            size: 14,
                            color: Colors.blue,
                          ),
                        ),
                      if ((parfum['gender'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains('wanita'))
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.pink.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.female,
                              size: 14,
                              color: Colors.pink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Image
            Expanded(
              flex: 4,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Hero(
                    tag:
                        'parfum_image_${parfum['id_parfum'] ?? parfum.hashCode}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        parfum['image_url'] ?? '',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.spa,
                              size: 40,
                              color: Colors.grey[400],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Content
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand
                    Text(
                      (parfum['merk_parfum'] ?? '-').toString().toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: const Color(0xFF800000),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Name
                    Expanded(
                      child: Text(
                        parfum['nama_parfum'] ?? '-',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2C2C2C),
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Price
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF800000).withOpacity(0.1),
                            const Color(0xFF800000).withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _formatRupiah(parfum['harga']),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF800000),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
