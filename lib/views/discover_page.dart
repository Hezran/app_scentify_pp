import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/parfum.dart';
import '../config.dart';

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  List<Parfum> _parfums = [];
  bool _isLoading = true;

  Future<void> fetchParfums() async {
    const String url = '${AppConfig.baseUrl}/api/parfum'; // Ubah jika bukan emulator
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);
        setState(() {
          _parfums = jsonData.map((item) => Parfum.fromJson(item)).toList();
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to load data');
      }
    } catch (e) {
      print('Error fetching parfum data: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    fetchParfums();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: _parfums.length,
      itemBuilder: (context, index) {
        final parfum = _parfums[index];
        return Card(
          child: ListTile(
            leading: parfum.imageUrl.isNotEmpty
                ? Image.network(parfum.imageUrl, width: 50, height: 50, fit: BoxFit.cover)
                : const Icon(Icons.perm_media),
            title: Text('${parfum.merk} - ${parfum.nama}'),
            subtitle: Text('${parfum.konsentrasi}, Rp${parfum.harga}'),
          ),
        );
      },
    );
  }
}
