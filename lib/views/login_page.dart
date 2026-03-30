import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_page.dart';
import 'register_page.dart';
import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final _authService = AuthService();

  bool isLoading = false; // email/password loading
  bool googleLoading = false; // google sign-in loading
  bool showPassword = false;
  bool stayLoggedIn = false;

  Future<void> _loginUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);
    final messenger = ScaffoldMessenger.of(context); // Simpan reference

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return; // Guard sebelum akses context
      messenger.showSnackBar(
        const SnackBar(content: Text("Login successful!")),
      );

      if (!mounted) return; // Guard sebelum Navigator
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return; // Guard di catch block
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = "No user found for this email.";
          break;
        case 'wrong-password':
          errorMessage = "Incorrect password.";
          break;
        default:
          errorMessage = "An error occurred: ${e.message}";
      }
      messenger.showSnackBar(SnackBar(content: Text(errorMessage)));
    } catch (e) {
      if (mounted) {
        // Guard di generic catch
        messenger.showSnackBar(
          SnackBar(content: Text("An unexpected error occurred: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false); // Guard di finally
    }
  }

  Future<void> _resetPassword() async {
    if (emailController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Masukkan email terlebih dahulu!")),
        );
      }
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailController.text.trim(),
      );
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Link reset password telah dikirim ke email."),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text("Gagal mengirim email reset password: $e")),
        );
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => googleLoading = true);
    final messenger = ScaffoldMessenger.of(context); // Simpan reference

    try {
      final cred = await _authService.signInWithGoogle();
      if (!mounted) return; // Guard setelah async

      if (cred == null) {
        messenger.showSnackBar(const SnackBar(content: Text("Dibatalkan.")));
        return;
      }

      messenger.showSnackBar(
        const SnackBar(content: Text("Login Google sukses.")),
      );

      if (!mounted) return; // Guard sebelum Navigator
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } catch (e) {
      if (mounted) {
        // Guard di catch
        messenger.showSnackBar(
          SnackBar(content: Text("Gagal login Google: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => googleLoading = false); // Guard di finally
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 48),
                const Text(
                  "SCENTIFY",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF800000),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Unveil your signature scent.",
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
                const SizedBox(height: 48),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildTextField(
                        "Email",
                        "Enter your email",
                        emailController,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      _buildTextField(
                        "Password",
                        "Enter your password",
                        passwordController,
                        isPassword: true,
                        showPassword: showPassword,
                        onToggleShowPassword: () {
                          setState(() {
                            showPassword = !showPassword;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: stayLoggedIn,
                                onChanged: (value) {
                                  setState(() {
                                    stayLoggedIn = value ?? false;
                                  });
                                },
                              ),
                              const Text("Stay logged in?"),
                            ],
                          ),
                          GestureDetector(
                            onTap: _resetPassword,
                            child: const Text(
                              "Forgot Password?",
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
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
                        onPressed: isLoading ? null : _loginUser,
                        child:
                            isLoading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text(
                                  "Login",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                  ),
                                ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "OR",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 12,
                          ),
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed:
                            (isLoading || googleLoading)
                                ? null
                                : _signInWithGoogle,
                        icon:
                            googleLoading
                                ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                : Image.network(
                                  'https://developers.google.com/identity/images/g-logo.png',
                                  height: 20,
                                  width: 20,
                                  errorBuilder:
                                      (_, __, ___) => const Icon(
                                        Icons.g_mobiledata,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                ),
                        label: Text(
                          googleLoading
                              ? "Signing in..."
                              : "Continue with Google",
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Don't have an account yet? "),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterPage(),
                                ),
                              );
                            },
                            child: const Text(
                              "Register here",
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
