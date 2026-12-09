import 'package:material_ui/material_ui.dart';

import 'auth_repository.dart';
import 'chat_repository.dart';
import 'idea_repository.dart';
import 'pixel_repository.dart';

/// App-wide controller exposing repositories and theme state without external DI packages.
class ColabController extends ChangeNotifier {
  ColabController({
    required this.authRepository,
    required this.ideaRepository,
    PixelRepository? pixelRepository,
    ChatRepository? chatRepository,
    ThemeMode initialThemeMode = ThemeMode.light,
  })  : pixelRepository = pixelRepository ?? DemoPixelRepository(),
        chatRepository = chatRepository ?? DemoChatRepository(),
        _themeMode = initialThemeMode;

  final AuthRepository authRepository;
  final IdeaRepository ideaRepository;
  final PixelRepository pixelRepository;
  final ChatRepository chatRepository;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isDemoMode => authRepository.isDemoMode;

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  @override
  void dispose() {
    authRepository.dispose();
    ideaRepository.dispose();
    pixelRepository.dispose();
    chatRepository.dispose();
    super.dispose();
  }
}

/// InheritedNotifier making [ColabController] accessible across the widget tree.
class ColabScope extends InheritedNotifier<ColabController> {
  const ColabScope({
    super.key,
    required ColabController controller,
    required super.child,
  }) : super(notifier: controller);

  static ColabController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ColabScope>();
    assert(scope != null, 'ColabScope not found in widget tree');
    return scope!.notifier!;
  }
}
