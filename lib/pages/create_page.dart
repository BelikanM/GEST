import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/patterned_background.dart';
import '../services/geo_tracker_service.dart';
import '../services/auth_service.dart';

class CreatePage extends StatefulWidget {
  const CreatePage({super.key});

  @override
  CreatePageState createState() => CreatePageState();
}

class CreatePageState extends State<CreatePage> with SingleTickerProviderStateMixin {

  final GeoTrackerService _geoTracker = GeoTrackerService();
  final MapController _mapController = MapController();
  final ImagePicker _imagePicker = ImagePicker();

  // Animation pour le zoom au survol
  late AnimationController _zoomAnimationController;
  late Animation<double> _zoomAnimation;

  bool _isLocationLoading = false;
  bool _isTrackingEnabled = false;
  bool _showAdvancedMapSettings = false;
  bool _showLayerControl = false;
  bool _showMarkerControl = false;
  bool _placingMarker = false;

  // Géolocalisation
  Position? _currentPosition;
  String? _currentAddress;
  String? _placeName;

  // Paramètres de carte avancés
  int _maxZoom = 18;
  bool _hdEnabled = false;

  // Couches de carte
  final List<Map<String, dynamic>> _tileLayers = [
    {
      'name': 'OpenStreetMap',
      'url': 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
      'attribution': '© OpenStreetMap contributors',
      'subdomains': 'abc',
    },
    {
      'name': 'OpenTopoMap',
      'url': 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
      'attribution': '© OpenTopoMap',
      'subdomains': 'abc',
    },
    {
      'name': 'Carto Positron',
      'url': 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
      'attribution': '© Carto',
      'subdomains': 'abcd',
    },
    {
      'name': 'Carto Dark Matter',
      'url': 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
      'attribution': '© Carto',
      'subdomains': 'abcd',
    },
    {
      'name': 'Esri World Imagery',
      'url': 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      'attribution': 'Tiles © Esri',
    },
  ];

  int _currentTileIndex = 0;

  // Liste des utilisateurs avec leur position (pour le suivi temps réel)
  final List<Map<String, dynamic>> _usersPositions = [];

  // Marqueurs personnalisés
  final List<Map<String, dynamic>> _customMarkers = [];

  // États pour les modales
  bool _showAddMarkerModal = false;
  LatLng? _newMarkerPosition;

  // Contrôleurs pour les formulaires
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  Color _markerColor = Colors.red;

  // Couleurs prédéfinies pour les marqueurs
  final List<Color> _markerColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.yellow,
    Colors.purple,
    Colors.orange,
    Colors.pink,
    Colors.teal,
  ];

  // Fichiers sélectionnés
  List<XFile> _selectedPhotos = [];
  List<XFile> _selectedVideos = [];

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

    // Obtenir la position actuelle au démarrage
    _getCurrentLocation();

    // Charger les marqueurs existants
    _loadMarkers();
  }

  @override
  void dispose() {
    _zoomAnimationController.dispose();
    _geoTracker.disconnect();
    _mapController.dispose();
    _titleController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  // Changer de couche de carte
  void _changeTileLayer(int index) {
    setState(() => _currentTileIndex = index);
  }

  // Basculer le contrôle des couches
  void _toggleLayerControl() {
    setState(() => _showLayerControl = !_showLayerControl);
  }

  // Basculer le contrôle des marqueurs
  void _toggleMarkerControl() {
    setState(() => _showMarkerControl = !_showMarkerControl);
  }

  // Activer le mode placement de marqueur
  void _startPlacingMarker() {
    setState(() => _placingMarker = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appuyez sur la carte pour placer un marqueur')),
      );
    }
  }

  // Sélectionner des photos
  Future<void> _pickPhotos() async {
    try {
      final List<XFile> photos = await _imagePicker.pickMultiImage();
      setState(() => _selectedPhotos = photos);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sélection photos: $e')),
        );
      }
    }
  }

  // Sélectionner des vidéos
  Future<void> _pickVideos() async {
    try {
      final XFile? video = await _imagePicker.pickVideo(source: ImageSource.gallery);
      if (video != null) {
        setState(() => _selectedVideos = [video]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sélection vidéo: $e')),
        );
      }
    }
  }

  // Ajouter un marqueur
  Future<void> _addMarker() async {
    if (_newMarkerPosition == null) return;

    try {
      final userData = await AuthService.getUserData();
      if (userData == null || userData['accessToken'] == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Veuillez vous connecter')),
          );
        }
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.65:5000/api/markers'),
      );

      request.headers['Authorization'] = 'Bearer ${userData['accessToken']}';

      request.fields['latitude'] = _newMarkerPosition!.latitude.toString();
      request.fields['longitude'] = _newMarkerPosition!.longitude.toString();
      request.fields['title'] = _titleController.text;
      request.fields['comment'] = _commentController.text;
      request.fields['color'] = '#${_markerColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
      request.fields['userId'] = userData['_id'];

      // Ajouter les photos
      for (var photo in _selectedPhotos) {
        request.files.add(await http.MultipartFile.fromPath('photos', photo.path));
      }

      // Ajouter les vidéos
      for (var video in _selectedVideos) {
        request.files.add(await http.MultipartFile.fromPath('videos', video.path));
      }

      final response = await request.send();
      if (response.statusCode == 201) {
        setState(() {
          _showAddMarkerModal = false;
          _placingMarker = false;
          _titleController.clear();
          _commentController.clear();
          _selectedPhotos.clear();
          _selectedVideos.clear();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Marqueur ajouté avec succès')),
          );
        }
        // Recharger les marqueurs après l'ajout
        await _loadMarkers();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur lors de l\'ajout du marqueur')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  // Ouvrir la modale d'ajout de marqueur
  void _openAddMarkerModal(LatLng position) {
    setState(() {
      _newMarkerPosition = position;
      _showAddMarkerModal = true;
      _placingMarker = false;
    });
  }

  // Fermer les modales
  void _closeModals() {
    setState(() {
      _showAddMarkerModal = false;
      _newMarkerPosition = null;
      _titleController.clear();
      _commentController.clear();
      _selectedPhotos.clear();
      _selectedVideos.clear();
    });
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

        // Centrer la carte sur la position actuelle
        _mapController.move(
          LatLng(position.latitude, position.longitude),
          15.0,
        );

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

  // Charger les marqueurs depuis le backend
  Future<void> _loadMarkers() async {
    try {
      final userData = await AuthService.getUserData();
      if (userData == null || userData['accessToken'] == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Veuillez vous connecter')),
          );
        }
        return;
      }

      final response = await http.get(
        Uri.parse('http://192.168.1.65:5000/api/markers'),
        headers: {
          'Authorization': 'Bearer ${userData['accessToken']}',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final markers = data['markers'] as List<dynamic>;

        setState(() {
          _customMarkers.clear();
          _customMarkers.addAll(markers.map((marker) => {
            '_id': marker['_id'],
            'latitude': marker['latitude'],
            'longitude': marker['longitude'],
            'title': marker['title'],
            'comment': marker['comment'],
            'color': marker['color'],
            'photos': marker['photos'] is List ? marker['photos'] : (marker['photos'] != null ? [marker['photos']] : []),
            'videos': marker['videos'] is List ? marker['videos'] : (marker['videos'] != null ? [marker['videos']] : []),
            'userId': marker['userId'],
          }));
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${markers.length} marqueur(s) chargé(s)')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur lors du chargement des marqueurs')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur chargement marqueurs: $e')),
        );
      }
    }
  }

  // Méthode publique pour rafraîchir les marqueurs (appelable depuis l'extérieur)
  Future<void> refreshMarkers() async {
    await _loadMarkers();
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

  @override
  Widget build(BuildContext context) {
    final subdomains = (_tileLayers[_currentTileIndex]['subdomains'] as String?)?.split('') ?? [];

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
                        icon: const Icon(Icons.gps_fixed),
                        color: Colors.blue.shade900,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'GPS',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ],
                  ),
                ),

                // Content - Carte complète
                Expanded(
                  child: Stack(
                    children: [
                      Container(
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
                                      _openAddMarkerModal(point);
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
                                          altitudeAccuracy: 0.0,
                                          headingAccuracy: 0.0,
                                        );
                                        _currentAddress = 'Lat: ${point.latitude.toStringAsFixed(6)}, Lng: ${point.longitude.toStringAsFixed(6)}';
                                        _placeName = 'Position sélectionnée';
                                      });
                                    }
                                  },
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate: _tileLayers[_currentTileIndex]['url'],
                                    userAgentPackageName: 'com.example.one8',
                                    maxZoom: _maxZoom.toDouble(),
                                    maxNativeZoom: _hdEnabled ? 22 : 19,
                                    tileSize: 256,
                                    retinaMode: _hdEnabled,
                                    keepBuffer: 2,
                                    subdomains: subdomains,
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
                                  // Marqueurs personnalisés
                                  if (_customMarkers.isNotEmpty)
                                    MarkerLayer(
                                      markers: _customMarkers.map((marker) {
                                        return Marker(
                                          point: LatLng(marker['latitude'], marker['longitude']),
                                          width: 80,
                                          height: 80,
                                          child: GestureDetector(
                                            onTap: () {
                                              // Afficher un popup ou une boîte de dialogue
                                              showDialog(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: Text(marker['title'] ?? 'Sans titre'),
                                                  content: SingleChildScrollView(
                                                    child: Column(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        if (marker['comment']?.isNotEmpty ?? false)
                                                          Text(marker['comment']),
                                                        if (marker['photos']?.isNotEmpty ?? false) ...[
                                                          const SizedBox(height: 10),
                                                          const Text('Photos:', style: TextStyle(fontWeight: FontWeight.bold)),
                                                          SizedBox(
                                                            height: 100,
                                                            child: ListView.builder(
                                                              scrollDirection: Axis.horizontal,
                                                              itemCount: marker['photos'].length,
                                                              itemBuilder: (context, index) {
                                                                return Padding(
                                                                  padding: const EdgeInsets.only(right: 8),
                                                                  child: Image.network(
                                                                    marker['photos'][index],
                                                                    width: 80,
                                                                    height: 80,
                                                                    fit: BoxFit.cover,
                                                                    errorBuilder: (context, error, stackTrace) {
                                                                      return Container(
                                                                        width: 80,
                                                                        height: 80,
                                                                        color: Colors.grey,
                                                                        child: const Icon(Icons.broken_image),
                                                                      );
                                                                    },
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                        ],
                                                        if (marker['videos']?.isNotEmpty ?? false) ...[
                                                          const SizedBox(height: 10),
                                                          const Text('Vidéos:', style: TextStyle(fontWeight: FontWeight.bold)),
                                                          SizedBox(
                                                            height: 100,
                                                            child: ListView.builder(
                                                              scrollDirection: Axis.horizontal,
                                                              itemCount: marker['videos'].length,
                                                              itemBuilder: (context, index) {
                                                                return Padding(
                                                                  padding: const EdgeInsets.only(right: 8),
                                                                  child: Container(
                                                                    width: 80,
                                                                    height: 80,
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.black,
                                                                      borderRadius: BorderRadius.circular(8),
                                                                    ),
                                                                    child: const Icon(
                                                                      Icons.play_circle_fill,
                                                                      color: Colors.white,
                                                                      size: 40,
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                        ],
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
                                              );
                                            },
                                            child: Column(
                                              children: [
                                                Icon(
                                                  Icons.location_pin,
                                                  color: Color(int.parse(marker['color'].replaceAll('#', '0xff'))),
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
                                                    marker['title'] ?? 'Marker',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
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

                      // Loading overlay when getting location
                      if (_isLocationLoading)
                        Container(
                          color: Colors.black.withValues(alpha: 0.3),
                          child: const Center(
                            child: CircularProgressIndicator(),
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

                      // Contrôle des couches de cartes
                      if (_showLayerControl)
                        Positioned(
                          top: 10,
                          right: 70,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            width: 200,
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
                                Row(
                                  children: [
                                    const Icon(Icons.layers, size: 16),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Couches',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 200,
                                  child: ListView.builder(
                                    itemCount: _tileLayers.length,
                                    itemBuilder: (context, index) {
                                      final tile = _tileLayers[index];
                                      return GestureDetector(
                                        onTap: () => _changeTileLayer(index),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                          margin: const EdgeInsets.only(bottom: 4),
                                          decoration: BoxDecoration(
                                            color: _currentTileIndex == index ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            tile['name'],
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: _currentTileIndex == index ? Colors.blue : Colors.black,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Contrôle des marqueurs
                      if (_showMarkerControl)
                        Positioned(
                          bottom: 80,
                          right: 10,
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
                                Row(
                                  children: [
                                    const Icon(Icons.location_pin, size: 16),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Marqueurs',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: _startPlacingMarker,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  child: const Text('Ajouter un marqueur', style: TextStyle(fontSize: 12)),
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
                            // Bouton couches
                            FloatingActionButton.small(
                              heroTag: 'layers',
                              onPressed: _toggleLayerControl,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.layers,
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
                            // Bouton marqueurs
                            FloatingActionButton.small(
                              heroTag: 'markers',
                              onPressed: _toggleMarkerControl,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.location_pin,
                                color: Colors.blue,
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
                            // Bouton rafraîchir marqueurs
                            FloatingActionButton.small(
                              heroTag: 'refresh',
                              onPressed: _loadMarkers,
                              backgroundColor: Colors.white,
                              child: const Icon(Icons.refresh, color: Colors.blue),
                            ),
                          ],
                        ),
                      ),

                      // Affichage de la position actuelle
                      if (_currentPosition != null)
                        Positioned(
                          bottom: 20,
                          left: 20,
                          right: 20,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Text(
                              _placeName ?? _currentAddress ?? 'Position actuelle',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),

                      // Modale d'ajout de marqueur
                      if (_showAddMarkerModal)
                        Container(
                          color: Colors.black.withValues(alpha: 0.5),
                          child: Center(
                            child: Container(
                              width: 300,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Ajouter un marqueur',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _titleController,
                                    decoration: const InputDecoration(
                                      labelText: 'Titre',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _commentController,
                                    decoration: const InputDecoration(
                                      labelText: 'Commentaire',
                                      border: OutlineInputBorder(),
                                    ),
                                    maxLines: 3,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Text('Couleur: '),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () async {
                                          final Color? pickedColor = await showDialog<Color>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              title: const Text('Choisir une couleur'),
                                              content: SizedBox(
                                                width: 200,
                                                height: 200,
                                                child: GridView.builder(
                                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                                    crossAxisCount: 4,
                                                    crossAxisSpacing: 8,
                                                    mainAxisSpacing: 8,
                                                  ),
                                                  itemCount: _markerColors.length,
                                                  itemBuilder: (context, index) {
                                                    final color = _markerColors[index];
                                                    return GestureDetector(
                                                      onTap: () => Navigator.of(context).pop(color),
                                                      child: Container(
                                                        decoration: BoxDecoration(
                                                          color: color,
                                                          border: Border.all(
                                                            color: _markerColor == color ? Colors.black : Colors.grey,
                                                            width: _markerColor == color ? 3 : 1,
                                                          ),
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.of(context).pop(),
                                                  child: const Text('Annuler'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (pickedColor != null) {
                                            setState(() => _markerColor = pickedColor);
                                          }
                                        },
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: _markerColor,
                                            border: Border.all(color: Colors.grey),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      ElevatedButton(
                                        onPressed: _pickPhotos,
                                        child: const Text('Photos'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: _pickVideos,
                                        child: const Text('Vidéos'),
                                      ),
                                    ],
                                  ),
                                  if (_selectedPhotos.isNotEmpty)
                                    Text('${_selectedPhotos.length} photo(s) sélectionnée(s)'),
                                  if (_selectedVideos.isNotEmpty)
                                    Text('${_selectedVideos.length} vidéo(s) sélectionnée(s)'),
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: _closeModals,
                                        child: const Text('Annuler'),
                                      ),
                                      const SizedBox(width: 12),
                                      ElevatedButton(
                                        onPressed: _addMarker,
                                        child: const Text('Ajouter'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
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
}

extension ColorExtension on Color {
  int toARGB32() {
    return ((a * 255).toInt() << 24) | ((r * 255).toInt() << 16) | ((g * 255).toInt() << 8) | (b * 255).toInt();
  }
}