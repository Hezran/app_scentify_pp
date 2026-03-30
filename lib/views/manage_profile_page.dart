import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class ManageProfilePage extends StatefulWidget {
  const ManageProfilePage({super.key});

  @override
  State<ManageProfilePage> createState() => _ManageProfilePageState();
}

class _ManageProfilePageState extends State<ManageProfilePage> {
  final _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _saving = false;
  String? _photoUrl;
  String? _email;
  File? _localImage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;
    _email = user.email;
    _photoUrl = user.photoURL;
    final doc =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
    final data = doc.data() ?? {};
    _usernameCtrl.text = (data['username'] ?? '');
    _nameCtrl.text = (data['name'] ?? user.displayName ?? '');
    setState(() {});
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) {
      _localImage = File(picked.path);
      setState(() {});
      await _uploadImage(_localImage!);
    }
  }

  Future<void> _uploadImage(File file) async {
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final ref = FirebaseStorage.instance.ref('users/${user.uid}/profile.jpg');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      _photoUrl = url;
      await user.updatePhotoURL(url);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'photoUrl': url,
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Foto profil diperbarui',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.green[600],
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Gagal upload foto',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[600],
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final username = _usernameCtrl.text.trim();
      final name = _nameCtrl.text.trim();
      final photoUrl = _photoUrl;

      // 1) update FirebaseAuth displayName/photoURL
      if (name.isNotEmpty) {
        await user.updateDisplayName(name);
      }
      if (photoUrl != null && photoUrl.isNotEmpty) {
        await user.updatePhotoURL(photoUrl);
      }
      await user.reload();

      // 2) update users document
      final userDocRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);
      final Map<String, dynamic> toSave = {};
      if (name.isNotEmpty) toSave['name'] = name;
      if (username.isNotEmpty) toSave['username'] = username;
      if (photoUrl != null && photoUrl.isNotEmpty)
        toSave['photoUrl'] = photoUrl;
      if (toSave.isNotEmpty) {
        await userDocRef.set(toSave, SetOptions(merge: true));
      }

      // 3) Propagate changes to existing reviews (update user_name and user_photo)
      // wrap in try-catch agar tidak fatal jika reviews update gagal
      try {
        final reviewsQuery =
            await FirebaseFirestore.instance
                .collection('reviews')
                .where('user_id', isEqualTo: user.uid)
                .get();

        if (reviewsQuery.docs.isNotEmpty) {
          final docs = reviewsQuery.docs;
          const chunkSize = 500;
          for (var i = 0; i < docs.length; i += chunkSize) {
            final batch = FirebaseFirestore.instance.batch();
            final end =
                (i + chunkSize < docs.length) ? i + chunkSize : docs.length;
            for (var j = i; j < end; j++) {
              final docRef = docs[j].reference;
              final updateData = <String, dynamic>{};
              if (name.isNotEmpty) updateData['user_name'] = name;
              if (photoUrl != null && photoUrl.isNotEmpty)
                updateData['user_photo'] = photoUrl;
              if (updateData.isNotEmpty) batch.update(docRef, updateData);
            }
            await batch.commit();
          }
        }
      } catch (e) {
        // log error tapi jangan throw — profile update sudah berhasil
        debugPrint(
          'Warning: gagal update reviews ($e), tapi profile sudah berhasil disimpan',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Profil disimpan',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.green[600],
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal simpan profil: $e',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[600],
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final avatar =
        _localImage != null
            ? Image.file(_localImage!, fit: BoxFit.cover)
            : (_photoUrl != null && _photoUrl!.isNotEmpty
                ? Image.network(_photoUrl!, fit: BoxFit.cover)
                : const Icon(Icons.person, size: 56));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Profil'),
        backgroundColor: const Color(0xFF7A1C1C),
        foregroundColor: Colors.white,
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 54,
                          backgroundColor: const Color(0xFFE4E4E8),
                          child: ClipOval(
                            child: SizedBox(
                              width: 100,
                              height: 100,
                              child: avatar,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: InkWell(
                            onTap: _pickImage,
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: const Color(0xFF7A1C1C),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.badge),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return 'Name wajib diisi';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _usernameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Username wajib diisi';
                        }
                        if (v.trim().length < 3) return 'Min 3 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _email ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7A1C1C),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.save),
                        label: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_saving)
              Container(
                color: Colors.black45,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
