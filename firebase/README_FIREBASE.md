# Configuration Firebase — Mundiapolis Transport

Ce dossier contient la configuration Cloud Firestore (`firestore.rules`, `firestore.indexes.json`, `firebase.json`) pour connecter l'application Flutter et le backend Dart à votre projet Firebase.

## 1. Prérequis
1. Créez un projet sur [Firebase Console](https://console.firebase.google.com/).
2. Activez **Authentication** (Méthodes de connexion : *E-mail/Mot de passe* et *Google*).
3. Activez **Cloud Firestore** en mode production.
4. Déployez les règles et index depuis ce dossier :
   ```bash
   firebase deploy --only firestore
   ```

## 2. Connecter l'application Flutter à Firebase
Dans `mundiapolis_transport_app/` :
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
Cela génère `lib/firebase_options.dart` avec vos vraies clés Firebase (`apiKey`, `appId`, `projectId`, `messagingSenderId`).
L'application détecte automatiquement si Firebase est configuré (`DefaultFirebaseOptions.isConfigured`) et bascule entre :
- **Mode Firebase direct** (`FirebaseAuth` + `Cloud Firestore`)
- **Mode Backend Dart** (`http://localhost:8080` + WebSocket `/ws/tracking`) qui peut lui-même persister vers Firestore REST API ou localement (`data/db.json`).

## 3. Connecter le Backend Dart à Cloud Firestore
Dans `backend/` :
```powershell
$env:FIREBASE_PROJECT_ID = "votre-project-id"
$env:FIREBASE_API_KEY = "votre-web-api-key"
dart run bin/server.dart
```
Si les collections Firestore sont vides au premier démarrage, le backend les initialise automatiquement avec les données Mundiapolis (zones, lignes N01/N02/N03, arrêts, passages, bus, comptes et réclamations).
