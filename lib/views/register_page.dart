import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart'; // <--- tambah
import 'login_page.dart'; // Import halaman login

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  File? _profileImage;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool showPassword = false;
  bool showConfirmPassword = false;
  bool stayLoggedIn = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedImage = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (pickedImage != null) {
      setState(() {
        _profileImage = File(pickedImage.path);
      });
    }
  }

  Future<void> _registerUser() async {
    if (_formKey.currentState!.validate()) {
      if (passwordController.text != confirmPasswordController.text) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Passwords do not match")));
        return;
      }

      try {
        // Buat user
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: emailController.text.trim(),
              password: passwordController.text.trim(),
            );
        final user = credential.user;
        if (user == null) throw Exception('User null');

        // Upload foto (jika ada)
        String photoUrl = '';
        if (_profileImage != null) {
          final ref = FirebaseStorage.instance.ref().child(
            'users/${user.uid}/profile.jpg',
          );
          await ref.putFile(_profileImage!);
          photoUrl = await ref.getDownloadURL();
          await user.updatePhotoURL(photoUrl);
        }

        // Update displayName
        final displayName = nameController.text.trim();
        await user.updateDisplayName(displayName);
        // reload agar FirebaseAuth.currentUser punya data terbaru
        await user.reload();
        // buat username (handle) dari nama, fallback ke bagian sebelum @
        final username = displayName.isNotEmpty
            ? displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '_')
            : emailController.text.split('@').first;

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'username': username,
          'name': displayName,
          'displayName': displayName,
          'email': emailController.text.trim(),
          'phone': phoneController.text.trim(),
          'photoUrl': photoUrl,
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Registration successful!")),
        );

        await Future.delayed(const Duration(milliseconds: 600));
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 500),
            pageBuilder: (_, a, __) => const LoginPage(),
            transitionsBuilder:
                (_, a, __, child) => FadeTransition(opacity: a, child: child),
          ),
        );
      } on FirebaseAuthException catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message ?? 'Auth error')));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFF800000),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 32),
                    Text(
                      "Register",
                      style: TextStyle(
                        fontSize: 32,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Back to Login Button
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                    );
                  },
                  icon: const Icon(Icons.arrow_back, color: Colors.red),
                  label: const Text(
                    "Back to Login",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Profile Picture
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.white,
                  backgroundImage:
                      _profileImage != null ? FileImage(_profileImage!) : null,
                  child:
                      _profileImage == null
                          ? const Icon(Icons.camera_alt, color: Colors.grey)
                          : null,
                ),
              ),
              const SizedBox(height: 24),
              // Form
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildTextField(
                        "Name",
                        "Your Name, e.g: John Doe",
                        nameController,
                      ),
                      _buildTextField(
                        "Email",
                        "Your email, e.g: johndoe@gmail.com",
                        emailController,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      _buildTextField(
                        "Phone Number",
                        "Your phone, e.g: +62 812 xxx xxx",
                        phoneController,
                        keyboardType: TextInputType.phone,
                      ),
                      _buildTextField(
                        "Password",
                        "At least 8 characters",
                        passwordController,
                        isPassword: true,
                        showPassword: showPassword,
                        onToggleShowPassword: () {
                          setState(() {
                            showPassword = !showPassword;
                          });
                        },
                      ),
                      _buildTextField(
                        "Confirm Password",
                        "Re-type your password",
                        confirmPasswordController,
                        isPassword: true,
                        showPassword: showConfirmPassword,
                        onToggleShowPassword: () {
                          setState(() {
                            showConfirmPassword = !showConfirmPassword;
                          });
                        },
                      ),
                      Row(
                        children: [
                          Checkbox(
                            value: stayLoggedIn,
                            onChanged: (val) {
                              setState(() {
                                stayLoggedIn = val ?? false;
                              });
                            },
                          ),
                          const Text("Stay logged in"),
                        ],
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 80,
                            vertical: 16,
                          ),
                          backgroundColor: const Color(0xFF800000),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: _registerUser,
                        child: const Text(
                          "Next",
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller, {
    bool isPassword = false,
    bool showPassword = false,
    VoidCallback? onToggleShowPassword,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword && !showPassword,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixIcon:
              isPassword
                  ? IconButton(
                    icon: Icon(
                      showPassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: onToggleShowPassword,
                  )
                  : null,
          border: const UnderlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return "$label cannot be empty";
          }
          return null;
        },
      ),
    );
  }
}
