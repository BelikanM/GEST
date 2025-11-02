import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class GeoTrackerService {
  static final GeoTrackerService _instance = GeoTrackerService._internal();
  factory GeoTrackerService() => _instance;
  GeoTrackerService._internal();

  io.Socket? _socket;
  StreamSubscription<Position>? _positionStreamSubscription;
  Position? _lastPosition;
  String? _userId;

  // Initialiser le socket
  void initSocket(String serverUrl) {
    _socket = io.io(serverUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    _socket!.onConnect((_) {
      // Connexion réussie
    });

    _socket!.onDisconnect((_) {
      // Déconnecté
    });

    _socket!.onError((error) {
      // Erreur socket
    });
  }

  // Démarrer le suivi de position
  Future<void> startTracking(String userId) async {
    _userId = userId;

    // Vérifier les permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permission de localisation refusée');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Permission de localisation refusée définitivement');
    }

    // Configuration haute précision
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Mise à jour tous les 10 mètres
    );

    // Écouter les changements de position
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        // Envoyer seulement si la position a changé
        if (_hasPositionChanged(position)) {
          _lastPosition = position;
          _sendPositionToServer(position);
        }
      },
      onError: (error) {
        // Erreur de géolocalisation
      },
    );
  }

  // Vérifier si la position a changé
  bool _hasPositionChanged(Position newPosition) {
    if (_lastPosition == null) return true;

    // Calculer la distance entre l'ancienne et la nouvelle position
    double distance = Geolocator.distanceBetween(
      _lastPosition!.latitude,
      _lastPosition!.longitude,
      newPosition.latitude,
      newPosition.longitude,
    );

    // Considérer un changement si > 5 mètres
    return distance > 5;
  }

  // Envoyer la position au serveur
  void _sendPositionToServer(Position position) {
    if (_socket != null && _userId != null) {
      _socket!.emit('updatePosition', {
        'userId': _userId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  // Arrêter le suivi
  void stopTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    _lastPosition = null;
  }

  // Écouter les mises à jour de position des autres utilisateurs
  void onPositionUpdate(Function(Map<String, dynamic>) callback) {
    _socket?.on('positionsUpdate', (data) {
      callback(data as Map<String, dynamic>);
    });
  }

  // Déconnecter le socket
  void disconnect() {
    stopTracking();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  // Obtenir la position actuelle
  Position? get currentPosition => _lastPosition;

  // Vérifier si le suivi est actif
  bool get isTracking => _positionStreamSubscription != null;
}
