import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/colab_theme.dart';
import 'features/ai_agent/colab_ai_overlay.dart';
import 'features/auth/auth_screen.dart';
import 'features/shell/colab_shell.dart';
import 'firebase_options.dart';
import 'models/student_profile.dart';
import 'repositories/auth_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/colab_scope.dart';
import 'repositories/idea_repository.dart';
import 'repositories/pixel_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final controller = ColabController(
    authRepository: FirebaseAuthRepository(),
    ideaRepository: FirestoreIdeaRepository(),
    pixelRepository: FirestorePixelRepository(),
    chatRepository: FirestoreChatRepository(),
  );

  runApp(ColabApp(controller: controller));
}

/// Root Material 3 application for CO-LAB.
class ColabApp extends StatelessWidget {
  const ColabApp({super.key, required this.controller});

  final ColabController controller;

  @override
  Widget build(BuildContext context) {
    return ColabScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'CO-LAB — College Idea Sharing',
            debugShowCheckedModeBanner: false,
            theme: ColabTheme.light(),
            darkTheme: ColabTheme.dark(),
            themeMode: controller.themeMode,
            builder: (context, child) {
              return Stack(
                children: [
                  ?child,
                  const ColabAiOverlay(),
                ],
              );
            },
            home: StreamBuilder<StudentProfile?>(
              initialData: controller.authRepository.currentUser,
              stream: controller.authRepository.authStateChanges(),
              builder: (context, snapshot) {
                final user = snapshot.data;
                if (user == null) {
                  return const AuthScreen();
                }
                return ColabShell(currentUser: user);
              },
            ),
          );
        },
      ),
    );
  }
}
