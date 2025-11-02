# 🔍 Guide de Débogage - Token Invalide

## Problème: "Token invalide" dans le frontend Flutter

### ✅ Corrections apportées au Backend

Le backend a été mis à jour avec des logs détaillés pour tracer:
1. **Vérification du token** - Chaque requête authentifiée affiche:
   - L'URL appelée
   - Le header Authorization reçu
   - Le token (premiers caractères)
   - Le résultat de la vérification

2. **Génération des tokens** - Lors de la connexion:
   - OTP reçu vs OTP stocké
   - Secrets JWT définis ou non
   - Tokens générés (aperçu)

3. **Démarrage du serveur** - Affiche:
   - Configuration complète des secrets
   - Variables d'environnement définies

### 🐛 Comment déboguer depuis Flutter

#### 1. Vérifier que le token est bien stocké et envoyé

Dans `publication_page.dart`, le token est codé en dur:
```dart
const String accessToken = 'your_access_token_here';
```

**❌ PROBLÈME**: Le token n'est jamais mis à jour après la connexion!

#### 2. Solution recommandée

Utilisez un service de gestion de token. Créez `lib/services/auth_service.dart`:

```dart
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';

  // Sauvegarder les tokens
  static Future<void> saveTokens(String accessToken, String refreshToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
  }

  // Récupérer l'access token
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  // Récupérer le refresh token
  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  // Rafraîchir le token
  static Future<String?> refreshAccessToken() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null) return null;

    try {
      final response = await http.post(
        Uri.parse('http://192.168.1.65:5000/api/auth/refresh-token'),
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
      print('Erreur refresh token: $e');
    }
    return null;
  }

  // Supprimer les tokens (déconnexion)
  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
  }

  // Vérifier si l'utilisateur est connecté
  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
```

#### 3. Installer la dépendance

Ajoutez dans `pubspec.yaml`:
```yaml
dependencies:
  shared_preferences: ^2.2.2
```

#### 4. Modifier publication_page.dart

Au lieu de:
```dart
const String accessToken = 'your_access_token_here';
```

Utilisez:
```dart
final accessToken = await AuthService.getAccessToken();
if (accessToken == null) {
  // Rediriger vers la page de connexion
  if (mounted) {
    Navigator.pushReplacementNamed(context, '/login');
  }
  return;
}
```

#### 5. Lors de la connexion (dans votre page de login)

Après la vérification OTP réussie:
```dart
final response = await http.post(
  Uri.parse('http://192.168.1.65:5000/api/auth/verify-otp'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({'email': email, 'otp': otp}),
);

if (response.statusCode == 200) {
  final data = jsonDecode(response.body);
  await AuthService.saveTokens(
    data['accessToken'],
    data['refreshToken'],
  );
  // Naviguer vers la page principale
}
```

### 📊 Logs du Backend

Avec les nouvelles modifications, vous verrez dans la console du backend:

```
=== VÉRIFICATION TOKEN ===
URL: GET /api/publications
Headers Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
Token reçu (premiers 20 caractères): eyJhbGciOiJIUzI1NiIs...
JWT_SECRET défini: true
✅ Token valide pour userId: 673c1234567890abcd email: user@example.com
```

### 🔴 Messages d'erreur possibles

1. **"Token manquant - Header Authorization requis"**
   - Le header Authorization n'est pas envoyé
   - Vérifiez que vous ajoutez bien `'Authorization': 'Bearer $token'`

2. **"Token manquant - Format: Bearer <token>"**
   - Le format du header est incorrect
   - Doit être: `Authorization: Bearer <votre_token>`

3. **"Token expiré"**
   - Le token a dépassé sa durée de validité (15 minutes)
   - Utilisez le refresh token pour en obtenir un nouveau

4. **"Token invalide"**
   - Le token est corrompu ou mal formé
   - Le secret JWT ne correspond pas
   - Le token a été généré avec un autre secret

### 🎯 Test rapide

Pour tester si le backend fonctionne, utilisez curl ou Postman:

```bash
# 1. Connexion
curl -X POST http://192.168.1.65:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "votre@email.com"}'

# 2. Vérifier OTP (remplacer 123456 par votre OTP reçu)
curl -X POST http://192.168.1.65:5000/api/auth/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"email": "votre@email.com", "otp": "123456"}'

# 3. Utiliser le token (remplacer YOUR_TOKEN)
curl -X GET http://192.168.1.65:5000/api/publications \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### 📝 Checklist de vérification

- [ ] Le fichier `.env` existe et contient `JWT_SECRET` et `JWT_REFRESH_SECRET`
- [ ] Le backend démarre sans erreur et affiche la configuration
- [ ] Le token est sauvegardé après la connexion (SharedPreferences)
- [ ] Le token est récupéré avant chaque requête API
- [ ] Le header Authorization est au bon format: `Bearer <token>`
- [ ] Le token n'est pas expiré (< 15 minutes)
- [ ] En cas d'expiration, utilisez le refresh token

### 🚀 Prochaines étapes

1. Créer le service `AuthService`
2. Modifier toutes les routes API pour utiliser `AuthService.getAccessToken()`
3. Implémenter l'auto-refresh du token
4. Gérer la déconnexion automatique si le refresh échoue
