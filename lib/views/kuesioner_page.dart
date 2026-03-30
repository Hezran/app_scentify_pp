import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'recommendation_result_page.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class QuestionnairePage extends StatefulWidget {
  const QuestionnairePage({super.key});

  @override
  State<QuestionnairePage> createState() => _QuestionnairePageState();
}

class _QuestionnairePageState extends State<QuestionnairePage>
    with TickerProviderStateMixin {
  int _currentStep = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Form values
  List<String> selectedAromas = [];
  String? occasion;
  String? rangeUmur;
  String? gender;
  String? konsentrasi;
  String? ketahanan;
  double? harga;

  final TextEditingController _hargaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  // Aroma options dengan icons yang lebih menarik
  final List<Map<String, dynamic>> aromaData = [
    {'name': 'Citrus', 'icon': Icons.wb_sunny_outlined, 'color': Colors.orange},
    {'name': 'Woody', 'icon': Icons.park_outlined, 'color': Colors.brown},
    {
      'name': 'Floral',
      'icon': Icons.local_florist_outlined,
      'color': Colors.pink,
    },
    {
      'name': 'Fruity',
      'icon': Icons.emoji_food_beverage_outlined,
      'color': Colors.red,
    },
    {'name': 'Fresh', 'icon': Icons.grass, 'color': Colors.green},
    {
      'name': 'Spicy',
      'icon': Icons.local_fire_department_outlined,
      'color': Colors.deepOrange,
    },
    {'name': 'Sweet', 'icon': Icons.cake_outlined, 'color': Colors.purple},
    {'name': 'Aquatic', 'icon': Icons.water_outlined, 'color': Colors.blue},
    {'name': 'Green', 'icon': Icons.eco_outlined, 'color': Colors.teal},
    {'name': 'Vanilla', 'icon': Icons.icecream_outlined, 'color': Colors.amber},
    {
      'name': 'Amber',
      'icon': Icons.emoji_objects_outlined,
      'color': Colors.orange[800]!,
    },
    {
      'name': 'Leather',
      'icon': Icons.chair_alt_outlined,
      'color': Colors.brown[700]!,
    },
    {
      'name': 'Musk',
      'icon': Icons.bubble_chart_outlined,
      'color': Colors.grey[700]!,
    },
    {'name': 'Herbal', 'icon': Icons.spa_outlined, 'color': Colors.green[600]!},
    {
      'name': 'Gourmand',
      'icon': Icons.restaurant_menu_outlined,
      'color': Colors.red[700]!,
    },
    {'name': 'Aromatic', 'icon': Icons.local_florist, 'color': Colors.indigo},
    {
      'name': 'Warm Spicy',
      'icon': Icons.whatshot_outlined,
      'color': Colors.red[800]!,
    },
    {
      'name': 'Lemon',
      'icon': Icons.brightness_5_outlined,
      'color': Colors.yellow[700]!,
    },
    {
      'name': 'Tea',
      'icon': Icons.emoji_nature_outlined,
      'color': Colors.green[700]!,
    },
    {
      'name': 'Tobacco',
      'icon': Icons.smoking_rooms_outlined,
      'color': Colors.brown[800]!,
    },
    {
      'name': 'Powdery',
      'icon': Icons.blur_on_outlined,
      'color': Colors.grey[600]!,
    },
  ];

  void _nextStep() {
    if (_validateCurrentStep()) {
      if (_currentStep < 6) {
        setState(() => _currentStep++);
        _animationController.reset();
        _animationController.forward();
      } else {
        _submitQuestionnaire();
      }
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _animationController.reset();
      _animationController.forward();
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        if (selectedAromas.isEmpty) {
          _showErrorSnackbar('Pilih minimal satu aroma');
          return false;
        }
        break;
      case 1:
        if (occasion == null) {
          _showErrorSnackbar('Pilih occasion terlebih dahulu');
          return false;
        }
        break;
      case 2:
        if (rangeUmur == null) {
          _showErrorSnackbar('Pilih range umur terlebih dahulu');
          return false;
        }
        break;
      case 3:
        if (gender == null) {
          _showErrorSnackbar('Pilih gender terlebih dahulu');
          return false;
        }
        break;
      case 4:
        if (konsentrasi == null) {
          _showErrorSnackbar('Pilih konsentrasi terlebih dahulu');
          return false;
        }
        break;
      case 5:
        if (ketahanan == null) {
          _showErrorSnackbar('Pilih ketahanan terlebih dahulu');
          return false;
        }
        break;
      case 6:
        if (harga == null || harga! <= 0) {
          _showErrorSnackbar('Masukkan budget yang valid');
          return false;
        }
        break;
    }
    return true;
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _submitQuestionnaire() async {
    if (!_validateCurrentStep()) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Center(
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Mencari rekomendasi parfum...',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
    );

    final data = {
      "aroma": selectedAromas,
      "occasion": occasion,
      "range_umur": rangeUmur,
      "gender": gender,
      "konsentrasi": konsentrasi,
      "ketahanan": ketahanan,
      "harga": harga,
    };

    try {
      final response = await http.post(
        Uri.parse("${AppConfig.baseUrl}/rekomendasi_parfum"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      Navigator.pop(context); // Close loading

      if (response.statusCode == 200) {
        final List<dynamic> rekomendasi = jsonDecode(response.body);
        final recommendations = List<Map<String, dynamic>>.from(rekomendasi);

        // Simpan ke history jika user login
        await _saveToHistory(recommendations);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) =>
                    RecommendationResultPage(recommendations: recommendations),
          ),
        );
      } else {
        _showErrorSnackbar('Gagal mendapatkan rekomendasi');
      }
    } catch (e) {
      Navigator.pop(context); // Close loading
      _showErrorSnackbar('Terjadi kesalahan jaringan');
    }
  }

  Future<void> _saveToHistory(
    List<Map<String, dynamic>> recommendations,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('recommendation_history')
          .add({
            'selectedAromas': selectedAromas,
            'occasion': occasion,
            'rangeUmur': rangeUmur,
            'gender': gender,
            'konsentrasi': konsentrasi,
            'ketahanan': ketahanan,
            'harga': harga,
            'recommendations': recommendations,
            'timestamp': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('Error saving history: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF800000),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressIndicator(),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                decoration: const BoxDecoration(
                  color: Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: _buildStepContent(),
                          ),
                        ),
                      ),
                    ),
                    _buildNavigationButtons(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Find Your Perfect Scent',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Temukan parfum yang cocok untuk Anda',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final stepLabels = [
      "Aroma",
      "Occasion",
      "Umur",
      "Gender",
      "Konsentrasi",
      "Ketahanan",
      "Budget",
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentStep + 1}/${stepLabels.length}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF800000).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  stepLabels[_currentStep],
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF800000),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / stepLabels.length,
              backgroundColor: Colors.grey[200],
              color: const Color(0xFF800000),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildAromaStep();
      case 1:
        return _buildOccasionStep();
      case 2:
        return _buildRangeUmurStep();
      case 3:
        return _buildGenderStep();
      case 4:
        return _buildKonsentrasiStep();
      case 5:
        return _buildKetahananStep();
      case 6:
        return _buildHargaStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildAromaStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Aroma Favorit Anda',
          style: GoogleFonts.playfairDisplay(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pilih satu atau beberapa aroma yang Anda sukai',
          style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
        ),
        const SizedBox(height: 32),
        _buildAromaGrid(aromaData.take(15).toList()),
        if (aromaData.length > 15) ...[
          const SizedBox(height: 24),
          Center(
            child: OutlinedButton.icon(
              onPressed: () => _showMoreAromas(),
              icon: const Icon(Icons.add),
              label: Text(
                'Lihat Aroma Lainnya',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF800000),
                side: const BorderSide(color: Color(0xFF800000)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ),
        ],
        if (selectedAromas.isNotEmpty) ...[
          const SizedBox(height: 24),
          _buildSelectedAromasDisplay(),
        ],
      ],
    );
  }

  Widget _buildAromaGrid(List<Map<String, dynamic>> aromas) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 4 : 3;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: aromas.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemBuilder: (context, index) {
            final aroma = aromas[index];
            final isSelected = selectedAromas.contains(aroma['name']);

            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    selectedAromas.remove(aroma['name']);
                  } else {
                    selectedAromas.add(aroma['name']);
                  }
                });
                HapticFeedback.lightImpact();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? aroma['color'].withOpacity(0.15)
                          : Colors.white,
                  border: Border.all(
                    color: isSelected ? aroma['color'] : Colors.grey[300]!,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow:
                      isSelected
                          ? [
                            BoxShadow(
                              color: aroma['color'].withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                          : [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      aroma['icon'],
                      size: 32,
                      color: isSelected ? aroma['color'] : Colors.grey[600],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        aroma['name'],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? aroma['color'] : Colors.grey[700],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSelectedAromasDisplay() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF800000).withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF800000).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle,
                color: const Color(0xFF800000),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Aroma Terpilih (${selectedAromas.length})',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF800000),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                selectedAromas.map((aroma) {
                  final aromaData = this.aromaData.firstWhere(
                    (data) => data['name'] == aroma,
                    orElse: () => {'name': aroma, 'color': Colors.grey},
                  );
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: aromaData['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: aromaData['color'].withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      aroma,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: aromaData['color'],
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  void _showMoreAromas() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pilih Aroma Lainnya',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _buildAromaGrid(aromaData.sublist(15))),
                ],
              ),
            );
          },
        );
      },
    ).then((_) => setState(() {}));
  }

  Widget _buildOccasionStep() {
    final occasions = [
      {
        'title': 'Siang Hari',
        'subtitle': 'Cocok untuk aktivitas di siang hari',
        'icon': Icons.wb_sunny,
        'value': 'Siang',
      },
      {
        'title': 'Malam Hari',
        'subtitle': 'Sempurna untuk acara malam',
        'icon': Icons.nightlight_round,
        'value': 'Malam',
      },
      {
        'title': 'Serbaguna',
        'subtitle': 'Cocok untuk segala suasana',
        'icon': Icons.all_inclusive,
        'value': 'Versatile (untuk segala suasana)',
      },
    ];

    return _buildSelectionStep(
      title: 'Kapan Anda Menggunakan Parfum?',
      subtitle: 'Pilih waktu atau suasana penggunaan parfum',
      items: occasions,
      selectedValue: occasion,
      onChanged: (value) => setState(() => occasion = value),
    );
  }

  Widget _buildRangeUmurStep() {
    final ageRanges = [
      {
        'title': 'Remaja',
        'subtitle': '13-19 tahun',
        'icon': Icons.school,
        'value': 'Remaja',
      },
      {
        'title': 'Dewasa Muda',
        'subtitle': '20-30 tahun',
        'icon': Icons.work,
        'value': 'Dewasa Muda',
      },
      {
        'title': 'Dewasa',
        'subtitle': '31+ tahun',
        'icon': Icons.business_center,
        'value': 'Dewasa',
      },
      {
        'title': 'Semua Umur',
        'subtitle': 'Cocok untuk segala usia',
        'icon': Icons.family_restroom,
        'value': 'Semua Umur',
      },
    ];

    return _buildSelectionStep(
      title: 'Berapa Usia Anda?',
      subtitle: 'Pilih range usia yang sesuai',
      items: ageRanges,
      selectedValue: rangeUmur,
      onChanged: (value) => setState(() => rangeUmur = value),
    );
  }

  Widget _buildGenderStep() {
    final genders = [
      {
        'title': 'Pria',
        'subtitle': 'Parfum maskulin',
        'icon': Icons.man,
        'value': 'Pria',
      },
      {
        'title': 'Wanita',
        'subtitle': 'Parfum feminin',
        'icon': Icons.woman,
        'value': 'Wanita',
      },
      {
        'title': 'Unisex',
        'subtitle': 'Cocok untuk semua gender',
        'icon': Icons.people,
        'value': 'Unisex',
      },
    ];

    return _buildSelectionStep(
      title: 'Pilih Gender',
      subtitle: 'Pilih jenis parfum berdasarkan gender',
      items: genders,
      selectedValue: gender,
      onChanged: (value) => setState(() => gender = value),
    );
  }

  Widget _buildKonsentrasiStep() {
    final concentrations = [
      {
        'title': 'Eau de Cologne',
        'subtitle': '2-5% konsentrasi, 2-3 jam',
        'icon': Icons.opacity,
        'value': 'Eau de Cologne',
      },
      {
        'title': 'Eau de Toilette',
        'subtitle': '5-15% konsentrasi, 3-5 jam',
        'icon': Icons.invert_colors,
        'value': 'Eau de Toilette',
      },
      {
        'title': 'Eau de Parfum',
        'subtitle': '15-20% konsentrasi, 6-8 jam',
        'icon': Icons.colorize,
        'value': 'Eau de Parfum',
      },
      {
        'title': 'Parfum',
        'subtitle': '20-40% konsentrasi, 8+ jam',
        'icon': Icons.format_color_fill,
        'value': 'Parfum',
      },
    ];

    return _buildSelectionStep(
      title: 'Pilih Konsentrasi Parfum',
      subtitle: 'Tingkat konsentrasi mempengaruhi ketahanan',
      items: concentrations,
      selectedValue: konsentrasi,
      onChanged: (value) => setState(() => konsentrasi = value),
    );
  }

  Widget _buildKetahananStep() {
    final durabilities = [
      {
        'title': 'Ringan',
        'subtitle': '1-3 jam, cocok untuk daily use',
        'icon': Icons.schedule,
        'value': 'Ringan',
      },
      {
        'title': 'Sedang',
        'subtitle': '4-6 jam, untuk aktivitas normal',
        'icon': Icons.access_time,
        'value': 'Sedang',
      },
      {
        'title': 'Kuat',
        'subtitle': '7+ jam, tahan seharian',
        'icon': Icons.timer,
        'value': 'Kuat',
      },
    ];

    return _buildSelectionStep(
      title: 'Ketahanan yang Diinginkan',
      subtitle: 'Seberapa lama parfum bertahan di tubuh',
      items: durabilities,
      selectedValue: ketahanan,
      onChanged: (value) => setState(() => ketahanan = value),
    );
  }

  Widget _buildSelectionStep({
    required String title,
    required String subtitle,
    required List<Map<String, dynamic>> items,
    required String? selectedValue,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.playfairDisplay(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
        ),
        const SizedBox(height: 32),
        ...items.map(
          (item) => _buildSelectionCard(
            title: item['title'],
            subtitle: item['subtitle'],
            icon: item['icon'],
            value: item['value'],
            selectedValue: selectedValue,
            onTap: () {
              onChanged(item['value']);
              HapticFeedback.lightImpact();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    required String? selectedValue,
    required VoidCallback onTap,
  }) {
    final isSelected = selectedValue == value;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? const Color(0xFF800000).withOpacity(0.05)
                    : Colors.white,
            border: Border.all(
              color: isSelected ? const Color(0xFF800000) : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    isSelected
                        ? const Color(0xFF800000).withOpacity(0.1)
                        : Colors.black.withOpacity(0.05),
                blurRadius: isSelected ? 8 : 4,
                offset: Offset(0, isSelected ? 4 : 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? const Color(0xFF800000).withOpacity(0.1)
                          : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color:
                      isSelected ? const Color(0xFF800000) : Colors.grey[600],
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color:
                            isSelected
                                ? const Color(0xFF800000)
                                : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF800000),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 16),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHargaStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Budget Parfum Anda',
          style: GoogleFonts.playfairDisplay(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Masukkan budget maksimal yang Anda siapkan',
          style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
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
                    Icons.account_balance_wallet,
                    color: const Color(0xFF800000),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Budget Maximum',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _hargaController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                decoration: InputDecoration(
                  hintText: 'Contoh: 500000',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.grey[400],
                  ),
                  prefixText: 'Rp ',
                  prefixStyle: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF800000),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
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
                    borderSide: const BorderSide(
                      color: Color(0xFF800000),
                      width: 2,
                    ),
                  ),
                  contentPadding: const EdgeInsets.all(20),
                ),
                onChanged: (value) {
                  final cleanValue = value.replaceAll(RegExp(r'[^0-9]'), '');
                  if (cleanValue.isNotEmpty) {
                    setState(() {
                      harga = double.tryParse(cleanValue);
                    });

                    // Format with thousand separators
                    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
                    final formatted = cleanValue.replaceAllMapped(
                      formatter,
                      (Match m) => '${m[1]}.',
                    );

                    if (formatted != value) {
                      _hargaController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(
                          offset: formatted.length,
                        ),
                      );
                    }
                  } else {
                    setState(() {
                      harga = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              // Quick budget options
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children:
                    [100000, 250000, 500000, 1000000, 2000000].map((budget) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            harga = budget.toDouble();
                            _hargaController.text = budget
                                .toString()
                                .replaceAllMapped(
                                  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                                  (Match m) => '${m[1]}.',
                                );
                          });
                          HapticFeedback.lightImpact();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                harga == budget.toDouble()
                                    ? const Color(0xFF800000).withOpacity(0.1)
                                    : Colors.grey[100],
                            border: Border.all(
                              color:
                                  harga == budget.toDouble()
                                      ? const Color(0xFF800000)
                                      : Colors.grey[300]!,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Rp ${budget.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  harga == budget.toDouble()
                                      ? const Color(0xFF800000)
                                      : Colors.grey[700],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
        if (harga != null && harga! > 0) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF800000).withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF800000).withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: const Color(0xFF800000),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Budget Anda: Rp ${harga!.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF800000),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNavigationButtons() {
    final isLastStep = _currentStep == 6;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _prevStep,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(
                  'Kembali',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey[700],
                  side: BorderSide(color: Colors.grey[300]!),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            )
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isLastStep ? 'Cari Rekomendasi' : 'Lanjutkan',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isLastStep
                        ? Icons.search_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
