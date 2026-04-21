import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/credit_manager.dart';
import 'services/target_manager.dart';
import 'services/user_profile_manager.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await CreditManager.init();
  await TargetManager.init();
  await UserProfileManager.init();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const ChatCoachApp());
}

class ChatCoachApp extends StatelessWidget {
  const ChatCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChatCoach',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const RootScreen(),
    );
  }
}

/// Decides: onboarding or home, reacts to profile changes
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  @override
  void initState() {
    super.initState();
    UserProfileManager.addListener(_rebuild);
  }

  @override
  void dispose() {
    UserProfileManager.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!UserProfileManager.isOnboarded) {
      return OnboardingScreen(onComplete: _rebuild);
    }
    return const HomeScreen();
  }
}
