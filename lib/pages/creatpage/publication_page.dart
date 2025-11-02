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
import 'dart:math' as math;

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
  // Nouvelles fonctionnalités
  List<Map<String, dynamic>> tileOptions = [
    {
      'name': 'OpenStreetMap',
      'url': 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
      'attribution': '&copy; <a href="https://www.openstreetmap.org/">OSM</a>',
      'subdomains': 'abc',
    },
    {
      'name': 'OpenTopoMap',
      'url': 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
      'attribution': '&copy; <a href="https://opentopomap.org/">OpenTopoMap</a>',
      'subdomains': 'abc',
    },
    {
      'name': 'Carto Positron',
      'url': 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
      'attribution': '&copy; <a href="https://carto.com/">Carto</a>',
      'subdomains': 'abcd',
    },
    {
      'name': 'Carto Dark Matter',
      'url': 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
      'attribution': '&copy; <a href="https://carto.com/">Carto</a>',
      'subdomains': 'abcd',
      'maxZoom': 19,
    },
    {
      'name': 'Esri World Imagery (Satellite)',
      'url': 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      'attribution': 'Tiles © Esri',
      'maxZoom': 19,
    },
    {
      'name': 'OSM Humanitarian',
      'url': 'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
      'attribution': '&copy; <a href="https://www.openstreetmap.fr/">OSM France</a>, Humanitarian OSM',
      'subdomains': 'abc',
      'maxZoom': 20,
    },
    {
      'name': 'OpenCycleMap',
      'url': 'https://{s}.tile.thunderforest.com/cycle/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Transport',
      'url': 'https://{s}.tile.thunderforest.com/transport/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Paysage',
      'url': 'https://{s}.tile.thunderforest.com/landscape/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'En plein air',
      'url': 'https://{s}.tile.thunderforest.com/outdoors/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Transport sombre',
      'url': 'https://{s}.tile.thunderforest.com/transport-dark/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Carte de la colonne vertébrale',
      'url': 'https://{s}.tile.thunderforest.com/spinal-map/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Pionnier',
      'url': 'https://{s}.tile.thunderforest.com/pioneer/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Atlas mobile',
      'url': 'https://{s}.tile.thunderforest.com/mobile-atlas/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Quartier',
      'url': 'https://{s}.tile.thunderforest.com/neighbourhood/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
    {
      'name': 'Atlas',
      'url': 'https://{s}.tile.thunderforest.com/atlas/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
      'attribution': '&copy; <a href="https://www.thunderforest.com/">Thunderforest</a> &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      'subdomains': 'abc',
      'maxZoom': 22,
    },
  ];
  String _activeTileName = 'OpenStreetMap';
  Map<String, double> _filterValues = {
    'brightness': 100.0,
    'contrast': 100.0,
    'saturate': 100.0,
    'grayscale': 0.0,
    'sepia': 0.0,
    'hueRotate': 0.0,
    'invert': 0.0,
    'opacity': 100.0,
    'blur': 0.0,
  };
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
  bool _showLayerControl = false;
  bool _placingMarker = false;
  bool _showMarkerControl = false;
  List<Map<String, dynamic>> _markers = [];
  @override
  void initState() {
    super.initState();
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
   
    // Charger les publications existantes
    _loadPublications();
    // Ajout pour marqueurs
    _geoTracker.socket.on('allMarkers', (data) {
      if (data is List) {
        setState(() => _markers = data.cast<Map<String, dynamic>>());
      }
    });
    _geoTracker.socket.on('newMarker', (data) {
      if (mounted) {
        setState(() => _markers.add(data));
      }
    });
    _geoTracker.socket.on('updatedMarker', (data) {
      if (mounted) {
        setState(() {
          int idx = _markers.indexWhere((m) => m['_id'] == data['_id']);
          if (idx != -1) _markers[idx] = data;
        });
      }
    });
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
  Future<void> _loadPublications() async {
    setState(() => _isLoadingPublications = true);
    try {
      const String accessToken = 'your_access_token_here';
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
        const String userId = 'your_user_id_here'; // Remplacer par l'ID utilisateur réel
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
  // Fonctions pour matrices de filtres
  List<double> _identityMatrix() {
    return <double>[
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _brightnessMatrix(double value) {
    return <double>[
      value, 0, 0, 0, 0,
      0, value, 0, 0, 0,
      0, 0, value, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _contrastMatrix(double value) {
    double intercept = -(0.5 * value) + 0.5;
    return <double>[
      value, 0, 0, 0, intercept,
      0, value, 0, 0, intercept,
      0, 0, value, 0, intercept,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _saturateMatrix(double value) {
    double x = ((value - 1) * 0.3086) + 1;
    double y = (value - 1) * 0.6094;
    double z = (value - 0) * 0.0820;
    return <double>[
      x, y, z, 0, 0,
      y, x, z, 0, 0,
      z, y, x, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _grayscaleMatrix(double value) {
    double lumR = 0.2126;
    double lumG = 0.7152;
    double lumB = 0.0722;
    double ig = 1 - value;
    return <double>[
      lumR * value + ig, lumG * value, lumB * value, 0, 0,
      lumR * value, lumG * value + ig, lumB * value, 0, 0,
      lumR * value, lumG * value, lumB * value + ig, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _sepiaMatrix(double value) {
    double ig = 1 - value;
    return _blendMatrices(_identityMatrix(), <double>[
      0.393, 0.769, 0.189, 0, 0,
      0.349, 0.686, 0.168, 0, 0,
      0.272, 0.534, 0.131, 0, 0,
      0, 0, 0, 1, 0,
    ], value);
  }

  List<double> _hueRotateMatrix(double degrees) {
    double rad = degrees * math.pi / 180;
    double cos = math.cos(rad);
    double sin = math.sin(rad);
    return <double>[
      0.213 + cos * 0.787 - sin * 0.213, 0.715 - cos * 0.715 - sin * 0.715, 0.072 - cos * 0.072 + sin * 0.928, 0, 0,
      0.213 - cos * 0.213 + sin * 0.143, 0.715 + cos * 0.285 + sin * 0.140, 0.072 - cos * 0.072 - sin * 0.283, 0, 0,
      0.213 - cos * 0.213 - sin * 0.787, 0.715 - cos * 0.715 + sin * 0.715, 0.072 + cos * 0.928 + sin * 0.072, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _invertMatrix(double value) {
    double ni = 1 - 2 * value;
    double ti = value;
    return <double>[
      ni, 0, 0, 0, ti,
      0, ni, 0, 0, ti,
      0, 0, ni, 0, ti,
      0, 0, 0, 1, 0,
    ];
  }

  List<double> _blendMatrices(List<double> m1, List<double> m2, double t) {
    List<double> res = List<double>.filled(20, 0);
    for (int i = 0; i < 20; i++) {
      res[i] = m1[i] * (1 - t) + m2[i] * t;
    }
    return res;
  }

  List<double> _composeMatrices(List<double> a, List<double> b) {
    List<double> resTransform = List<double>.filled(16, 0);
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        for (int k = 0; k < 4; k++) {
          resTransform[i * 4 + j] += a[i * 5 + k] * b[k * 5 + j];
        }
      }
    }
    List<double> resTranslate = List<double>.filled(4, 0);
    for (int i = 0; i < 4; i++) {
      resTranslate[i] = a[i * 5 + 4];
      for (int k = 0; k < 4; k++) {
        resTranslate[i] += a[i * 5 + k] * b[k * 5 + 4];
      }
    }
    List<double> res = List<double>.filled(20, 0);
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        res[i * 5 + j] = resTransform[i * 4 + j];
      }
      res[i * 5 + 4] = resTranslate[i];
    }
    return res;
  }

  List<double> _getCombinedFilterMatrix() {
    var m = _identityMatrix();
    m = _composeMatrices(m, _brightnessMatrix(_filterValues['brightness']! / 100));
    m = _composeMatrices(m, _contrastMatrix(_filterValues['contrast']! / 100));
    m = _composeMatrices(m, _saturateMatrix(_filterValues['saturate']! / 100));
    m = _composeMatrices(m, _grayscaleMatrix(_filterValues['grayscale']! / 100));
    m = _composeMatrices(m, _sepiaMatrix(_filterValues['sepia']! / 100));
    m = _composeMatrices(m, _hueRotateMatrix(_filterValues['hueRotate']!));
    m = _composeMatrices(m, _invertMatrix(_filterValues['invert']! / 100));
    return m;
  }

  Widget _tileBuilder(BuildContext context, Widget tileWidget, TileImage tile) {
    Widget w = tileWidget;
    w = Opacity(opacity: _filterValues['opacity']! / 100, child: w);
    final matrix = _getCombinedFilterMatrix();
    w = ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: w);
    // Blur not supported easily, skipped
    return w;
  }

  void _handlePresetChange(String name) {
    final selectedPreset = presets.firstWhere((p) => p['name'] == name);
    setState(() => _filterValues = Map.from(selectedPreset['values']));
  }

  Future<void> _showMarkerDialog(Map<String, dynamic> marker) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(marker['title'] ?? 'Sans titre'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(marker['comment'] ?? 'Sans commentaire'),
              const SizedBox(height: 8),
              if (marker['photos'] != null && (marker['photos'] as List).isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.horizontal(
                    children: (marker['photos'] as List).map((url) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Image.network(url, width: 80, fit: BoxFit.cover),
                    )).toList(),
                  ),
                ),
              if (marker['videos'] != null && (marker['videos'] as List).isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.horizontal(
                    children: (marker['videos'] as List).map((url) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        width: 80,
                        color: Colors.grey.shade300,
                        child: const Center(child: Icon(Icons.videocam, size: 40)),
                      ),
                    )).toList(),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          if (marker['userId'] == 'your_user_id_here')
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showEditMarkerDialog(marker);
              },
              child: const Text('Éditer'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMarkerDialog(LatLng pos) async {
    List<File> photosFiles = [];
    List<File> videosFiles = [];
    String title = '';
    String comment = '';
    String color = '#ff0000';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajouter Marqueur'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  onChanged: (v) => title = v,
                  decoration: const InputDecoration(labelText: 'Titre'),
                ),
                TextField(
                  onChanged: (v) => comment = v,
                  decoration: const InputDecoration(labelText: 'Commentaire'),
                  maxLines: 3,
                ),
                TextField(
                  onChanged: (v) => color = v,
                  decoration: const InputDecoration(labelText: 'Couleur (hex)', hintText: '#ff0000'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final images = await _picker.pickMultiImage();
                    if (images.isNotEmpty) {
                      setDialogState(() => photosFiles.addAll(images.map((x) => File(x.path))));
                    }
                  },
                  child: const Text('Ajouter Photos'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final video = await _picker.pickVideo(source: ImageSource.gallery);
                    if (video != null) {
                      setDialogState(() => videosFiles.add(File(video.path)));
                    }
                  },
                  child: const Text('Ajouter Vidéo'),
                ),
                if (photosFiles.isNotEmpty || videosFiles.isNotEmpty)
                  SizedBox(
                    height: 100,
                    child: ListView.horizontal(
                      children: [
                        ...photosFiles.map((file) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Image.file(file, width: 80, fit: BoxFit.cover),
                        )),
                        ...videosFiles.map((file) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Container(
                            width: 80,
                            color: Colors.grey.shade300,
                            child: const Center(child: Icon(Icons.videocam)),
                          ),
                        )),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sauvegarder')),
          ],
        ),
      ),
    );
    if (result == true) {
      var request = http.MultipartRequest('POST', Uri.parse('http://192.168.1.65:5000/markers'));
      request.fields['latitude'] = pos.latitude.toString();
      request.fields['longitude'] = pos.longitude.toString();
      request.fields['title'] = title;
      request.fields['comment'] = comment;
      request.fields['color'] = color;
      request.fields['userId'] = 'your_user_id_here';
      for (var f in photosFiles) {
        request.files.add(await http.MultipartFile.fromPath('photos', f.path));
      }
      for (var f in videosFiles) {
        request.files.add(await http.MultipartFile.fromPath('videos', f.path));
      }
      await request.send();
    }
  }

  Future<void> _showEditMarkerDialog(Map<String, dynamic> marker) async {
    List<File> photosFiles = [];
    List<File> videosFiles = [];
    String title = marker['title'] ?? '';
    String comment = marker['comment'] ?? '';
    String color = marker['color'] ?? '#ff0000';
    List<String> existingPhotos = List<String>.from(marker['photos'] ?? []);
    List<String> existingVideos = List<String>.from(marker['videos'] ?? []);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Éditer Marqueur'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  onChanged: (v) => title = v,
                  decoration: const InputDecoration(labelText: 'Titre'),
                  controller: TextEditingController(text: title),
                ),
                TextField(
                  onChanged: (v) => comment = v,
                  decoration: const InputDecoration(labelText: 'Commentaire'),
                  maxLines: 3,
                  controller: TextEditingController(text: comment),
                ),
                TextField(
                  onChanged: (v) => color = v,
                  decoration: const InputDecoration(labelText: 'Couleur (hex)', hintText: '#ff0000'),
                  controller: TextEditingController(text: color),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final images = await _picker.pickMultiImage();
                    if (images.isNotEmpty) {
                      setDialogState(() => photosFiles.addAll(images.map((x) => File(x.path))));
                    }
                  },
                  child: const Text('Ajouter Photos'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final video = await _picker.pickVideo(source: ImageSource.gallery);
                    if (video != null) {
                      setDialogState(() => videosFiles.add(File(video.path)));
                    }
                  },
                  child: const Text('Ajouter Vidéo'),
                ),
                if (existingPhotos.isNotEmpty || existingVideos.isNotEmpty || photosFiles.isNotEmpty || videosFiles.isNotEmpty)
                  SizedBox(
                    height: 100,
                    child: ListView.horizontal(
                      children: [
                        ...existingPhotos.map((url) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Image.network(url, width: 80, fit: BoxFit.cover),
                        )),
                        ...existingVideos.map((url) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Container(
                            width: 80,
                            color: Colors.grey.shade300,
                            child: const Center(child: Icon(Icons.videocam)),
                          ),
                        )),
                        ...photosFiles.map((file) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Image.file(file, width: 80, fit: BoxFit.cover),
                        )),
                        ...videosFiles.map((file) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Container(
                            width: 80,
                            color: Colors.grey.shade300,
                            child: const Center(child: Icon(Icons.videocam)),
                          ),
                        )),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sauvegarder')),
          ],
        ),
      ),
    );
    if (result == true) {
      var request = http.MultipartRequest('PATCH', Uri.parse('http://192.168.1.65:5000/markers/${marker['_id']}'));
      request.fields['title'] = title;
      request.fields['comment'] = comment;
      request.fields['color'] = color;
      for (var f in photosFiles) {
        request.files.add(await http.MultipartFile.fromPath('photos', f.path));
      }
      for (var f in videosFiles) {
        request.files.add(await http.MultipartFile.fromPath('videos', f.path));
      }
      await request.send();
    }
  }

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> activeTile = tileOptions.firstWhere((t) => t['name'] == _activeTileName);
    String urlTemplate = activeTile['url'];
    String attribution = activeTile['attribution'];
    String subdomains = activeTile['subdomains'] ?? '';
    int tileMaxZoom = activeTile['maxZoom'] ?? 18;
    return Scaffold(
      body: PatternedBackground(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).primaryColor.withOpacity(0.1),
                Theme.of(context).scaffoldBackgroundColor.withOpacity(0.8),
                Theme.of(context).primaryColor.withOpacity(0.15),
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
                                    color: Colors.black.withOpacity(0.05),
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
                                          value: _selectedCategory,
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
                                          value: _selectedVisibility,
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
                                  if (_selectedImages.isNotEmpty || _selectedVideos.isNotEmpty)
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
                                  const SizedBox(height: 16),
                                  // Localisation
                                  if (_currentPosition != null)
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
                                              _currentAddress ?? 'Position actuelle',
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
                                  const SizedBox(height: 16),
                                  // Carte OpenStreetMap avec flutter_map
                                  if (_showMap)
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
                                                      if (_placingMarker) {
                                                        _placingMarker = false;
                                                        _showAddMarkerDialog(point);
                                                      } else {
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
                                                      }
                                                    },
                                                  ),
                                                  children: [
                                                    TileLayer(
                                                      urlTemplate: urlTemplate,
                                                      userAgentPackageName: 'com.example.one8',
                                                      subdomains: subdomains.isNotEmpty ? subdomains.split('') : [],
                                                      maxZoom: _maxZoom.toDouble(),
                                                      maxNativeZoom: _hdEnabled ? 22 : tileMaxZoom,
                                                      tileSize: 256,
                                                      retinaMode: _hdEnabled,
                                                      keepBuffer: 2,
                                                      tileBuilder: _tileBuilder,
                                                    ),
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
                                                    if (_markers.isNotEmpty)
                                                      MarkerLayer(
                                                        markers: _markers.map((marker) {
                                                          Color markerColor = Color(int.parse(marker['color'].substring(1), radix: 16) + 0xFF000000);
                                                          return Marker(
                                                            point: LatLng(marker['latitude'], marker['longitude']),
                                                            width: 20,
                                                            height: 20,
                                                            child: GestureDetector(
                                                              onTap: () => _showMarkerDialog(marker),
                                                              child: Container(
                                                                decoration: BoxDecoration(
                                                                  color: markerColor,
                                                                  shape: BoxShape.circle,
                                                                  border: Border.all(color: Colors.black, width: 2),
                                                                ),
                                                              ),
                                                            ),
                                                          );
                                                        }).toList(),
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
                                                    color: Colors.black.withOpacity(0.2),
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
                                                  const SizedBox(height: 8),
                                                  DropdownButton<String>(
                                                    value: presets.firstWhere((p) => p['values'].toString() == _filterValues.toString(), orElse: () => presets[0])['name'],
                                                    items: presets.map((p) => DropdownMenuItem(value: p['name'], child: Text(p['name']))).toList(),
                                                    onChanged: (val) => _handlePresetChange(val!),
                                                  ),
                                                  ..._filterValues.entries.map((e) => Column(
                                                    children: [
                                                      Text('${e.key.capitalize()}: ${e.value.toStringAsFixed(0)}'),
                                                      Slider(
                                                        value: e.value,
                                                        min: e.key == 'hueRotate' ? 0 : e.key == 'blur' ? 0 : 0,
                                                        max: e.key == 'hueRotate' ? 360 : e.key == 'blur' ? 10 : e.key == 'saturate' ? 300 : 200,
                                                        onChanged: (v) => setState(() => _filterValues[e.key] = v),
                                                      ),
                                                    ],
                                                  )),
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
                                              const SizedBox(height: 8),
                                              // Bouton couches
                                              FloatingActionButton.small(
                                                heroTag: 'layers',
                                                onPressed: () => setState(() => _showLayerControl = !_showLayerControl),
                                                backgroundColor: Colors.white,
                                                child: Icon(
                                                  _showLayerControl ? Icons.close : Icons.layers,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (_showLayerControl)
                                          Positioned(
                                            top: 10,
                                            right: 70,
                                            child: Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(8),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.2),
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: tileOptions.map((tile) => TextButton(
                                                  onPressed: () => setState(() => _activeTileName = tile['name']),
                                                  child: Text(tile['name']),
                                                )).toList(),
                                              ),
                                            ),
                                          ),
                                        Positioned(
                                          bottom: 10,
                                          right: 10,
                                          child: Column(
                                            children: [
                                              FloatingActionButton.small(
                                                heroTag: 'markers',
                                                onPressed: () => setState(() => _showMarkerControl = !_showMarkerControl),
                                                backgroundColor: Colors.white,
                                                child: Icon(
                                                  _showMarkerControl ? Icons.close : Icons.add_location,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (_showMarkerControl)
                                          Positioned(
                                            bottom: 10,
                                            right: 70,
                                            child: Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(8),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.2),
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              child: TextButton(
                                                onPressed: () => setState(() => _placingMarker = true),
                                                child: const Text('Ajouter un marqueur'),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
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
              )
        ),
      )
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
      const String accessToken = 'your_access_token_here';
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
      const String accessToken = 'your_access_token_here';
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
      const String accessToken = 'your_access_token_here';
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