import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../widgets/patterned_background.dart';
import '../../services/geo_tracker_service.dart';
import '../../services/auth_service.dart';

class PublicationPage extends StatefulWidget {
  const PublicationPage({super.key});

  @override
  PublicationPageState createState() => PublicationPageState();
}

class PublicationPageState extends State<PublicationPage> with SingleTickerProviderStateMixin {
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final GeoTrackerService _geoTracker = GeoTrackerService();
  final MapController _mapController = MapController();
  // Animation pour le zoom au survol
  late AnimationController _zoomAnimationController;
  late Animation<double> _zoomAnimation;
  bool _isLoading = false;
  bool _isLocationLoading = false;
  bool _showMap = false;
  bool _isTrackingEnabled = false;
  bool _showAdvancedMapSettings = false;
  // Médias
  final List<File> _selectedImages = [];
  final List<File> _selectedVideos = [];
  // Géolocalisation
  Position? _currentPosition;
  String? _currentAddress;
  String? _placeName;
  // Paramètres de carte avancés
  int _maxZoom = 18;
  bool _hdEnabled = false;
  // Liste des utilisateurs avec leur position (pour le suivi temps réel)
  final List<Map<String, dynamic>> _usersPositions = [];
  // Catégorie et visibilité
  String _selectedCategory = 'Général';
  String _selectedVisibility = 'public';
  final List<String> _categories = [
    'Général', 'Actualités', 'Sport', 'Culture', 'Technologie',
    'Voyage', 'Cuisine', 'Santé', 'Éducation', 'Divertissement'
  ];
  final List<String> _visibilities = [
    'public', 'friends', 'private'
  ];
  // Publications existantes
  List<Map<String, dynamic>> _publications = [];
  bool _isLoadingPublications = false;
  List<Map<String, dynamic>> presets = [
    {'name': 'Aucun', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Grayscale', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 100.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Sombre', 'values': {'brightness': 70.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Contraste élevé', 'values': {'brightness': 100.0, 'contrast': 150.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Inversé', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 180.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Flou puissant', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 5.0}},
    {'name': 'Inversion totale', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 100.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Sépia intense', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 100.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Saturation extrême', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 300.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Lumineux', 'values': {'brightness': 150.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Contraste extrême', 'values': {'brightness': 100.0, 'contrast': 200.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Rotation teinte 90°', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 90.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Gris contrasté', 'values': {'brightness': 100.0, 'contrast': 150.0, 'saturate': 100.0, 'grayscale': 50.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Opacité saturée', 'values': {'brightness': 100.0, 'contrast': 100.0, 'saturate': 200.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 60.0, 'blur': 0.0}},
    {'name': 'Sharpen (Texture Améliorée)', 'values': {'brightness': 110.0, 'contrast': 120.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Vintage (Texture Rétro)', 'values': {'brightness': 100.0, 'contrast': 110.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 50.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'High Detail (Texture Détaillée)', 'values': {'brightness': 100.0, 'contrast': 150.0, 'saturate': 120.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Night Mode (Texture Nocturne)', 'values': {'brightness': 80.0, 'contrast': 100.0, 'saturate': 100.0, 'grayscale': 0.0, 'sepia': 0.0, 'hueRotate': 180.0, 'invert': 100.0, 'opacity': 100.0, 'blur': 0.0}},
    {'name': 'Embossed (Texture Relief)', 'values': {'brightness': 50.0, 'contrast': 200.0, 'saturate': 100.0, 'grayscale': 100.0, 'sepia': 0.0, 'hueRotate': 0.0, 'invert': 0.0, 'opacity': 100.0, 'blur': 0.0}},
  ];

  @override
  void initState() {
    super.initState();
    
    // Vérifier si l'utilisateur est connecté
    _checkAuthentication();
    
    // Initialiser l'animation de zoom
    _zoomAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _zoomAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _zoomAnimationController,
      curve: Curves.easeInOut,
    ));
    // Initialiser le socket pour la géolocalisation en temps réel
    _geoTracker.initSocket('http://192.168.1.65:5000');
  
    // Écouter les mises à jour de position des autres utilisateurs
    _geoTracker.onPositionUpdate((data) {
      if (mounted) {
        setState(() {
          final existingIndex = _usersPositions.indexWhere(
            (u) => u['_id'] == data['_id']
          );
          if (existingIndex != -1) {
            _usersPositions[existingIndex] = data;
          } else {
            _usersPositions.add(data);
          }
        });
      }
    });
  }

  // Vérifier l'authentification au démarrage
  Future<void> _checkAuthentication() async {
    final isLoggedIn = await AuthService.isLoggedIn();
    if (!isLoggedIn && mounted) {
      debugPrint('❌ Utilisateur non connecté, redirection vers login');
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    debugPrint('✅ Utilisateur connecté, chargement des publications');
    // Charger les publications existantes
    _loadPublications();
  }

  @override
  void dispose() {
    _zoomAnimationController.dispose();
    _contentController.dispose();
    _tagsController.dispose();
    _geoTracker.disconnect();
    _mapController.dispose();
    super.dispose();
  }

  // Méthode helper pour obtenir le token et vérifier la connexion
  Future<String?> _getTokenOrRedirect() async {
    debugPrint('🔍 Publication: Récupération du token...');
    final token = await AuthService.getAccessToken();
    
    if (token == null || token.isEmpty || token == 'your_access_token_here') {
      debugPrint('❌ Publication: Token invalide ou manquant');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session expirée. Veuillez vous reconnecter.')),
        );
        Navigator.pushReplacementNamed(context, '/login');
      }
      return null;
    }
    
    debugPrint('✅ Publication: Token valide récupéré (premiers 20 caractères): ${token.substring(0, 20)}...');
    return token;
  }

  Future<void> _loadPublications() async {
    setState(() => _isLoadingPublications = true);
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return;
      final response = await http.get(
        Uri.parse('http://192.168.1.65:5000/api/publications'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _publications = List<Map<String, dynamic>>.from(data['publications'] ?? []);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingPublications = false);
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images.map((xFile) => File(xFile.path)));
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sélection images: $e')),
        );
      }
    }
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
      if (video != null) {
        setState(() {
          _selectedVideos.add(File(video.path));
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sélection vidéo: $e')),
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLocationLoading = true);
    try {
      // Demander les permissions
      final permission = await Permission.location.request();
      if (permission.isGranted) {
        // Obtenir la position actuelle
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        setState(() {
          _currentPosition = position;
          _currentAddress = 'Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)}';
          _placeName = 'Position actuelle';
        });
        // Centrer la carte sur la position actuelle si la carte est affichée
        if (_showMap) {
          _mapController.move(
            LatLng(position.latitude, position.longitude),
            _maxZoom.toDouble(),
          );
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Position obtenue avec succès')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permission de localisation refusée')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur géolocalisation: $e')),
        );
      }
    } finally {
      setState(() => _isLocationLoading = false);
    }
  }

  void _showMapPicker() {
    setState(() => _showMap = true);
  }

  // Activer/Désactiver le suivi en temps réel
  Future<void> _toggleRealTimeTracking() async {
    if (_isTrackingEnabled) {
      // Arrêter le suivi
      _geoTracker.stopTracking();
      setState(() => _isTrackingEnabled = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🛑 Suivi en temps réel désactivé')),
        );
      }
    } else {
      // Démarrer le suivi
      try {
        final userData = await AuthService.getUserData();
        final String? userId = userData?['_id'];
        if (userId == null) {
          throw Exception('User ID non disponible. Veuillez vous reconnecter.');
        }
        await _geoTracker.startTracking(userId);
        setState(() => _isTrackingEnabled = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Suivi en temps réel activé')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('❌ Erreur: $e')),
          );
        }
      }
    }
  }

  // Basculer les paramètres avancés de la carte
  void _toggleAdvancedMapSettings() {
    setState(() => _showAdvancedMapSettings = !_showAdvancedMapSettings);
  }

  // Activer/Désactiver le mode HD
  void _toggleHD() {
    setState(() {
      _hdEnabled = !_hdEnabled;
      _maxZoom = _hdEnabled ? 22 : 18;
    });
  }

  Future<void> _publishPost() async {
    if (_contentController.text.trim().isEmpty && _selectedImages.isEmpty && _selectedVideos.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez ajouter du contenu, une image ou une vidéo')),
        );
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) {
        setState(() => _isLoading = false);
        return;
      }
      // Créer la requête multipart
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.65:5000/api/publications'),
      );
      request.headers['Authorization'] = 'Bearer $accessToken';
      // Ajouter les champs texte
      request.fields['content'] = _contentController.text.trim();
      request.fields['type'] = _selectedImages.isNotEmpty ? 'photo' : _selectedVideos.isNotEmpty ? 'video' : 'text';
      request.fields['category'] = _selectedCategory;
      request.fields['visibility'] = _selectedVisibility;
      // Ajouter les tags
      if (_tagsController.text.trim().isNotEmpty) {
        request.fields['tags'] = _tagsController.text.trim();
      }
      // Ajouter la géolocalisation
      if (_currentPosition != null) {
        request.fields['latitude'] = _currentPosition!.latitude.toString();
        request.fields['longitude'] = _currentPosition!.longitude.toString();
        if (_currentAddress != null) request.fields['address'] = _currentAddress!;
        if (_placeName != null) request.fields['placeName'] = _placeName!;
      }
      // Ajouter les images
      for (int i = 0; i < _selectedImages.length; i++) {
        final file = _selectedImages[i];
        request.files.add(await http.MultipartFile.fromPath(
          'media',
          file.path,
          filename: 'image_$i.jpg',
        ));
      }
      // Ajouter les vidéos
      for (int i = 0; i < _selectedVideos.length; i++) {
        final file = _selectedVideos[i];
        request.files.add(await http.MultipartFile.fromPath(
          'media',
          file.path,
          filename: 'video_$i.mp4',
        ));
      }
      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var data = jsonDecode(responseData);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Publication créée avec succès !')),
          );
          _clearForm();
          _loadPublications(); // Recharger les publications
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Erreur lors de la publication')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de connexion: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearForm() {
    _contentController.clear();
    _tagsController.clear();
    _selectedImages.clear();
    _selectedVideos.clear();
    _currentPosition = null;
    _currentAddress = null;
    _placeName = null;
    _selectedCategory = 'Général';
    _selectedVisibility = 'public';
  }

  Future<void> _deletePublication(String publicationId) async {
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return;
      final response = await http.delete(
        Uri.parse('http://192.168.1.65:5000/api/publications/$publicationId'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Publication supprimée')),
          );
          _loadPublications();
        }
      } else {
        final data = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Erreur lors de la suppression')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de connexion: $e')),
        );
      }
    }
  }

  Future<List<File>> _pickImagesForEdit() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      return images.map((xFile) => File(xFile.path)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<File?> _pickVideoForEdit() async {
    try {
      final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
      return video != null ? File(video.path) : null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _getLocationForEdit() async {
    try {
      final permission = await Permission.location.request();
      if (permission.isGranted) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        return {
          'position': position,
          'address': 'Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)}',
          'placeName': 'Position actuelle',
        };
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _editPublication(Map<String, dynamic> publication) async {
    final TextEditingController contentController = TextEditingController(text: publication['content'] ?? '');
    // Pré-remplir les médias existants
    List<File> selectedImages = [];
    List<File> selectedVideos = [];
    // Pour simplifier, on ne pré-remplit pas les médias existants pour cette implémentation
    // Dans une vraie implémentation, il faudrait récupérer les fichiers depuis les URLs
    Position? selectedLocation = publication['location'] != null
        ? Position(
            latitude: publication['location']['coordinates'][1],
            longitude: publication['location']['coordinates'][0],
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            heading: 0,
            speed: 0,
            speedAccuracy: 0,
            altitudeAccuracy: 0,
            headingAccuracy: 0,
          )
        : null;
    String? selectedAddress = publication['location']?['address'];
    String? selectedPlaceName = publication['location']?['placeName'];
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Modifier la publication'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(
                    labelText: 'Contenu',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                // Médias sélectionnés
                if (selectedImages.isNotEmpty || selectedVideos.isNotEmpty)
                  SizedBox(
                    height: 100,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ...selectedImages.map((image) => Row(
                          children: [
                            Container(
                              width: 80,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  image: FileImage(image),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white),
                                onPressed: () {
                                  setState(() => selectedImages.remove(image));
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        )),
                        ...selectedVideos.map((video) => Row(
                          children: [
                            Container(
                              width: 80,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey.shade300,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.videocam, color: Colors.grey),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () {
                                      setState(() => selectedVideos.remove(video));
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        )),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                // Localisation
                if (selectedLocation != null)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedPlaceName ?? selectedAddress ?? 'Position sélectionnée',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () {
                            setState(() {
                              selectedLocation = null;
                              selectedAddress = null;
                              selectedPlaceName = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await _pickImagesForEdit();
                          if (result.isNotEmpty && mounted) {
                            setState(() {
                              selectedImages.addAll(result);
                            });
                          }
                        },
                        icon: const Icon(Icons.image),
                        label: const Text('Images'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await _pickVideoForEdit();
                          if (result != null && mounted) {
                            setState(() {
                              selectedVideos.add(result);
                            });
                          }
                        },
                        icon: const Icon(Icons.videocam),
                        label: const Text('Vidéo'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await _getLocationForEdit();
                    if (result != null && mounted) {
                      setState(() {
                        selectedLocation = result['position'];
                        selectedAddress = result['address'];
                        selectedPlaceName = result['placeName'];
                      });
                    }
                  },
                  icon: const Icon(Icons.location_on),
                  label: const Text('Localisation'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final result = await _updatePublication(
                  publication['_id'],
                  contentController.text,
                  selectedImages,
                  selectedVideos,
                  selectedLocation,
                  selectedAddress,
                  selectedPlaceName,
                );
                // Utiliser addPostFrameCallback pour éviter les avertissements use_build_context_synchronously
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  if (result == 'success') {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Publication modifiée')),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result == 'error' ? 'Erreur lors de la modification' : 'Erreur de connexion')),
                    );
                  }
                });
              },
              child: const Text('Modifier'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _updatePublication(
    String publicationId,
    String content,
    List<File> images,
    List<File> videos,
    Position? location,
    String? address,
    String? placeName,
  ) async {
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return 'network_error';
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('http://192.168.1.65:5000/api/publications/$publicationId'),
      );
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.fields['content'] = content;
      if (location != null) {
        request.fields['latitude'] = location.latitude.toString();
        request.fields['longitude'] = location.longitude.toString();
        if (address != null) request.fields['address'] = address;
        if (placeName != null) request.fields['placeName'] = placeName;
      }
      // Ajouter les images
      for (var image in images) {
        request.files.add(await http.MultipartFile.fromPath('media', image.path));
      }
      // Ajouter les vidéos
      for (var video in videos) {
        request.files.add(await http.MultipartFile.fromPath('media', video.path));
      }
      final response = await request.send();
      if (response.statusCode == 200) {
        _loadPublications(); // Recharger pour mettre à jour la liste
        return 'success';
      } else {
        return 'error';
      }
    } catch (e) {
      return 'network_error';
    }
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
                Theme.of(context).primaryColor.withValues(alpha: 0.15),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                        color: Colors.blue.shade900,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Publications',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Formulaire de création
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Text input
                              TextField(
                                controller: _contentController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: 'Écrivez votre publication...',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Tags input
                              TextField(
                                controller: _tagsController,
                                decoration: InputDecoration(
                                  hintText: 'Tags (séparés par des virgules)...',
                                  prefixIcon: const Icon(Icons.tag),
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Catégorie et visibilité
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _selectedCategory,
                                      decoration: const InputDecoration(
                                        labelText: 'Catégorie',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: _categories.map((category) {
                                        return DropdownMenuItem(
                                          value: category,
                                          child: Text(category),
                                        );
                                      }).toList(),
                                      onChanged: (value) {
                                        setState(() => _selectedCategory = value!);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _selectedVisibility,
                                      decoration: const InputDecoration(
                                        labelText: 'Visibilité',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: _visibilities.map((visibility) {
                                        return DropdownMenuItem(
                                          value: visibility,
                                          child: Text(visibility),
                                        );
                                      }).toList(),
                                      onChanged: (value) {
                                        setState(() => _selectedVisibility = value!);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // Médias sélectionnés
                              ...(_selectedImages.isNotEmpty || _selectedVideos.isNotEmpty
                                  ? [
                                      SizedBox(
                                        height: 100,
                                        child: ListView(
                                          scrollDirection: Axis.horizontal,
                                          children: [
                                            ..._selectedImages.map((image) => Row(
                                              children: [
                                                Container(
                                                  width: 80,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(8),
                                                    image: DecorationImage(
                                                      image: FileImage(image),
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                  child: IconButton(
                                                    icon: const Icon(Icons.close, color: Colors.white),
                                                    onPressed: () {
                                                      setState(() => _selectedImages.remove(image));
                                                    },
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                              ],
                                            )),
                                            ..._selectedVideos.map((video) => Row(
                                              children: [
                                                Container(
                                                  width: 80,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(8),
                                                    color: Colors.grey.shade300,
                                                  ),
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(Icons.videocam, color: Colors.grey),
                                                      IconButton(
                                                        icon: const Icon(Icons.close, size: 16),
                                                        onPressed: () {
                                                          setState(() => _selectedVideos.remove(video));
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                              ],
                                            )),
                                          ],
                                        ),
                                      ),
                                    ]
                                  : []),
                              const SizedBox(height: 16),
                              // Localisation
                              ...(_currentPosition != null
                                  ? [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.green.shade200),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.location_on, color: Colors.green),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _placeName ?? _currentAddress ?? 'Position actuelle',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.close, size: 16),
                                              onPressed: () {
                                                setState(() {
                                                  _currentPosition = null;
                                                  _currentAddress = null;
                                                  _placeName = null;
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ]
                                  : []),
                              const SizedBox(height: 16),
                              // Carte OpenStreetMap avec flutter_map
                              ...(_showMap
                                  ? [
                                      Stack(
                                        children: [
                                          Container(
                                            height: 400,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.grey.shade300),
                                            ),
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(8),
                                              child: MouseRegion(
                                                onEnter: (_) => _zoomAnimationController.forward(),
                                                onExit: (_) => _zoomAnimationController.reverse(),
                                                child: ScaleTransition(
                                                  scale: _zoomAnimation,
                                                  child: FlutterMap(
                                                    mapController: _mapController,
                                                    options: MapOptions(
                                                      initialCenter: LatLng(
                                                        _currentPosition?.latitude ?? 48.8566,
                                                        _currentPosition?.longitude ?? 2.3522,
                                                      ),
                                                      initialZoom: 13.0,
                                                      maxZoom: _maxZoom.toDouble(),
                                                      onTap: (tapPosition, point) {
                                                        setState(() {
                                                          _currentPosition = Position(
                                                            latitude: point.latitude,
                                                            longitude: point.longitude,
                                                            timestamp: DateTime.now(),
                                                            accuracy: 0,
                                                            altitude: 0,
                                                            heading: 0,
                                                            speed: 0,
                                                            speedAccuracy: 0,
                                                            altitudeAccuracy: 0,
                                                            headingAccuracy: 0,
                                                          );
                                                          _currentAddress = 'Lat: ${point.latitude.toStringAsFixed(6)}, Lng: ${point.longitude.toStringAsFixed(6)}';
                                                          _placeName = 'Position sélectionnée';
                                                        });
                                                      },
                                                    ),
                                                    children: [
                                                      TileLayer(
                                                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                                        userAgentPackageName: 'com.example.one8',
                                                        maxZoom: _maxZoom.toDouble(),
                                                        maxNativeZoom: _hdEnabled ? 22 : 19,
                                                        tileSize: 256,
                                                        retinaMode: _hdEnabled,
                                                        keepBuffer: 2,
                                                      ),
                                                      // Marqueurs des autres utilisateurs (suivi temps réel)
                                                      if (_usersPositions.isNotEmpty)
                                                        MarkerLayer(
                                                          markers: _usersPositions.map((user) {
                                                            return Marker(
                                                              point: LatLng(
                                                                user['latitude'],
                                                                user['longitude'],
                                                              ),
                                                              width: 80,
                                                              height: 80,
                                                              child: Column(
                                                                children: [
                                                                  const Icon(
                                                                    Icons.person_pin_circle,
                                                                    color: Colors.blue,
                                                                    size: 35,
                                                                  ),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal: 4,
                                                                      vertical: 2,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white,
                                                                      borderRadius: BorderRadius.circular(4),
                                                                    ),
                                                                    child: Text(
                                                                      user['name'] ?? 'User',
                                                                      style: const TextStyle(
                                                                        fontSize: 10,
                                                                        fontWeight: FontWeight.bold,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            );
                                                          }).toList(),
                                                        ),
                                                      // Marqueur de position actuelle
                                                      if (_currentPosition != null)
                                                        MarkerLayer(
                                                          markers: [
                                                            Marker(
                                                              point: LatLng(
                                                                _currentPosition!.latitude,
                                                                _currentPosition!.longitude,
                                                              ),
                                                              width: 80,
                                                              height: 80,
                                                              child: Column(
                                                                children: [
                                                                  const Icon(
                                                                    Icons.location_on,
                                                                    color: Colors.red,
                                                                    size: 40,
                                                                  ),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal: 4,
                                                                      vertical: 2,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white,
                                                                      borderRadius: BorderRadius.circular(4),
                                                                    ),
                                                                    child: const Text(
                                                                      'Vous',
                                                                      style: TextStyle(
                                                                        fontSize: 10,
                                                                        fontWeight: FontWeight.bold,
                                                                        color: Colors.red,
                                                                      ),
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
                                          // Panneau de paramètres avancés
                                          if (_showAdvancedMapSettings)
                                            Positioned(
                                              top: 10,
                                              left: 10,
                                              child: Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(8),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withValues(alpha: 0.2),
                                                      blurRadius: 6,
                                                    ),
                                                  ],
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Text(
                                                      'Paramètres carte',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      children: [
                                                        Checkbox(
                                                          value: _hdEnabled,
                                                          onChanged: (val) => _toggleHD(),
                                                        ),
                                                        const Text('Mode HD'),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      children: [
                                                        const Text('Zoom max: '),
                                                        SizedBox(
                                                          width: 60,
                                                          child: TextField(
                                                            keyboardType: TextInputType.number,
                                                            decoration: const InputDecoration(
                                                              isDense: true,
                                                              contentPadding: EdgeInsets.all(8),
                                                            ),
                                                            controller: TextEditingController(
                                                              text: _maxZoom.toString(),
                                                            ),
                                                            onSubmitted: (value) {
                                                              final zoom = int.tryParse(value);
                                                              if (zoom != null && zoom >= 1 && zoom <= 24) {
                                                                setState(() => _maxZoom = zoom);
                                                              }
                                                            },
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          // Boutons de contrôle
                                          Positioned(
                                            top: 10,
                                            right: 10,
                                            child: Column(
                                              children: [
                                                // Bouton paramètres
                                                FloatingActionButton.small(
                                                  heroTag: 'settings',
                                                  onPressed: _toggleAdvancedMapSettings,
                                                  backgroundColor: Colors.white,
                                                  child: Icon(
                                                    _showAdvancedMapSettings ? Icons.close : Icons.settings,
                                                    color: Colors.blue,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                // Bouton suivi temps réel
                                                FloatingActionButton.small(
                                                  heroTag: 'tracking',
                                                  onPressed: _toggleRealTimeTracking,
                                                  backgroundColor: _isTrackingEnabled ? Colors.green : Colors.white,
                                                  child: Icon(
                                                    _isTrackingEnabled ? Icons.gps_fixed : Icons.gps_not_fixed,
                                                    color: _isTrackingEnabled ? Colors.white : Colors.blue,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                // Bouton centrer sur ma position
                                                FloatingActionButton.small(
                                                  heroTag: 'center',
                                                  onPressed: () async {
                                                    if (_currentPosition != null) {
                                                      _mapController.move(
                                                        LatLng(
                                                          _currentPosition!.latitude,
                                                          _currentPosition!.longitude,
                                                        ),
                                                        15.0,
                                                      );
                                                    } else {
                                                      await _getCurrentLocation();
                                                    }
                                                  },
                                                  backgroundColor: Colors.white,
                                                  child: const Icon(Icons.my_location, color: Colors.blue),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ]
                                  : []),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Options
                        Row(
                          children: [
                            Expanded(
                              child: _buildOptionButton(
                                Icons.image,
                                'Photo',
                                Colors.purple,
                                _pickImages,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildOptionButton(
                                Icons.videocam,
                                'Vidéo',
                                Colors.red,
                                _pickVideo,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildOptionButton(
                                _isLocationLoading ? Icons.location_searching : Icons.location_on,
                                'Lieu',
                                Colors.green,
                                _isLocationLoading ? null : _getCurrentLocation,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Bouton carte
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _showMapPicker,
                            icon: const Icon(Icons.map),
                            label: const Text('Choisir sur la carte'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              side: BorderSide(color: Colors.blue.shade300),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        // Publish button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _publishPost,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text(
                                    'Publier',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        // Liste des publications
                        ...(_isLoadingPublications
                            ? [const Center(child: CircularProgressIndicator())]
                            : _publications.isEmpty
                                ? [
                                    const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(40),
                                        child: Text(
                                          'Aucune publication pour le moment',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                  ]
                                : _publications.map((publication) => _buildPublicationCard(publication)).toList()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton(IconData icon, String label, Color color, VoidCallback? onPressed) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicationCard(Map<String, dynamic> publication) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header avec actions
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: publication['userId']?['profileImage'] != null
                      ? NetworkImage(publication['userId']['profileImage'])
                      : null,
                  child: publication['userId']?['profileImage'] == null
                      ? Text((publication['userId']?['name'] ?? 'U')[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        publication['userId']?['name'] ?? 'Utilisateur',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _formatDate(publication['createdAt']),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _editPublication(publication);
                    } else if (value == 'delete') {
                      _deletePublication(publication['_id']);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                    const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Contenu
            Text(publication['content'] ?? ''),
            const SizedBox(height: 12),
            // Médias
            ...(publication['media'] != null && (publication['media'] as List).isNotEmpty
                ? [
                    SizedBox(
                      height: 200,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: (publication['media'] as List).map<Widget>((media) {
                          final mediaData = media as Map<String, dynamic>;
                          return Row(
                            children: [
                              Container(
                                width: 200,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: mediaData['type'] == 'image'
                                      ? DecorationImage(
                                          image: NetworkImage(mediaData['url']),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: mediaData['type'] == 'video'
                                    ? const Center(child: Icon(Icons.videocam, size: 48, color: Colors.white))
                                    : null,
                              ),
                              const SizedBox(width: 8),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ]
                : []),
            const SizedBox(height: 12),
            // Localisation
            ...(publication['location'] != null
                ? [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on, size: 16, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            publication['location']['placeName'] ?? publication['location']['address'] ?? 'Lieu',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ]
                : []),
            // Actions
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.thumb_up_outlined, size: 20),
                  onPressed: () => _likePublication(publication['_id']),
                ),
                Text('${(publication['likes'] as List?)?.length ?? 0}'),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.comment_outlined, size: 20),
                  onPressed: () => _showComments(publication['_id']),
                ),
                Text('${(publication['comments'] as List?)?.length ?? 0}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _likePublication(String publicationId) async {
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return;
      final response = await http.post(
        Uri.parse('http://192.168.1.65:5000/api/publications/$publicationId/like'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode == 200) {
        _loadPublications(); // Recharger pour mettre à jour les likes
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> _loadComments(String publicationId) async {
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return [];
      final response = await http.get(
        Uri.parse('http://192.168.1.65:5000/api/publications/$publicationId/comments'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['comments'] ?? []);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  void _showComments(String publicationId) {
    final TextEditingController commentController = TextEditingController();
    List<Map<String, dynamic>> comments = [];
    bool isLoadingComments = true;
    // Charger les commentaires depuis l'API
    _loadComments(publicationId).then((loadedComments) {
      if (mounted) {
        // Mettre à jour l'état du dialog si nécessaire
        comments = loadedComments;
        isLoadingComments = false;
      }
    });
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Commentaires'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Liste des commentaires
                if (isLoadingComments)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  )
                else if (comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Aucun commentaire pour le moment',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: comment['userId']?['profileImage'] != null
                                ? NetworkImage(comment['userId']['profileImage'])
                                : null,
                            child: comment['userId']?['profileImage'] == null
                                ? Text((comment['userId']?['name'] ?? 'U')[0].toUpperCase())
                                : null,
                          ),
                          title: Text(comment['userId']?['name'] ?? 'Utilisateur'),
                          subtitle: Text(comment['content'] ?? ''),
                          trailing: Text(
                            _formatDate(comment['createdAt'] ?? DateTime.now().toIso8601String()),
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        );
                      },
                    ),
                  ),
                const Divider(),
                // Ajouter un commentaire
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        decoration: const InputDecoration(
                          hintText: 'Écrire un commentaire...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: () async {
                        if (commentController.text.trim().isNotEmpty) {
                          await _addComment(publicationId, commentController.text.trim());
                          commentController.clear();
                          // Recharger les commentaires depuis l'API
                          setState(() => isLoadingComments = true);
                          final updatedComments = await _loadComments(publicationId);
                          if (mounted) {
                            setState(() {
                              comments = updatedComments;
                              isLoadingComments = false;
                            });
                          }
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addComment(String publicationId, String content) async {
    try {
      final accessToken = await _getTokenOrRedirect();
      if (accessToken == null) return;
      final response = await http.post(
        Uri.parse('http://192.168.1.65:5000/api/publications/$publicationId/comments'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'content': content}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Le commentaire a été ajouté avec succès
        _loadPublications(); // Recharger les publications pour mettre à jour le compteur de commentaires
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'ajout du commentaire: $e')),
        );
      }
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inDays > 0) {
        return '${difference.inDays}j';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}min';
      } else {
        return 'Maintenant';
      }
    } catch (e) {
      return '';
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}