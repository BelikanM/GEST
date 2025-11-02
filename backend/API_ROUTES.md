# Documentation des Routes API - Backend

## 📋 Routes pour les Publications

### 1. Créer une publication
- **Endpoint**: `POST /api/publications`
- **Auth**: Token requis
- **Headers**: `Authorization: Bearer <token>`
- **Body (multipart/form-data)**:
  - `content` (string, requis): Contenu de la publication
  - `type` (string): 'text', 'photo', 'video', 'article', 'event'
  - `category` (string): Catégorie de la publication
  - `visibility` (string): 'public', 'friends', 'private'
  - `tags` (string): Tags séparés par des virgules
  - `latitude` (number): Latitude de la position
  - `longitude` (number): Longitude de la position
  - `address` (string): Adresse textuelle
  - `placeName` (string): Nom du lieu
  - `media` (files): Jusqu'à 10 fichiers (images ou vidéos)

### 2. Récupérer toutes les publications
- **Endpoint**: `GET /api/publications`
- **Auth**: Token requis
- **Query params**:
  - `page` (number, optionnel): Numéro de page (défaut: 1)
  - `limit` (number, optionnel): Nombre d'éléments par page (défaut: 20)
- **Response**: Liste paginée des publications avec les infos utilisateur

### 3. Récupérer une publication spécifique
- **Endpoint**: `GET /api/publications/:id`
- **Auth**: Token requis
- **Response**: Détails complets de la publication

### 4. Récupérer les publications d'un utilisateur
- **Endpoint**: `GET /api/publications/user/:userId`
- **Auth**: Token requis
- **Response**: Liste des publications de l'utilisateur

### 5. Modifier une publication
- **Endpoint**: `PUT /api/publications/:id`
- **Auth**: Token requis (doit être le propriétaire)
- **Body (multipart/form-data)**:
  - `content` (string, optionnel): Nouveau contenu
  - `latitude` (number, optionnel): Nouvelle latitude
  - `longitude` (number, optionnel): Nouvelle longitude
  - `address` (string, optionnel): Nouvelle adresse
  - `placeName` (string, optionnel): Nouveau nom de lieu
  - `tags` (string, optionnel): Nouveaux tags
  - `category` (string, optionnel): Nouvelle catégorie
  - `visibility` (string, optionnel): Nouvelle visibilité
  - `media` (files, optionnel): Nouveaux fichiers à ajouter

### 6. Supprimer une publication
- **Endpoint**: `DELETE /api/publications/:id`
- **Auth**: Token requis (doit être le propriétaire)
- **Action**: Désactive la publication (soft delete)

### 7. Liker/Unliker une publication
- **Endpoint**: `POST /api/publications/:id/like`
- **Auth**: Token requis
- **Action**: Toggle le like de l'utilisateur

### 8. Récupérer les commentaires d'une publication ✨ NOUVEAU
- **Endpoint**: `GET /api/publications/:id/comments`
- **Auth**: Token requis
- **Response**: Liste des commentaires avec les infos utilisateur

### 9. Ajouter un commentaire
- **Endpoint**: `POST /api/publications/:id/comments`
- **Auth**: Token requis
- **Body (JSON)**:
  - `content` (string, requis): Contenu du commentaire
- **Response**: Détails du commentaire créé

### 10. Supprimer un média d'une publication
- **Endpoint**: `DELETE /api/publications/:id/media/:mediaIndex`
- **Auth**: Token requis (doit être le propriétaire)
- **Params**: `mediaIndex` - Index du média à supprimer dans le tableau

---

## 🔐 Routes d'Authentification

### Inscription
- **Endpoint**: `POST /api/auth/register`
- **Body**: `{ email, password }`
- **Action**: Crée un compte et envoie un OTP par email

### Connexion
- **Endpoint**: `POST /api/auth/login`
- **Body**: `{ email }`
- **Action**: Envoie un OTP par email

### Vérification OTP
- **Endpoint**: `POST /api/auth/verify-otp`
- **Body**: `{ email, otp }`
- **Response**: Tokens d'accès et de rafraîchissement

### Rafraîchir le token
- **Endpoint**: `POST /api/auth/refresh-token`
- **Body**: `{ refreshToken }`
- **Response**: Nouveau token d'accès

---

## 👤 Routes Utilisateur

### Mettre à jour le nom
- **Endpoint**: `PUT /api/user/update-name`
- **Auth**: Token requis
- **Body**: `{ name }`

### Changer le mot de passe
- **Endpoint**: `PUT /api/user/change-password`
- **Auth**: Token requis
- **Body**: `{ currentPassword, newPassword }`

### Upload photo de profil
- **Endpoint**: `POST /api/user/upload-profile-image`
- **Auth**: Token requis
- **Body**: `profileImage` (file)

### Supprimer photo de profil
- **Endpoint**: `DELETE /api/user/delete-profile-image`
- **Auth**: Token requis

### Supprimer le compte
- **Endpoint**: `DELETE /api/user/delete-account`
- **Auth**: Token requis

---

## 👥 Routes Employés (Admin uniquement)

### Lister les employés
- **Endpoint**: `GET /api/employees`
- **Auth**: Token admin requis

### Créer un employé
- **Endpoint**: `POST /api/employees`
- **Auth**: Token admin requis
- **Body (multipart/form-data)**:
  - `name`, `email`, `phone` (requis)
  - `faceImage`, `certificate` (fichiers optionnels)
  - `startDate`, `endDate`, `certificateStartDate`, `certificateEndDate`

### Modifier un employé
- **Endpoint**: `PUT /api/employees/:id`
- **Auth**: Token admin requis
- **Body**: Mêmes champs que la création

### Supprimer un employé
- **Endpoint**: `DELETE /api/employees/:id`
- **Auth**: Token admin requis

---

## 🛡️ Routes Gestion Utilisateurs (Admin principal)

### Lister tous les utilisateurs
- **Endpoint**: `GET /api/users`
- **Auth**: Token admin principal requis

### Modifier le statut d'un utilisateur
- **Endpoint**: `PUT /api/users/:id/status`
- **Auth**: Token admin principal requis
- **Body**: `{ status }` ('active', 'blocked', 'admin')

### Supprimer un utilisateur
- **Endpoint**: `DELETE /api/users/:id`
- **Auth**: Token admin principal requis

---

## 📝 Notes Importantes

### Configuration des médias
- **Images acceptées**: JPEG, JPG, PNG, GIF, WebP, BMP, TIFF, SVG
- **Vidéos acceptées**: MP4, AVI, MOV, WMV, FLV, WebM, MKV
- **Limite taille**: 50 MB par fichier
- **Nombre max**: 10 fichiers par publication

### URLs de base
- **Local**: `http://localhost:5000`
- **Réseau**: `http://192.168.1.65:5000`

### Headers requis
```
Authorization: Bearer <access_token>
Content-Type: application/json (pour les requêtes JSON)
Content-Type: multipart/form-data (pour les uploads)
```

### Gestion des erreurs
- **401**: Token manquant ou invalide
- **403**: Accès refusé (permissions insuffisantes)
- **404**: Ressource non trouvée
- **400**: Données invalides
- **500**: Erreur serveur

---

## ✅ Routes corrigées

### Route ajoutée:
- ✅ **GET /api/publications/:id/comments** - Récupère tous les commentaires d'une publication avec les informations des utilisateurs qui ont commenté.

Cette route était manquante dans le backend mais appelée par le frontend dans la fonction `_loadComments()`.
