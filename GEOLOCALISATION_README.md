# 📍 Géolocalisation en Temps Réel - Documentation

## 🎯 Fonctionnalités Implémentées

### 1. **Carte Interactive avec Flutter Map**
- ✅ Affichage de carte OpenStreetMap (gratuit et puissant)
- ✅ Zoom et déplacement fluides
- ✅ Sélection de position par clic sur la carte
- ✅ Support du mode HD avec zoom jusqu'à 22x
- ✅ Paramètres avancés de carte configurables

### 2. **Géolocalisation en Temps Réel**
- ✅ Suivi GPS continu de votre position
- ✅ Mise à jour automatique via Socket.IO
- ✅ Affichage des positions des autres utilisateurs en temps réel
- ✅ Optimisation : mise à jour uniquement si déplacement > 5 mètres
- ✅ Activation/désactivation du suivi avec un bouton

### 3. **Édition et Gestion des Lieux**
- ✅ Sélection de position par clic sur la carte
- ✅ Obtention de la position actuelle GPS
- ✅ Affichage des coordonnées (latitude/longitude)
- ✅ Centrage automatique sur votre position
- ✅ Marqueurs personnalisés pour vous et les autres utilisateurs

### 4. **Paramètres Avancés de Carte**
- ✅ Mode HD : zoom maximal jusqu'à 22x
- ✅ Réglage du zoom maximum (1-24)
- ✅ Retina Display support
- ✅ Optimisation des tuiles (buffer de 2 couches)

## 🛠️ Configuration Backend

### Serveur Socket.IO (Node.js/Express)

Assurez-vous que votre backend supporte Socket.IO. Exemple de configuration :

```javascript
// backend/server.js
const express = require('express');
const http = require('http');
const socketIo = require('socket.io');

const app = express();
const server = http.createServer(app);
const io = socketIo(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"]
  }
});

io.on('connection', (socket) => {
  console.log('✅ Nouveau client connecté:', socket.id);

  // Recevoir la mise à jour de position
  socket.on('updatePosition', async (data) => {
    const { userId, latitude, longitude, timestamp } = data;
    console.log(`📍 Position reçue de ${userId}:`, latitude, longitude);

    // Mettre à jour dans la base de données
    try {
      await User.findByIdAndUpdate(userId, {
        latitude,
        longitude,
        lastPositionUpdate: timestamp
      });

      // Récupérer les infos de l'utilisateur
      const user = await User.findById(userId).select('name latitude longitude');

      // Diffuser à tous les clients
      io.emit('positionsUpdate', {
        _id: user._id,
        name: user.name,
        latitude: user.latitude,
        longitude: user.longitude
      });
    } catch (error) {
      console.error('❌ Erreur mise à jour position:', error);
    }
  });

  socket.on('disconnect', () => {
    console.log('❌ Client déconnecté:', socket.id);
  });
});

server.listen(5000, () => {
  console.log('🚀 Serveur démarré sur le port 5000');
});
```

## 📱 Utilisation dans l'Application

### Activation du Suivi en Temps Réel

1. **Ouvrir la page des publications**
2. **Cliquer sur "Choisir sur la carte"** pour afficher la carte
3. **Cliquer sur le bouton GPS** (en haut à droite) pour activer/désactiver le suivi
   - 🟢 Vert = Suivi activé
   - ⚪ Blanc = Suivi désactivé

### Contrôles de la Carte

- **⚙️ Paramètres** : Ouvre le panneau des paramètres avancés
  - Mode HD
  - Zoom maximum
  
- **📍 GPS** : Active/désactive le suivi en temps réel
  
- **🎯 Ma Position** : Centre la carte sur votre position actuelle

### Sélection d'un Lieu

1. Cliquez n'importe où sur la carte
2. Un marqueur rouge apparaît à l'endroit cliqué
3. Les coordonnées sont automatiquement enregistrées
4. Le lieu sera attaché à votre publication

## 🔧 Configuration de l'Application

### Modifier l'URL du Serveur

Dans `lib/pages/creatpage/publication_page.dart`, ligne ~70 :

```dart
_geoTracker.initSocket('http://192.168.1.65:5000');
```

Remplacez par l'URL de votre serveur.

### Modifier l'ID Utilisateur

Dans la méthode `_toggleRealTimeTracking()`, ligne ~230 :

```dart
const String userId = 'your_user_id_here';
```

Remplacez par l'ID utilisateur réel (à récupérer depuis votre système d'authentification).

## 📦 Dépendances Utilisées

```yaml
dependencies:
  flutter_map: ^7.0.2          # Carte interactive OpenStreetMap
  latlong2: ^0.9.1             # Gestion des coordonnées
  socket_io_client: ^2.0.3+1   # Communication temps réel
  geolocator: ^12.0.0          # Géolocalisation GPS
  permission_handler: ^11.3.1  # Gestion des permissions
```

## 🎨 Fonctionnalités Avancées

### Marqueurs Personnalisés

- **Votre position** : Marqueur rouge avec label "Vous"
- **Autres utilisateurs** : Marqueurs bleus avec le nom de l'utilisateur

### Optimisations Performances

- Mise à jour uniquement si déplacement > 5 mètres
- Buffer de tuiles pour fluidité
- Support Retina Display
- Gestion optimisée de la mémoire

## 🚀 Prochaines Améliorations Possibles

- [ ] Geocoding inversé (convertir coordonnées → adresse)
- [ ] Historique des positions
- [ ] Zones géographiques (geofencing)
- [ ] Calcul de distance entre utilisateurs
- [ ] Itinéraires et navigation
- [ ] Clusters de marqueurs pour nombreux utilisateurs
- [ ] Cartes hors ligne

## 🐛 Dépannage

### Le suivi GPS ne fonctionne pas
- Vérifier les permissions de localisation
- Activer le GPS sur l'appareil
- Vérifier que le serveur Socket.IO est démarré

### Les autres utilisateurs n'apparaissent pas
- Vérifier la connexion Socket.IO
- Vérifier que le serveur diffuse bien les événements `positionsUpdate`
- Vérifier les logs dans la console

### La carte ne s'affiche pas
- Vérifier la connexion internet
- Les tuiles OpenStreetMap nécessitent une connexion
- Vérifier les erreurs dans la console

## 📞 Support

Pour toute question ou problème, vérifiez :
1. Les logs de l'application Flutter
2. Les logs du serveur Node.js
3. La connexion réseau
4. Les permissions de l'application
