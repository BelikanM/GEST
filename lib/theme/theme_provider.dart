import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  // Variables d'état
  bool _isDarkMode = false;
  Color _primaryColor = const Color(0xFF25D366);
  String _backgroundPattern = 'pattern1';
  double _backgroundOpacity = 0.1;

  // Getters
  bool get isDarkMode => _isDarkMode;
  Color get primaryColor => _primaryColor;
  String get backgroundPattern => _backgroundPattern;
  double get backgroundOpacity => _backgroundOpacity;

  // Patterns CDN disponibles (Transparent Textures, HeroPatterns, SVGBackgrounds, Pattern Monster, CSSPattern.io)
  final List<Map<String, String>> availablePatterns = [
    {
      'name': 'Géométrique',
      'id': 'pattern1',
      'url': 'https://www.transparenttextures.com/patterns/45-degree-fabric-light.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Hexagones',
      'id': 'pattern2',
      'url': 'https://www.transparenttextures.com/patterns/hexellence.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Lignes Diagonales',
      'id': 'pattern3',
      'url': 'https://www.transparenttextures.com/patterns/diagmonds-light.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Points Subtils',
      'id': 'pattern4',
      'url': 'https://www.transparenttextures.com/patterns/subtle-dots.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Carreaux',
      'id': 'pattern5',
      'url': 'https://www.transparenttextures.com/patterns/cartographer.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Papier',
      'id': 'pattern6',
      'url': 'https://www.transparenttextures.com/patterns/paper.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Tissu',
      'id': 'pattern7',
      'url': 'https://www.transparenttextures.com/patterns/fabric-of-squares-gray.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Grille',
      'id': 'pattern8',
      'url': 'https://www.transparenttextures.com/patterns/grid.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Pixels',
      'id': 'pattern9',
      'url': 'https://www.transparenttextures.com/patterns/asfalt-light.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Diamants',
      'id': 'pattern10',
      'url': 'https://www.transparenttextures.com/patterns/diamond-upholstery.png',
      'source': 'Transparent Textures'
    },
    // Nouveaux patterns depuis HeroPatterns (SVG)
    {
      'name': 'Cercles SVG',
      'id': 'pattern11',
      'url': 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNDAiIGhlaWdodD0iNDAiIHZpZXdCb3g9IjAgMCA0MCA0MCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj4KICA8ZGVmcz4KICAgIDxwYXR0ZXJuIGlkPSJwYXR0ZXJuIiB4PSIwIiB5PSIwIiB3aWR0aD0iNDAiIGhlaWdodD0iNDAiIHBhdHRlcm5Vbml0cz0idXNlclNwYWNlT25Vc2UiPgogICAgICA8Y2lyY2xlIGN4PSIyMCIgY3k9IjIwIiByPSIyIiBmaWxsPSIjMDAwIiBvcGFjaXR5PSIwLjEiLz4KICAgIDwvcGF0dGVybj4KICA8L2RlZnM+CiAgPHJlY3Qgd2lkdGg9IjQwIiBoZWlnaHQ9IjQwIiBmaWxsPSJ1cmwoI3BhdHRlcm4pIi8+Cjwvc3ZnPg==',
      'source': 'HeroPatterns'
    },
    {
      'name': 'Hexagones SVG',
      'id': 'pattern12',
      'url': 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNjAiIGhlaWdodD0iNjAiIHZpZXdCb3g9IjAgMCA2MCA2MCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj4KICA8ZGVmcz4KICAgIDxwYXR0ZXJuIGlkPSJoZXhwYXR0ZXJuIiB4PSIwIiB5PSIwIiB3aWR0aD0iNjAiIGhlaWdodD0iNjAiIHBhdHRlcm5Vbml0cz0idXNlclNwYWNlT25Vc2UiPgogICAgICA8cG9seWdvbiBwb2ludHM9IjMwLDUgIDQ1LDE1IDQ1LDQwIDMwLDUwIDE1LDQwIDE1LDE1IiBmaWxsPSJub25lIiBzdHJva2U9IiMwMDAiIHN0cm9rZS13aWR0aD0iMSIgb3BhY2l0eT0iMC4xIi8+CiAgICA8L3BhdHRlcm4+CiAgPC9kZWZzPgogIDxyZWN0IHdpZHRoPSI2MCIgaGVpZ2h0PSI2MCIgZmlsbD0idXJsKCNoZXhwYXR0ZXJuKSIvPgo8L3N2Zz4=',
      'source': 'HeroPatterns'
    },
    // Patterns depuis SVGBackgrounds.com
    {
      'name': 'Vagues SVG',
      'id': 'pattern13',
      'url': 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMTAwIiBoZWlnaHQ9IjEwMCIgdmlld0JveD0iMCAwIDEwMCAxMDAiIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyI+CiAgPGRlZnM+CiAgICA8cGF0dGVybiBpZD0id2F2ZXMiIHg9IjAiIHk9IjAiIHdpZHRoPSIxMDAiIGhlaWdodD0iMTAwIiBwYXR0ZXJuVW5pdHM9InVzZXJTcGFjZU9uVXNlIj4KICAgICAgPHBhdGggZD0iTTAgNTAgcSAyNSAtMjUgNTAgMCAgMjUgMjUgNTAgMCAgMjUgLTI1IDUwIDAgMjUgMjUgNTAgMCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMDAwIiBzdHJva2Utd2lkdGg9IjEiIG9wYWNpdHk9IjAuMSIvPgogICAgPC9wYXR0ZXJuPgogIDwvZGVmcz4KICA8cmVjdCB3aWR0aD0iMTAwIiBoZWlnaHQ9IjEwMCIgZmlsbD0idXJsKCN3YXZlcykiLz4KPC9zdmc+',
      'source': 'SVGBackgrounds'
    },
    {
      'name': 'Triangles SVG',
      'id': 'pattern14',
      'url': 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNjAiIGhlaWdodD0iNjAiIHZpZXdCb3g9IjAgMCA2MCA2MCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj4KICA8ZGVmcz4KICAgIDxwYXR0ZXJuIGlkPSJ0cmlhbmdsZXMiIHg9IjAiIHk9IjAiIHdpZHRoPSI2MCIgaGVpZ2h0PSI2MCIgcGF0dGVyblVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+CiAgICAgIDxwb2x5Z29uIHBvaW50cz0iMzAsNSAzMCw1NSAxMCwzMCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMDAwIiBzdHJva2Utd2lkdGg9IjEiIG9wYWNpdHk9IjAuMSIvPgogICAgICA8cG9seWdvbiBwb2ludHM9IjMwLDUgNTAsMzAgMzAsNTUiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzAwMCIgc3Ryb2tlLXdpZHRoPSIxIiBvcGFjaXR5PSIwLjEiLz4KICAgIDwvcGF0dGVybj4KICA8L2RlZnM+CiAgPHJlY3Qgd2lkdGg9IjYwIiBoZWlnaHQ9IjYwIiBmaWxsPSJ1cmwoI3RyaWFuZ2xlcykiLz4KPC9zdmc+',
      'source': 'SVGBackgrounds'
    },
    // Pattern Monster API (dynamique)
    {
      'name': 'Pattern Dynamique',
      'id': 'pattern15',
      'url': 'https://pattern.monster/api/pattern?name=circles&color=blue&opacity=0.1',
      'source': 'Pattern Monster API'
    },
    // Plus de patterns Transparent Textures
    {
      'name': 'Dénim Clair',
      'id': 'pattern16',
      'url': 'https://www.transparenttextures.com/patterns/denim.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Bois',
      'id': 'pattern17',
      'url': 'https://www.transparenttextures.com/patterns/wood-pattern.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Marbre',
      'id': 'pattern18',
      'url': 'https://www.transparenttextures.com/patterns/marble.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Métal',
      'id': 'pattern19',
      'url': 'https://www.transparenttextures.com/patterns/metal.png',
      'source': 'Transparent Textures'
    },
    {
      'name': 'Ciel',
      'id': 'pattern20',
      'url': 'https://www.transparenttextures.com/patterns/sky.png',
      'source': 'Transparent Textures'
    },
  ];

  // Couleurs prédéfinies - Palette moderne et futuriste
  final List<Map<String, dynamic>> availableColors = [
    {'name': 'Bleu Électrique', 'color': const Color(0xFF2196F3)},
    {'name': 'Violet Néon', 'color': const Color(0xFF9C27B0)},
    {'name': 'Cyan Futuriste', 'color': const Color(0xFF00BCD4)},
    {'name': 'Orange Dynamique', 'color': const Color(0xFFFF9800)},
    {'name': 'Rose Moderne', 'color': const Color(0xFFE91E63)},
    {'name': 'Teal Premium', 'color': const Color(0xFF009688)},
    {'name': 'Indigo Profond', 'color': const Color(0xFF3F51B5)},
    {'name': 'Vert Émeraude', 'color': const Color(0xFF4CAF50)},
    {'name': 'Ambre Chaud', 'color': const Color(0xFFFFC107)},
    {'name': 'Rouge Passion', 'color': const Color(0xFFF44336)},
    {'name': 'Lime Vibrant', 'color': const Color(0xFFCDDC39)},
    {'name': 'Bleu Nuit', 'color': const Color(0xFF1A237E)},
    {'name': 'Corail Tropical', 'color': const Color(0xFFFF6B6B)},
    {'name': 'Menthe Glacée', 'color': const Color(0xFF48CAE4)},
    {'name': 'Lavande Douce', 'color': const Color(0xFFCE93D8)},
    {'name': 'Sable Doré', 'color': const Color(0xFFFFD54F)},
    {'name': 'Forêt Profonde', 'color': const Color(0xFF2E7D32)},
    {'name': 'Océan Mystère', 'color': const Color(0xFF00695C)},
    {'name': 'Coucher Soleil', 'color': const Color(0xFFFF5722)},
    {'name': 'Argent Métallique', 'color': const Color(0xFF9E9E9E)},
  ];

  ThemeProvider() {
    _loadSettings();
  }

  // Charger les paramètres depuis SharedPreferences
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _primaryColor = Color(prefs.getInt('primaryColor') ?? 0xFF25D366);
      _backgroundPattern = prefs.getString('backgroundPattern') ?? 'pattern1';
      _backgroundOpacity = prefs.getDouble('backgroundOpacity') ?? 0.1;
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur chargement paramètres: $e');
    }
  }

  // Sauvegarder les paramètres
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', _isDarkMode);
      await prefs.setInt('primaryColor', _primaryColor.toARGB32());
      await prefs.setString('backgroundPattern', _backgroundPattern);
      await prefs.setDouble('backgroundOpacity', _backgroundOpacity);
    } catch (e) {
      debugPrint('Erreur sauvegarde paramètres: $e');
    }
  }

  // Basculer le mode sombre
  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    await _saveSettings();
    notifyListeners();
  }

  // Changer la couleur primaire
  Future<void> setPrimaryColor(Color color) async {
    _primaryColor = color;
    await _saveSettings();
    notifyListeners();
  }

  // Changer le pattern de fond
  Future<void> setBackgroundPattern(String patternId) async {
    _backgroundPattern = patternId;
    await _saveSettings();
    notifyListeners();
  }

  // Changer l'opacité du fond
  Future<void> setBackgroundOpacity(double opacity) async {
    _backgroundOpacity = opacity;
    await _saveSettings();
    notifyListeners();
  }

  // Obtenir le thème actuel
  ThemeData get currentTheme {
    return ThemeData(
      brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      primarySwatch: MaterialColor(
                  primaryColor.toARGB32(),
        <int, Color>{
          50: _primaryColor.withValues(alpha: 0.1),
          100: _primaryColor.withValues(alpha: 0.2),
          200: _primaryColor.withValues(alpha: 0.3),
          300: _primaryColor.withValues(alpha: 0.4),
          400: _primaryColor.withValues(alpha: 0.5),
          500: _primaryColor,
          600: _primaryColor.withValues(alpha: 0.7),
          700: _primaryColor.withValues(alpha: 0.8),
          800: _primaryColor.withValues(alpha: 0.9),
          900: _primaryColor,
        },
      ),
      primaryColor: _primaryColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _primaryColor,
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      ),
      useMaterial3: true,
    );
  }

  // Obtenir l'URL du pattern actuel
  String get currentPatternUrl {
    final pattern = availablePatterns.firstWhere(
      (p) => p['id'] == _backgroundPattern,
      orElse: () => availablePatterns.first,
    );
    return pattern['url']!;
  }

  // Réinitialiser aux paramètres par défaut
  Future<void> resetToDefaults() async {
    _isDarkMode = false;
    _primaryColor = const Color(0xFF25D366);
    _backgroundPattern = 'pattern1';
    _backgroundOpacity = 0.1;
    await _saveSettings();
    notifyListeners();
  }
}