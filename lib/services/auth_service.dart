import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AuthService {
  static const String _accessTokenKey = 'auth_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';
  static const String baseUrl = 'http://192.168.1.65:5000';

  // Sauvegarder les tokens après connexion
  static Future<void> saveTokens(String accessToken, String refreshToken) async {
    debugPrint('🔐 AuthService: Sauvegarde des tokens...');
    debugPrint('   Access Token (30 premiers car): ${accessToken.substring(0, 30)}...');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
    debugPrint('✅ AuthService: Tokens sauvegardés avec succès');
  }

  // Récupérer l'access token
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);
    debugPrint('🔍 AuthService: Récupération du token...');
    if (token != null) {
      debugPrint('   Token trouvé (30 premiers car): ${token.substring(0, token.length > 30 ? 30 : token.length)}...');
    } else {
      debugPrint('   ❌ Aucun token trouvé dans le stockage');
    }
    return token;
  }

  // Récupérer le refresh token
  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  // Sauvegarder les données utilisateur
  static Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, jsonEncode(userData));
  }

  // Récupérer les données utilisateur
  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userDataKey);
    if (userDataString != null) {
      return jsonDecode(userDataString);
    }
    return null;
  }

  // Rafraîchir le token
  static Future<String?> refreshAccessToken() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null) return null;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/refresh-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newAccessToken = data['accessToken'];
        await saveTokens(newAccessToken, refreshToken);
        return newAccessToken;
      }
    } catch (e) {
      debugPrint('❌ Erreur refresh token: $e');
    }
    return null;
  }

  // Supprimer les tokens (déconnexion)
  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userDataKey);
  }

  // Déconnexion complète
  static Future<void> logout() async {
    debugPrint('🚪 AuthService: Déconnexion en cours...');
    await clearTokens();
    debugPrint('✅ AuthService: Déconnexion terminée');
  }

  // Vérifier si l'utilisateur est connecté
  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty && token != 'your_access_token_here';
  }

  // Obtenir les headers avec authentification
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getAccessToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Obtenir les headers multipart avec authentification
  static Future<Map<String, String>> getAuthHeadersMultipart() async {
    final token = await getAccessToken();
    return {
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
}
