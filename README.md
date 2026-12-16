# Mundiapolis Transport (Flutter + Dart Backend + Firebase)

Application mobile/web de gestion et de suivi du transport universitaire pour l'Université Mundiapolis — Casablanca, réalisée d'après la maquette Figma (18 écrans) et les recommandations d'audit UX/UI.

## Architecture du projet

- `shared/` (`mundiapolis_shared`) : Modèles métier (`UserModel`, `ZoneModel`, `BusLineModel`, `StopModel`, `PassageModel`, `BusTrackingModel`, `ComplaintModel`, `AppNotificationModel`, `AuditLogModel`) et validateurs (`@mundiapolis.ma`, format d'heure, chronologie des arrêts).
- `backend/` (`mundiapolis_backend`) : Serveur REST & WebSocket en Dart (`shelf`, `shelf_router`, `shelf_web_socket`) avec deux adaptateurs de persistance :
  - `FirestoreTransportStore` : connexion directe à **Cloud Firestore REST API v1** lorsque `FIREBASE_PROJECT_ID` est défini.
  - `LocalTransportStore` : persistance JSON locale (`data/db.json`) pré-remplie pour exécution immédiate sans configuration.
- `firebase/` : Règles de sécurité `firestore.rules`, index `firestore.indexes.json`, configuration `firebase.json` et guide `README_FIREBASE.md`.
- `mundiapolis_transport_app/` : Application Flutter (Material 3) intégrant :
  - Parcours **Étudiant** : choix de l'espace, connexion sécurisée `@mundiapolis.ma` + Google + mot de passe oublié, accueil Aller / Pause 09h-17h / Retour, changement d'arrêt par zone et recherche, suivi du bus en temps réel sur carte vectorielle + itinéraire piéton + repli GPS hors ligne, envoi et suivi des réclamations, profil étudiant.
  - Parcours **Administration** : tableau de bord KPI cliquable, gestion des lignes par zone (création avec zone, modification, suppression avec confirmation nommant la ligne), détail d'une ligne avec réordonnancement glisser-déposer et ajout d'arrêts avec contrôle chronologique et arrêt partagé, traitement des réclamations avec réponse, profil et journal d'audit.

## Comptes de démonstration

- **Étudiant** : `ilyas.sekhsoukhi@mundiapolis.ma` / `123456`
- **Administration** : `admin@mundiapolis.ma` / `admin123`

## Lancer le projet

### 1. Backend Dart
```powershell
cd backend
dart pub get
dart run bin/server.dart
```
*(Optionnel pour Cloud Firestore : définissez `$env:FIREBASE_PROJECT_ID = "votre-id"` et `$env:FIREBASE_API_KEY = "votre-cle"` avant `dart run bin/server.dart`.)*

### 2. Application Flutter
```powershell
cd mundiapolis_transport_app
flutter pub get
flutter run -d chrome
```
*(Pour connecter directement Flutter au SDK Firebase : lancez `flutterfire configure` dans `mundiapolis_transport_app/` puis passez `DefaultFirebaseOptions.isConfigured = true`.)*

### 3. Tests
```powershell
cd backend && dart test
cd ../mundiapolis_transport_app && flutter test
```
