# 🚌 Mundiapolis Transport (`MundiaTransportProjet`)

> Application mobile et web (Flutter Material 3 + Backend Dart + Firebase) dédiée à la gestion, au suivi en temps réel et à l'optimisation du transport universitaire pour **l'Université Mundiapolis — Casablanca**.

[![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-Backend%20%26%20Shared-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com/)
[![WebSocket](https://img.shields.io/badge/Temps%20R%C3%A9el-WebSocket-4CAF50)](#api-rest--websocket)

---

## 👥 Auteurs

Ce projet a été conçu et développé dans le cadre du projet **Génie Logiciel — UI/UX** par :

* **Ilyas Sekhsoukhi**
* **Mohamed Benaounia**

---

## 📑 Sommaire

1. [Présentation du projet](#-présentation-du-projet)
2. [Fonctionnalités](#-fonctionnalités)
3. [Architecture du dépôt](#-architecture-du-dépôt)
4. [Stack technique](#-stack-technique)
5. [Installation et lancement](#-installation-et-lancement)
6. [Configuration Firebase (Optionnel)](#-configuration-firebase-optionnel)
7. [API REST & WebSocket](#-api-rest--websocket)
8. [Comptes de démonstration](#-comptes-de-démonstration)
9. [Tests](#-tests)

---

## 🎯 Présentation du projet

**Mundiapolis Transport** digitalise l'expérience de transport universitaire entre les différentes zones de Casablanca (**Zone Azhar**, **Zone Ain Sbaa**, **Zone Sidi Moumen**) et le campus de l'Université Mundiapolis.

Conçue à partir d'une maquette Figma de **18 écrans** et enrichie selon les recommandations d'un **audit UX/UI**, l'application s'articule autour de deux espaces dédiés (**Étudiant** et **Administration**) partageant un domaine métier unifié (`mundiapolis_shared`).

---

## ✨ Fonctionnalités

### 🎓 Espace Étudiant
* **Authentification institutionnelle** :
  * Sélection de l'espace (Étudiant / Administration).
  * Connexion restreinte au domaine `@mundiapolis.ma` (e-mail/mot de passe, connexion Google simulée/OAuth et réinitialisation de mot de passe).
* **Accueil & Trajets intelligents** :
  * Consultation des lignes actives (**Transport N01**, **N02**, **N03**) selon le sens **Aller** (matin), la **Pause 09h–17h** et le **Retour**.
  * Rappel personnalisable pour le départ de 17h (`notifyAt17`).
* **Gestion de l'arrêt** :
  * Sélection et changement d'arrêt favori filtrés par zone géographique avec barre de recherche.
* **Suivi du bus en temps réel** :
  * Visualisation du bus sur carte vectorielle, itinéraire piéton vers l'arrêt et mode de repli GPS hors ligne.
  * Télémétrie actualisée en direct via **WebSocket** (`/ws/tracking`).
* **Réclamations & Profil** :
  * Envoi de réclamations ciblées sur une ligne et suivi de leur statut (`À traiter`, `En cours`, `Résolue`).
  * Consultation du profil étudiant (numéro étudiant, zone, arrêt, compteur de trajets) et notifications.

### 🛠️ Espace Administration
* **Tableau de bord KPI** :
  * Vue synthétique cliquable (lignes actives, bus en service, réclamations ouvertes, alertes).
* **Gestion des lignes et arrêts** :
  * Création, modification et suppression de lignes par zone (avec confirmation nommant explicitement la ligne).
  * Détail d'une ligne : réordonnancement des arrêts par glisser-déposer (*drag & drop*), ajout d'arrêts avec **contrôle chronologique strict** (`DomainValidators.validateStopChronology`) et support des arrêts partagés.
* **Traitement des réclamations** :
  * Mise à jour des statuts et rédaction de réponses officielles aux étudiants.
* **Gouvernance & Audit** :
  * Journal d'audit (`AuditLogModel`) traçant les actions critiques d'administration et gestion du profil admin.

---

## 🗂️ Architecture du dépôt

Le projet suit une architecture modulaire en monorepo composée de quatre briques principales :

```text
MundiaCarProjet/
├── shared/                        # Package Dart partagé (mundiapolis_shared)
│   └── lib/src/
│       ├── models.dart            # Modèles métier (User, Zone, BusLine, Stop, Passage, Tracking, Complaint, Notification, AuditLog)
│       └── validators.dart        # Validateurs (@mundiapolis.ma, format HH:mm, chronologie des arrêts)
│
├── backend/                       # API REST & WebSocket Dart (mundiapolis_backend)
│   ├── bin/server.dart            # Point d'entrée du serveur HTTP/WS (port 8080 par défaut)
│   ├── data/db.json               # Persistance JSON locale pré-remplie (SeedData)
│   ├── lib/src/
│   │   ├── api_server.dart        # Routes REST, simulation de suivi et broadcast WebSocket
│   │   ├── transport_store.dart   # Abstraction de persistance + LocalTransportStore
│   │   ├── firestore_store.dart   # Adaptateur Cloud Firestore REST API v1
│   │   ├── firestore_mapper.dart  # Mapping JSON <-> Documents Firestore
│   │   └── seed_data.dart         # Jeu de données initial (utilisateurs, zones, lignes N01-N03, arrêts)
│   └── test/backend_test.dart     # Tests unitaires et d'intégration du backend
│
├── firebase/                      # Configuration & sécurité Firebase
│   ├── firebase.json              # Configuration CLI Firebase
│   ├── firestore.rules            # Règles de sécurité (restriction @mundiapolis.ma & rôles admin)
│   ├── firestore.indexes.json     # Index composites Cloud Firestore
│   └── README_FIREBASE.md         # Guide détaillé de déploiement Firebase
│
└── mundiapolis_transport_app/     # Application Flutter (Mobile, Web & Desktop)
    └── lib/
        ├── main.dart              # Initialisation dynamique (Firebase direct ou Backend Dart)
        ├── firebase_options.dart  # Configuration générée par FlutterFire
        ├── core/                  # Thème Material 3 (app_theme.dart) & widgets communs
        ├── services/              # TransportRepository (DartBackend / FirebaseDirect) & cache local
        ├── state/                 # Gestion d'état réactive (AppState)
        └── screens/
            ├── auth/              # Sélection d'espace & connexion
            ├── student/           # Accueil, changement d'arrêt, suivi carte, réclamations, profil
            ├── admin/             # Dashboard, gestion des lignes/arrêts, réclamations, profil
            └── shared/            # Modales et feuilles d'actions partagées
```

```mermaid
flowchart LR
    App["Flutter App\n(mundiapolis_transport_app)"]
    Shared["mundiapolis_shared\n(Modèles & Validateurs)"]
    Backend["Dart Backend\n(Shelf REST + WebSocket)"]
    LocalDB["Local JSON\n(data/db.json)"]
    Firestore["Cloud Firestore\n& Firebase Auth"]

    App -->|utilise| Shared
    Backend -->|utilise| Shared
    App -->|Mode Local / HTTP+WS| Backend
    App -->|Mode Firebase Direct| Firestore
    Backend -->|Par défaut| LocalDB
    Backend -->|Si FIREBASE_PROJECT_ID| Firestore
```

---

## 🧰 Stack technique

| Couche | Technologies |
| :--- | :--- |
| **Frontend** | Flutter, Material 3, `http`, `shared_preferences`, `web_socket_channel` |
| **Backend** | Dart SDK (`^3.5.0`), `shelf`, `shelf_router`, `shelf_cors_headers`, `shelf_web_socket`, `crypto` |
| **Base de données & Auth** | Stockage JSON local (`data/db.json`) **ou** Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`) |
| **Domaine partagé** | Package Dart `mundiapolis_shared` |

---

## 🚀 Installation et lancement

### Prérequis
* **Dart SDK** (`>= 3.5.0`)
* **Flutter SDK** (`>= 3.13.5` / compatible avec `mundiapolis_transport_app/pubspec.yaml`)
* Navigateur Chrome, émulateur Android/iOS ou cible Desktop

### 1. Lancer le Backend Dart
Le serveur démarre immédiatement en mode autonome avec une base JSON locale pré-remplie (`backend/data/db.json`), sans aucune configuration externe requise :

```powershell
cd backend
dart pub get
dart run bin/server.dart
```

Le serveur écoute par défaut sur `http://0.0.0.0:8080` et lance la simulation de position des bus toutes les 4 secondes.

### 2. Lancer l'application Flutter

Dans un second terminal :

```powershell
cd mundiapolis_transport_app
flutter pub get
flutter run -d chrome
```

> **Note :** Pour cibler une URL de backend personnalisée (ex. depuis un émulateur Android ou un serveur distant), utilisez `--dart-define` :
> ```powershell
> flutter run --dart-define=BACKEND_URL=http://10.0.2.2:8080
> ```

---

## 🔥 Configuration Firebase (Optionnel)

L'application et le backend supportent deux modes de fonctionnement basculables sans modifier la logique métier :

1. **Déployer les règles et index Firestore** depuis `firebase/` :
   ```powershell
   firebase deploy --only firestore
   ```
2. **Connecter le Backend Dart à Cloud Firestore REST API v1** :
   ```powershell
   cd backend
   $env:FIREBASE_PROJECT_ID = "votre-project-id"
   $env:FIREBASE_API_KEY = "votre-web-api-key"
   dart run bin/server.dart
   ```
3. **Connecter directement l'application Flutter à Firebase** :
   ```powershell
   cd mundiapolis_transport_app
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Puis passez `DefaultFirebaseOptions.isConfigured = true` dans `mundiapolis_transport_app/lib/firebase_options.dart`.

*(Consultez [firebase/README_FIREBASE.md](firebase/README_FIREBASE.md) pour le guide complet.)*

---

## 📡 API REST & WebSocket

Le serveur Dart expose les endpoints suivants :

| Domaine | Méthode & Route | Description |
| :--- | :--- | :--- |
| **Santé** | `GET /health` | Vérification de disponibilité du serveur |
| **Bootstrap** | `GET /api/bootstrap` | Chargement initial des zones, lignes, arrêts, passages, bus et notifications |
| **Authentification** | `POST /api/auth/login`, `/google`, `/forgot-password`, `/change-password` | Connexion `@mundiapolis.ma`, OAuth Google et gestion du mot de passe |
| **Utilisateurs** | `PUT /api/users/<id>/stop`, `/notify17`, `PUT /api/users/<id>` | Mise à jour de l'arrêt favori, rappel 17h et profil |
| **Lignes** | `GET /api/lines`, `POST /api/lines`, `PUT /api/lines/<id>`, `DELETE /api/lines/<id>` | CRUD complet des lignes de transport |
| **Arrêts & Passages** | `GET /api/lines/<id>/passages`, `POST /api/lines/<id>/stops`, `PUT /api/lines/<id>/passages/reorder`, `PUT/DELETE /api/passages/<id>` | Gestion des arrêts, horaires et réordonnancement |
| **Suivi Bus** | `GET /api/buses`, `GET /api/buses/<lineId>/tracking`, `POST .../simulate-step`, `PUT .../gps` | Télémétrie, simulation d'avancement et bascule GPS |
| **Réclamations** | `GET/POST /api/complaints`, `PATCH /api/complaints/<id>` | Création, consultation et traitement admin |
| **Notifications & Admin** | `GET /api/notifications`, `PATCH .../read`, `GET /api/admin/dashboard` | Notifications utilisateur, KPIs et journal d'audit |
| **Temps réel** | `WS /ws/tracking` | Flux WebSocket diffusant la position des bus en direct |

---

## 🔑 Comptes de démonstration

Les comptes suivants sont pré-chargés automatiquement au démarrage :

| Rôle | Nom | Adresse e-mail | Mot de passe | Zone / Arrêt par défaut |
| :--- | :--- | :--- | :--- | :--- |
| **Étudiant** | **Ilyas Sekhsoukhi** | `ilyas.sekhsoukhi@mundiapolis.ma` | `123456` | Zone Azhar — Tanwir |
| **Étudiant** | **Mohamed Benaounia** | `mohamed.benaounia@mundiapolis.ma` | `123456` | Zone Ain sbaa — Ain Sbaa Gare |
| **Administration** | **Administrateur** | `admin@mundiapolis.ma` | `admin123` | — |

---

## 🧪 Tests

Pour exécuter les suites de tests du backend et de l'application Flutter :

```powershell
# Tests du backend Dart
cd backend
dart test

# Tests de l'application Flutter
cd ..\mundiapolis_transport_app
flutter test
```
