import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../widgets/patterned_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isLoading = false;
  bool _showOtpField = false;
  bool _isLoginMode = true; // true = connexion, false = inscription
  String _userEmail = '';

  late AnimationController _fadeAnimationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _switchAnimationController;
  late Animation<double> _switchAnimation;

  @override
  void initState() {
    super.initState();
    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeAnimationController, curve: Curves.easeOut),
    );

    _switchAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _switchAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _switchAnimationController, curve: Curves.easeInOut),
    );

    _fadeAnimationController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _fadeAnimationController.dispose();
    _switchAnimationController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isLoginMode = !_isLoginMode;
      _showOtpField = false;
      _otpController.clear();
    });
    _switchAnimationController.forward(from: 0.0);
  }

  Future<void> _sendOtp() async {
    if (_emailController.text.isEmpty) {
      _showSnackBar('Veuillez entrer votre email', Colors.red);
      return;
    }

    if (!_isLoginMode && _passwordController.text.isEmpty) {
      _showSnackBar('Veuillez entrer votre mot de passe', Colors.red);
      return;
    }

    if (!_isLoginMode && _passwordController.text.length < 6) {
      _showSnackBar('Le mot de passe doit contenir au moins 6 caractères', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final endpoint = _isLoginMode ? '/api/auth/login' : '/api/auth/register';
      final body = _isLoginMode
          ? jsonEncode({'email': _emailController.text})
          : jsonEncode({
              'email': _emailController.text,
              'password': _passwordController.text,
            });

      final response = await http.post(
        Uri.parse('http://192.168.1.65:5000$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          _showOtpField = true;
          _userEmail = _emailController.text;
        });
        final message = _isLoginMode
            ? 'OTP envoyé à votre email'
            : 'OTP envoyé à votre email pour finaliser l\'inscription';
        _showSnackBar(message, Colors.green);
      } else {
        _showSnackBar(data['message'] ?? 'Erreur lors de l\'envoi de l\'OTP', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.isEmpty) {
      _showSnackBar('Veuillez entrer l\'OTP', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('http://192.168.1.65:5000/api/auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _userEmail,
          'otp': _otpController.text,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final message = _isLoginMode
            ? 'Connexion réussie !'
            : 'Inscription réussie !';

        // Stockage du token et des données utilisateur
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['accessToken']);
        await prefs.setString('user_data', jsonEncode(data['user']));

        _showSnackBar(message, Colors.green);

        // Redirection vers la page principale
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/main');
        }
      } else {
        _showSnackBar(data['message'] ?? 'OTP invalide', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(10),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PatternedBackground(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).primaryColor.withValues(alpha: 0.1),
                Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.8),
                Theme.of(context).scaffoldBackgroundColor,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),

                  // Switch Mode (Connexion/Inscription) - Design futuriste
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFF25D366).withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildModeButton('Connexion', true),
                          _buildModeButton('Inscription', false),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Logo et titre avec design futuriste
                  Center(
                    child: AnimatedBuilder(
                      animation: _switchAnimation,
                      builder: (context, child) {
                        return Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF25D366),
                                const Color(0xFF128C7E), // Darker WhatsApp green
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF25D366).withValues(alpha: 0.3),
                                blurRadius: 30,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(
                            _isLoginMode ? Icons.lock_rounded : Icons.person_add_rounded,
                            size: 60,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 30),

                  AnimatedBuilder(
                    animation: _switchAnimation,
                    builder: (context, child) {
                      return Column(
                        children: [
                          Text(
                            _isLoginMode ? 'Bienvenue' : 'Créer un compte',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF303030),
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  offset: const Offset(0, 2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 8),

                          Text(
                            _isLoginMode
                                ? 'Connectez-vous à votre compte'
                                : 'Rejoignez-nous dès aujourd\'hui',
                            style: TextStyle(
                              fontSize: 16,
                              color: const Color(0xFF666666),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 50),

                  // Champ Email avec design futuriste
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: const Color(0xFF25D366).withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      controller: _emailController,
                      style: const TextStyle(color: Color(0xFF303030)),
                      decoration: InputDecoration(
                        hintText: 'Adresse email',
                        hintStyle: TextStyle(color: const Color(0xFF999999)),
                        prefixIcon: Icon(
                          Icons.email_rounded,
                          color: const Color(0xFF25D366),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(20),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      enabled: !_showOtpField,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Champ Mot de passe (seulement pour inscription)
                  if (!_isLoginMode && !_showOtpField) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFF25D366).withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _passwordController,
                        style: const TextStyle(color: Color(0xFF303030)),
                        decoration: InputDecoration(
                          hintText: 'Mot de passe (min. 6 caractères)',
                          hintStyle: TextStyle(color: const Color(0xFF999999)),
                          prefixIcon: Icon(
                            Icons.lock_rounded,
                            color: const Color(0xFF25D366),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(20),
                        ),
                        obscureText: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Champ OTP (affiché seulement après envoi de l'email)
                  if (_showOtpField) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFF25D366).withValues(alpha: 0.1),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _otpController,
                        style: const TextStyle(color: Color(0xFF303030)),
                        decoration: InputDecoration(
                          hintText: 'Code OTP (6 chiffres)',
                          hintStyle: TextStyle(color: const Color(0xFF999999)),
                          prefixIcon: Icon(
                            Icons.security_rounded,
                            color: const Color(0xFF25D366),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(20),
                        ),
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Bouton principal avec design futuriste
                  Container(
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF25D366),
                          const Color(0xFF128C7E),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF25D366).withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : (_showOtpField ? _verifyOtp : _sendOtp),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              _showOtpField
                                  ? 'Vérifier l\'OTP'
                                  : (_isLoginMode ? 'Envoyer l\'OTP' : 'S\'inscrire'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Bouton pour revenir en arrière si OTP affiché
                  if (_showOtpField)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _showOtpField = false;
                          _otpController.clear();
                        });
                      },
                      child: Text(
                        'Changer d\'email',
                        style: TextStyle(
                          color: const Color(0xFF25D366),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
      ), // Fermeture du PatternedBackground
    );
  }

  Widget _buildModeButton(String text, bool isLogin) {
    final isSelected = _isLoginMode == isLogin;
    return GestureDetector(
      onTap: () => _toggleMode(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF25D366) : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF666666),
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}