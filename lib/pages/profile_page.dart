import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/theme_provider.dart';
import '../widgets/patterned_background.dart';
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  ProfilePageState createState() => ProfilePageState();
}
class ProfilePageState extends State<ProfilePage> with TickerProviderStateMixin {
  // Données utilisateur
  Map<String, dynamic> _userData = {};
  bool _isLoading = true;
  bool _isLoadingAction = false;
  // États pour l'édition
  bool _isEditingName = false;
  bool _isChangingPassword = false;
  // Contrôleurs utilisateur
  late TextEditingController _nameController;
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;
  // États pour les sections admin
  bool _showUserManagement = false;
  bool _showEmployeeManagement = false;
  // États pour les paramètres de design
  bool _showDesignSettings = false;
  String _selectedPattern = 'pattern1'; // Pattern par défaut (utilise l'ID du ThemeProvider)
  // États pour les paramètres de couleur
  bool _showColorSettings = false;
  // Données admin
  List<Map<String, dynamic>> _allUsers = [];
  List<Map<String, dynamic>> _employees = [];
  // États pour les formulaires
  bool _isCreatingEmployee = false;
  bool _isEditingEmployee = false;
  Map<String, dynamic>? _editingEmployee;
  // Contrôleurs employés
  late TextEditingController _employeeNameController;
  late TextEditingController _employeeEmailController;
  late TextEditingController _employeePhoneController;
  late TextEditingController _employeeStartDateController;
  late TextEditingController _employeeEndDateController;
  late TextEditingController _certificateStartDateController;
  late TextEditingController _certificateEndDateController;
  // Image picker
  final ImagePicker _picker = ImagePicker();
  File? _profileImage;
  File? _employeeFaceImage;
  File? _employeeCertificate;
  // Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  // Token d'accès (à récupérer depuis le stockage sécurisé)
  String? _accessToken;
  // Getters pour les permissions (correction de la typo avec .com)
  bool get _isAdmin => _userData['status'] == 'admin';
  bool get _canCreateEmployees => _isAdmin || _userData['email'] == 'nyundumathryme@gmail.com';
  bool get _canManageUsers => _isAdmin || _userData['email'] == 'nyundumathryme@gmail.com';
  @override
  void initState() {
    super.initState();
    // Initialiser les contrôleurs utilisateur
    _nameController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    // Initialiser les contrôleurs employés
    _employeeNameController = TextEditingController();
    _employeeEmailController = TextEditingController();
    _employeePhoneController = TextEditingController();
    _employeeStartDateController = TextEditingController();
    _employeeEndDateController = TextEditingController();
    _certificateStartDateController = TextEditingController();
    _certificateEndDateController = TextEditingController();
    // Initialiser les animations
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
    // Récupérer le token et charger les données utilisateur
    _initializeUserData();
  }
  @override
  void dispose() {
    _nameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _employeeNameController.dispose();
    _employeeEmailController.dispose();
    _employeePhoneController.dispose();
    _employeeStartDateController.dispose();
    _employeeEndDateController.dispose();
    _certificateStartDateController.dispose();
    _certificateEndDateController.dispose();
    _animationController.dispose();
    super.dispose();
  }
  Future<void> _initializeUserData() async {
    // Récupérer le token depuis SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString('auth_token');
    final userDataStr = prefs.getString('user_data');
    // Charger le pattern sauvegardé
    _selectedPattern = prefs.getString('selected_pattern') ?? 'pattern1';
    if (_accessToken != null && _accessToken!.isNotEmpty && userDataStr != null) {
      _userData = jsonDecode(userDataStr);
      _nameController.text = _userData['name'] ?? '';
      setState(() {
        _isLoading = false;
      });
    } else {
      // Rediriger vers la page de connexion si pas de token
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
      });
    }
  }
  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
      await _uploadProfileImage();
    }
  }
  Future<void> _uploadProfileImage() async {
    if (_profileImage == null || _accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.65:5000/api/user/upload-profile-image'),
      );
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.files.add(
        await http.MultipartFile.fromPath('profileImage', _profileImage!.path),
      );
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var data = jsonDecode(responseData);
      if (response.statusCode == 200) {
        setState(() {
          _userData['profileImage'] = data['profileImageUrl'];
          _profileImage = null;
        });
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('user_data', jsonEncode(_userData));
        _showSnackBar('Photo de profil mise à jour !', Colors.green);
      } else {
        _showSnackBar(data['message'] ?? 'Erreur lors de l\'upload', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur upload: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _deleteProfileImage() async {
    if (_accessToken == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer la photo'),
        content: const Text('Êtes-vous sûr de vouloir supprimer votre photo de profil ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.delete(
        Uri.parse('http://192.168.1.65:5000/api/user/delete-profile-image'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode == 200) {
        setState(() {
          _userData['profileImage'] = '';
        });
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('user_data', jsonEncode(_userData));
        _showSnackBar('Photo de profil supprimée !', Colors.green);
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la suppression', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur suppression: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _updateName() async {
    if (_nameController.text.trim().isEmpty || _accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.put(
        Uri.parse('http://192.168.1.65:5000/api/user/update-name'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'name': _nameController.text.trim()}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _userData = data['user'];
          _isEditingName = false;
        });
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('user_data', jsonEncode(_userData));
        _showSnackBar('Nom mis à jour !', Colors.green);
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la mise à jour', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur mise à jour nom: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _changePassword() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;
    if (currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      _showSnackBar('Tous les champs sont requis', Colors.red);
      return;
    }
    if (newPassword.length < 6) {
      _showSnackBar('Le nouveau mot de passe doit contenir au moins 6 caractères', Colors.red);
      return;
    }
    if (newPassword != confirmPassword) {
      _showSnackBar('Les mots de passe ne correspondent pas', Colors.red);
      return;
    }
    if (_accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.put(
        Uri.parse('http://192.168.1.65:5000/api/user/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      );
      if (response.statusCode == 200) {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        setState(() => _isChangingPassword = false);
        _showSnackBar('Mot de passe changé avec succès !', Colors.green);
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors du changement', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur changement mot de passe: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer le compte'),
        content: const Text(
          'Êtes-vous sûr de vouloir supprimer votre compte ?\n\n'
          'Cette action est irréversible et toutes vos données seront perdues.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (_accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.delete(
        Uri.parse('http://192.168.1.65:5000/api/user/delete-account'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode == 200) {
        _showSnackBar('Compte supprimé avec succès', Colors.green);
        // Rediriger vers la page de connexion
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la suppression', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur suppression compte: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
  Future<void> _handleTokenExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      if (mounted) {
        _showSnackBar('Session expirée. Veuillez vous reconnecter.', Colors.red);
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      debugPrint('Erreur lors de la gestion de l\'expiration du token: $e');
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }
  Future<void> _changeBackgroundPattern(String patternId) async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    await themeProvider.setBackgroundPattern(patternId);
    setState(() {
      _selectedPattern = patternId;
    });
    // Sauvegarder le pattern sélectionné dans SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_pattern', patternId);
    // Mettre à jour le pattern dans le PatternedBackground global
    final patternData = themeProvider.availablePatterns.firstWhere((p) => p['id'] == patternId);
    _showSnackBar('Pattern "${patternData['name']}" appliqué !', Colors.green);
  }
  // === MÉTHODES POUR LA GESTION DES EMPLOYÉS ===
  Future<void> _loadEmployees() async {
    if (_accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.get(
        Uri.parse('http://192.168.1.65:5000/api/employees'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      // Vérifier si le token a expiré
      if (response.statusCode == 401) {
        await _handleTokenExpired();
        return;
      }
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _employees = List<Map<String, dynamic>>.from(data['employees'] ?? []);
        });
      } else {
        _showSnackBar('Erreur lors du chargement des employés', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur chargement employés: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _createEmployee() async {
    if (_employeeNameController.text.trim().isEmpty ||
        _employeeEmailController.text.trim().isEmpty ||
        _accessToken == null) {
      return;
    }
    setState(() => _isLoadingAction = true);
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.65:5000/api/employees'),
      );
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.fields['name'] = _employeeNameController.text.trim();
      request.fields['email'] = _employeeEmailController.text.trim();
      request.fields['phone'] = _employeePhoneController.text.trim();
      request.fields['startDate'] = _employeeStartDateController.text;
      request.fields['endDate'] = _employeeEndDateController.text;
      request.fields['certificateStartDate'] = _certificateStartDateController.text;
      request.fields['certificateEndDate'] = _certificateEndDateController.text;
      if (_employeeFaceImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('faceImage', _employeeFaceImage!.path),
        );
      }
      if (_employeeCertificate != null) {
        request.files.add(
          await http.MultipartFile.fromPath('certificate', _employeeCertificate!.path),
        );
      }
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var data = jsonDecode(responseData);
      if (response.statusCode == 200) {
        _clearEmployeeForm();
        setState(() => _isCreatingEmployee = false);
        await _loadEmployees();
        _showSnackBar('Employé créé avec succès !', Colors.green);
      } else {
        // Vérifier si le token a expiré
        if (response.statusCode == 401) {
          await _handleTokenExpired();
          return;
        }
        _showSnackBar(data['message'] ?? 'Erreur lors de la création', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur création employé: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _updateEmployee() async {
    if (_editingEmployee == null || _accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('http://192.168.1.65:5000/api/employees/${_editingEmployee!['_id']}'),
      );
      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.fields['name'] = _employeeNameController.text.trim();
      request.fields['email'] = _employeeEmailController.text.trim();
      request.fields['phone'] = _employeePhoneController.text.trim();
      request.fields['startDate'] = _employeeStartDateController.text;
      request.fields['endDate'] = _employeeEndDateController.text;
      request.fields['certificateStartDate'] = _certificateStartDateController.text;
      request.fields['certificateEndDate'] = _certificateEndDateController.text;
      if (_employeeFaceImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('faceImage', _employeeFaceImage!.path),
        );
      }
      if (_employeeCertificate != null) {
        request.files.add(
          await http.MultipartFile.fromPath('certificate', _employeeCertificate!.path),
        );
      }
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var data = jsonDecode(responseData);
      if (response.statusCode == 200) {
        _clearEmployeeForm();
        setState(() {
          _isEditingEmployee = false;
          _editingEmployee = null;
        });
        await _loadEmployees();
        _showSnackBar('Employé mis à jour !', Colors.green);
      } else {
        // Vérifier si le token a expiré
        if (response.statusCode == 401) {
          await _handleTokenExpired();
          return;
        }
        _showSnackBar(data['message'] ?? 'Erreur lors de la mise à jour', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur mise à jour employé: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _deleteEmployee(String employeeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer l\'employé'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cet employé ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || _accessToken == null) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.delete(
        Uri.parse('http://192.168.1.65:5000/api/employees/$employeeId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode == 200) {
        await _loadEmployees();
        _showSnackBar('Employé supprimé !', Colors.green);
      } else {
        // Vérifier si le token a expiré
        if (response.statusCode == 401) {
          await _handleTokenExpired();
          return;
        }
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la suppression', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur suppression employé: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _pickEmployeeFaceImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _employeeFaceImage = File(image.path);
      });
    }
  }
  Future<void> _pickEmployeeCertificate() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'tiff'],
    );
    if (result != null) {
      setState(() {
        _employeeCertificate = File(result.files.single.path!);
      });
    }
  }
  void _clearEmployeeForm() {
    _employeeNameController.clear();
    _employeeEmailController.clear();
    _employeePhoneController.clear();
    _employeeStartDateController.clear();
    _employeeEndDateController.clear();
    _certificateStartDateController.clear();
    _certificateEndDateController.clear();
    _employeeFaceImage = null;
    _employeeCertificate = null;
  }
  void _editEmployee(Map<String, dynamic> employee) {
    setState(() {
      _editingEmployee = employee;
      _isEditingEmployee = true;
      _employeeNameController.text = employee['name'] ?? '';
      _employeeEmailController.text = employee['email'] ?? '';
      _employeePhoneController.text = employee['phone'] ?? '';
      _employeeStartDateController.text = employee['startDate'] ?? '';
      _employeeEndDateController.text = employee['endDate'] ?? '';
      _certificateStartDateController.text = employee['certificateStartDate'] ?? '';
      _certificateEndDateController.text = employee['certificateEndDate'] ?? '';
    });
  }
  Future<void> _downloadCertificate(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      _showSnackBar('Impossible de télécharger le certificat', Colors.red);
    }
  }
  // === MÉTHODES POUR LA GESTION DES UTILISATEURS (ADMIN) ===
  Future<void> _loadAllUsers() async {
    if (_accessToken == null || !_canManageUsers) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.get(
        Uri.parse('http://192.168.1.65:5000/api/users'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _allUsers = List<Map<String, dynamic>>.from(data['users'] ?? []);
        });
      } else {
        _showSnackBar('Erreur lors du chargement des utilisateurs', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur chargement utilisateurs: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _updateUserStatus(String userId, String status) async {
    if (_accessToken == null || !_canManageUsers) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.put(
        Uri.parse('http://192.168.1.65:5000/api/users/$userId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'status': status}),
      );
      if (response.statusCode == 200) {
        await _loadAllUsers();
        _showSnackBar('Statut utilisateur mis à jour !', Colors.green);
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la mise à jour', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur mise à jour statut: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  Future<void> _deleteUser(String userId) async {
    if (_accessToken == null || !_canManageUsers) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer l\'utilisateur'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cet utilisateur ?\n\nCette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isLoadingAction = true);
    try {
      final response = await http.delete(
        Uri.parse('http://192.168.1.65:5000/api/users/$userId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      );
      if (response.statusCode == 200) {
        await _loadAllUsers();
        _showSnackBar('Utilisateur supprimé !', Colors.green);
      } else {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Erreur lors de la suppression', Colors.red);
      }
    } catch (e) {
      debugPrint('Erreur suppression utilisateur: $e');
      _showSnackBar('Erreur de connexion', Colors.red);
    } finally {
      setState(() => _isLoadingAction = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    if (_isLoading) {
      return Scaffold(
        body: PatternedBackground(
          child: Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(themeProvider.primaryColor),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: PatternedBackground(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  // Header avec avatar
                  _buildProfileHeader(themeProvider),
                  const SizedBox(height: 30),
                  // Informations personnelles
                  _buildPersonalInfoCard(themeProvider),
                  const SizedBox(height: 20),
                  // Sécurité
                  _buildSecurityCard(themeProvider),
                  const SizedBox(height: 20),
                  // Actions du compte
                  _buildAccountActionsCard(themeProvider),
                  const SizedBox(height: 20),
                  // Section Administration (uniquement pour les admins ou email spécifique)
                  if (_canManageUsers || _canCreateEmployees)
                    _buildAdminSection(themeProvider),
                  const SizedBox(height: 30),
                  if (_isLoadingAction)
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(themeProvider.primaryColor),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildProfileHeader(ThemeProvider themeProvider) {
    final profileImageUrl = _userData['profileImage']?.startsWith('http') == true
        ? _userData['profileImage']
        : 'http://192.168.1.65:5000/${_userData['profileImage']}';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar avec possibilité d'upload
          Stack(
            children: [
              ZoomOnHover(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        themeProvider.primaryColor,
                        themeProvider.primaryColor.withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: themeProvider.primaryColor.withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: _profileImage != null
                      ? ClipOval(
                          child: Image.file(
                            _profileImage!,
                            fit: BoxFit.cover,
                            width: 120,
                            height: 120,
                          ),
                        )
                      : _userData['profileImage'] != null && _userData['profileImage'].isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                profileImageUrl,
                                fit: BoxFit.cover,
                                width: 120,
                                height: 120,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const CircularProgressIndicator();
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 60,
                                  );
                                },
                              ),
                            )
                          : const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 60,
                            ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          themeProvider.primaryColor,
                          themeProvider.primaryColor.withValues(alpha: 0.8),
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Nom
          Text(
            _userData['name'] ?? 'Utilisateur',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: themeProvider.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          // Email
          Text(
            _userData['email'] ?? '',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          // Statut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _userData['status'] == 'admin'
                  ? Colors.red.shade100
                  : _userData['status'] == 'blocked'
                      ? Colors.grey.shade100
                      : Colors.green.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _userData['status'] == 'admin'
                  ? 'Administrateur'
                  : _userData['status'] == 'blocked'
                      ? 'Bloqué'
                      : 'Actif',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _userData['status'] == 'admin'
                    ? Colors.red.shade700
                    : _userData['status'] == 'blocked'
                        ? Colors.grey.shade700
                        : Colors.green.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildPersonalInfoCard(ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      themeProvider.primaryColor,
                      themeProvider.primaryColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Informations personnelles',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Email (non modifiable)
          _buildInfoRow('Email', _userData['email'] ?? '', false),
          const SizedBox(height: 16),
          // Nom (modifiable)
          _buildEditableInfoRow(
            'Nom',
            _nameController,
            _isEditingName,
            () => setState(() => _isEditingName = !_isEditingName),
            _updateName,
          ),
          const SizedBox(height: 16),
          // Bouton supprimer photo si elle existe
          if (_userData['profileImage'] != null && _userData['profileImage'].isNotEmpty)
            Center(
              child: ElevatedButton.icon(
                onPressed: _deleteProfileImage,
                icon: const Icon(Icons.delete, color: Colors.white),
                label: const Text('Supprimer la photo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }
  Widget _buildSecurityCard(ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      themeProvider.primaryColor,
                      themeProvider.primaryColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.security,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Sécurité',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isChangingPassword) ...[
            _buildPasswordField('Mot de passe actuel', _currentPasswordController),
            const SizedBox(height: 12),
            _buildPasswordField('Nouveau mot de passe', _newPasswordController),
            const SizedBox(height: 12),
            _buildPasswordField('Confirmer le mot de passe', _confirmPasswordController),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _changePassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeProvider.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Changer le mot de passe'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _isChangingPassword = false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade400),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Annuler'),
                  ),
                ),
              ],
            ),
          ] else ...[
            Center(
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _isChangingPassword = true),
                icon: const Icon(Icons.lock_outline, color: Colors.white),
                label: const Text('Changer le mot de passe'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeProvider.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
  Widget _buildAccountActionsCard(ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      themeProvider.primaryColor,
                      themeProvider.primaryColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.settings,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Actions du compte',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Mode sombre
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mode sombre',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              Switch(
                value: themeProvider.isDarkMode,
                onChanged: (value) {
                  themeProvider.toggleDarkMode();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Paramètres de design
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Paramètres de design',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showDesignSettings = !_showDesignSettings),
                icon: Icon(
                  _showDesignSettings ? Icons.expand_less : Icons.expand_more,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          if (_showDesignSettings) ...[
            const SizedBox(height: 16),
            Text(
              'Choisir un pattern de fond :',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: themeProvider.availablePatterns.map((pattern) {
                final isSelected = _selectedPattern == pattern['id'];
                return GestureDetector(
                  onTap: () => _changeBackgroundPattern(pattern['id']!),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? themeProvider.primaryColor : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? themeProvider.primaryColor : Colors.grey.shade300,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      pattern['name']!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? Colors.white : Colors.grey.shade700,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              'Pattern actuel : ${themeProvider.availablePatterns.firstWhere((p) => p['id'] == _selectedPattern, orElse: () => themeProvider.availablePatterns.first)['name']} (${themeProvider.availablePatterns.firstWhere((p) => p['id'] == _selectedPattern, orElse: () => themeProvider.availablePatterns.first)['source'] ?? 'Source inconnue'})',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 12),
          // Paramètres de couleur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Palette de couleurs',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showColorSettings = !_showColorSettings),
                icon: Icon(
                  _showColorSettings ? Icons.expand_less : Icons.expand_more,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          if (_showColorSettings) ...[
            const SizedBox(height: 16),
            Text(
              'Choisir une couleur principale :',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: themeProvider.availableColors.map((colorData) {
                final color = colorData['color'] as Color;
                final isSelected = themeProvider.primaryColor == color;
                return GestureDetector(
                  onTap: () async {
                    await themeProvider.setPrimaryColor(color);
                    _showSnackBar('Couleur "${colorData['name']}" appliquée !', Colors.green);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.grey.shade300,
                        width: isSelected ? 3 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.5),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 20,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              'Couleur actuelle : ${themeProvider.availableColors.firstWhere((c) => c['color'] == themeProvider.primaryColor, orElse: () => {'name': 'Personnalisée'})['name']}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('auth_token');
                  await prefs.remove('user_data');
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                } catch (e) {
                  _showSnackBar('Erreur lors de la déconnexion', Colors.red);
                }
              },
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text('Se déconnecter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Bouton supprimer compte
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _deleteAccount,
              icon: const Icon(Icons.delete_forever, color: Colors.white),
              label: const Text('Supprimer le compte'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildInfoRow(String label, String value, bool isEditable) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
  Widget _buildEditableInfoRow(
    String label,
    TextEditingController controller,
    bool isEditing,
    VoidCallback onEditToggle,
    VoidCallback onSave,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            IconButton(
              onPressed: onEditToggle,
              icon: Icon(
                isEditing ? Icons.close : Icons.edit,
                color: Provider.of<ThemeProvider>(context).primaryColor,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (isEditing) ...[
          TextField(
            controller: controller,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              child: const Text('Sauvegarder'),
            ),
          ),
        ] else ...[
          Text(
            controller.text.isEmpty ? 'Non défini' : controller.text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ],
    );
  }
  Widget _buildPasswordField(String hint, TextEditingController controller) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
  Widget _buildAdminSection(ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.purple.shade400,
                      Colors.purple.shade600,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.admin_panel_settings,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Administration',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: themeProvider.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Boutons d'administration
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (_canManageUsers)
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showUserManagement = !_showUserManagement);
                    if (_showUserManagement) _loadAllUsers();
                  },
                  icon: Icon(_showUserManagement ? Icons.people : Icons.people_outline, color: Colors.white),
                  label: Text(_showUserManagement ? 'Masquer utilisateurs' : 'Gérer utilisateurs'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showUserManagement ? Colors.grey.shade600 : Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              if (_canCreateEmployees)
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showEmployeeManagement = !_showEmployeeManagement);
                    if (_showEmployeeManagement) _loadEmployees();
                  },
                  icon: Icon(_showEmployeeManagement ? Icons.work_off : Icons.work, color: Colors.white),
                  label: Text(_showEmployeeManagement ? 'Masquer employés' : 'Gérer employés'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showEmployeeManagement ? Colors.grey.shade600 : Colors.green.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          // Section gestion utilisateurs
          if (_showUserManagement && _canManageUsers)
            _buildUserManagementSection(themeProvider),
          // Section gestion employés
          if (_showEmployeeManagement && _canCreateEmployees)
            _buildEmployeeManagementSection(themeProvider),
        ],
      ),
    );
  }
  Widget _buildUserManagementSection(ThemeProvider themeProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Text(
          'Gestion des utilisateurs',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: themeProvider.primaryColor,
          ),
        ),
        const SizedBox(height: 16),
        if (_allUsers.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Aucun utilisateur trouvé'),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _allUsers.length,
            itemBuilder: (context, index) {
              final user = _allUsers[index];
              final profileImageUrl = user['profileImage']?.startsWith('http') == true
                  ? user['profileImage']
                  : 'http://192.168.1.65:5000/${user['profileImage']}';
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: ZoomOnHover(
                    child: CircleAvatar(
                      backgroundImage: user['profileImage'] != null && user['profileImage'].isNotEmpty
                          ? NetworkImage(profileImageUrl)
                          : null,
                      child: user['profileImage'] == null || user['profileImage'].isEmpty
                          ? Text(
                              (user['name'] ?? 'U')[0].toUpperCase(),
                              style: TextStyle(
                                color: themeProvider.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                  title: Text(user['name'] ?? 'Utilisateur'),
                  subtitle: Text(user['email'] ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: user['status'] == 'admin'
                              ? Colors.red.shade100
                              : user['status'] == 'blocked'
                                  ? Colors.grey.shade100
                                  : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          user['status'] == 'admin'
                              ? 'Admin'
                              : user['status'] == 'blocked'
                                  ? 'Bloqué'
                                  : 'Actif',
                          style: TextStyle(
                            fontSize: 12,
                            color: user['status'] == 'admin'
                                ? Colors.red.shade700
                                : user['status'] == 'blocked'
                                    ? Colors.grey.shade700
                                    : Colors.green.shade700,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'admin') {
                            _updateUserStatus(user['_id'], 'admin');
                          } else if (value == 'active') {
                            _updateUserStatus(user['_id'], 'active');
                          } else if (value == 'blocked') {
                            _updateUserStatus(user['_id'], 'blocked');
                          } else if (value == 'delete') {
                            _deleteUser(user['_id']);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'active',
                            child: Text('Activer'),
                          ),
                          const PopupMenuItem(
                            value: 'blocked',
                            child: Text('Bloquer'),
                          ),
                          const PopupMenuItem(
                            value: 'admin',
                            child: Text('Admin'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Supprimer'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
  Widget _buildEmployeeManagementSection(ThemeProvider themeProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Gestion des employés',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: themeProvider.primaryColor,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => setState(() => _isCreatingEmployee = !_isCreatingEmployee),
              icon: Icon(_isCreatingEmployee ? Icons.close : Icons.add, color: Colors.white),
              label: Text(_isCreatingEmployee ? 'Annuler' : 'Ajouter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCreatingEmployee ? Colors.grey : Colors.green.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Formulaire de création/édition employé
        if (_isCreatingEmployee || _isEditingEmployee)
          _buildEmployeeForm(themeProvider),
        const SizedBox(height: 16),
        if (_employees.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Aucun employé trouvé'),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _employees.length,
            itemBuilder: (context, index) {
              final employee = _employees[index];
              final faceImageUrl = employee['faceImage']?.startsWith('http') == true
                  ? employee['faceImage']
                  : 'http://192.168.1.65:5000/${employee['faceImage']}';
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: ZoomOnHover(
                    child: CircleAvatar(
                      backgroundImage: employee['faceImage'] != null && employee['faceImage'].isNotEmpty
                          ? NetworkImage(faceImageUrl)
                          : null,
                      child: employee['faceImage'] == null || employee['faceImage'].isEmpty
                          ? Text(
                              (employee['name'] ?? 'E')[0].toUpperCase(),
                              style: TextStyle(
                                color: themeProvider.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                  title: Text(employee['name'] ?? 'Employé'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(employee['email'] ?? ''),
                      Text(
                        employee['phone'] ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      if (employee['certificate'] != null && employee['certificate'].isNotEmpty)
                        Text(
                          'Certificat valide du ${employee['certificateStartDate'] ?? 'N/A'} au ${employee['certificateEndDate'] ?? 'N/A'}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _editEmployee(employee),
                        icon: Icon(Icons.edit, color: Colors.blue),
                        tooltip: 'Modifier',
                      ),
                      if (employee['certificate'] != null && employee['certificate'].isNotEmpty)
                        IconButton(
                          onPressed: () => _downloadCertificate(employee['certificate']),
                          icon: Icon(Icons.download, color: Colors.green),
                          tooltip: 'Télécharger certificat',
                        ),
                      IconButton(
                        onPressed: () => _deleteEmployee(employee['_id']),
                        icon: Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Supprimer',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
  Widget _buildEmployeeForm(ThemeProvider themeProvider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditingEmployee ? 'Modifier l\'employé' : 'Nouvel employé',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: themeProvider.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _employeeNameController,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _employeeEmailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _employeePhoneController,
              decoration: const InputDecoration(
                labelText: 'Téléphone',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _employeeStartDateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Date de début',
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  _employeeStartDateController.text = picked.toIso8601String().split('T')[0];
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _employeeEndDateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Date de fin',
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  _employeeEndDateController.text = picked.toIso8601String().split('T')[0];
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _certificateStartDateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Date de début du certificat',
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  _certificateStartDateController.text = picked.toIso8601String().split('T')[0];
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _certificateEndDateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Date de fin du certificat',
                border: OutlineInputBorder(),
              ),
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  _certificateEndDateController.text = picked.toIso8601String().split('T')[0];
                }
              },
            ),
            const SizedBox(height: 16),
            // Bouton face image
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickEmployeeFaceImage,
                    icon: const Icon(Icons.face, color: Colors.white),
                    label: const Text('Image du visage'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                if (_employeeFaceImage != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle, color: Colors.green),
                ],
              ],
            ),
            const SizedBox(height: 12),
            // Bouton certificat
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickEmployeeCertificate,
                    icon: const Icon(Icons.attach_file, color: Colors.white),
                    label: const Text('Certificat'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                if (_employeeCertificate != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle, color: Colors.green),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isEditingEmployee ? _updateEmployee : _createEmployee,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeProvider.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(_isEditingEmployee ? 'Modifier' : 'Créer'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _clearEmployeeForm();
                      setState(() {
                        _isCreatingEmployee = false;
                        _isEditingEmployee = false;
                        _editingEmployee = null;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Annuler'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ZoomOnHover extends StatefulWidget {
  final Widget child;

  const ZoomOnHover({super.key, required this.child});

  @override
  ZoomOnHoverState createState() => ZoomOnHoverState();
}

class ZoomOnHoverState extends State<ZoomOnHover> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.diagonal3Values(_isHovered ? 1.1 : 1.0, _isHovered ? 1.1 : 1.0, 1.0),
        child: widget.child,
      ),
    );
  }
}