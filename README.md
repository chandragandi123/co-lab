# CO-LAB — College Idea Sharing Platform

A cross-platform **Flutter + Firebase + Cloud Firestore + Material 3** mobile and web application where college students pitch ideas, get real-time peer feedback, and recruit cross-disciplinary teammates.

## Highlights

- **Campus-Native, LinkedIn-Inspired UX (Original Design)**:
  - **Idea Discovery Feed**: Structured project pitch cards with author campus headline, maturity stage (`Spark`, `Prototype`, `MVP`, `Launched`), open roles (`Flutter Dev`, `UI/UX`, `ML/AI`), domain filtering, instant search, and trending sort.
  - **Real-Time Engagement**: Transactional sparks (likes), bookmarks, and live discussion threads (`ideas/{ideaId}/comments`).
  - **Collaboration Hub (`Launchpad`)**: Apply for specific open roles with a 1-line pitch, review incoming builder applications or invites, and accept teammates in real time.
  - **Campus Builders Directory (`Builders`)**: Discover peers by technical/product skills and availability, and invite them directly to your ideas.
  - **Adaptive Material 3 Shell**: `NavigationBar` on mobile, `NavigationRail` on tablet/desktop, plus light & dark themes.
- **Dual-Mode Repository Architecture**:
  - **Live Firebase Mode**: `FirebaseAuthRepository` + `FirestoreIdeaRepository` with Firestore transactions, batched writes, and real-time `.snapshots()` streams.
  - **Zero-Config Demo Mode**: `DemoAuthRepository` + `DemoIdeaRepository` with seeded campus pitches and real-time `StreamController` updates so you can run and test immediately before connecting Firebase.

## Project Structure

```text
lib/
  main.dart                      # Firebase init + ColabScope + AuthGate
  firebase_options.dart          # FlutterFire configuration (placeholder until configured)
  core/
    theme/colab_theme.dart       # Material 3 Light & Dark themes
    utils/time_ago.dart          # Relative timestamp formatting
    widgets/                     # ColabAvatar, StageBadge, RoleChip
  models/                        # StudentProfile, IdeaPost, IdeaComment, CollabRequest
  repositories/                  # AuthRepository, IdeaRepository, ColabScope
  features/
    auth/                        # Sign-in, campus onboarding, Demo quick-login
    shell/                       # Adaptive NavigationBar / NavigationRail shell
    feed/                        # Idea feed, Pitch composer, comments & collab modals
    launchpad/                   # Requests inbox/outbox, My Pitches, Saved ideas
    builders/                    # Campus talent directory & teammate invitations
    profile/                     # Builder portfolio, stats, availability & theme toggles
firestore.rules                  # Role-scoped Cloud Firestore security rules
firestore.indexes.json           # Composite indexes for collaboration_requests
```

## Getting Started

1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Run immediately in **Demo Mode** (no Firebase setup required):
   ```bash
   flutter run
   ```
3. **(Optional) Connect Live Firebase Auth + Cloud Firestore**:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   firebase deploy --only firestore:rules,firestore:indexes
   ```
   Enable **Email/Password** in Firebase Authentication and create a Cloud Firestore database. Once `lib/firebase_options.dart` is generated with real keys, CO-LAB automatically switches from Demo Mode to Live Firebase Mode.

## Testing & Verification

```bash
flutter analyze
flutter test
```

> **Windows Desktop Note**: If building for Windows desktop with Firebase plugins, enable Windows Developer Mode (`start ms-settings:developers`) so Flutter can create plugin symlinks. Mobile (`android`/`ios`), `web`, `flutter analyze`, and `flutter test` do not require symlinks.
