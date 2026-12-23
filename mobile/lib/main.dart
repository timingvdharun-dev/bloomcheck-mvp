import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/enhance_controller.dart';
import 'controllers/paper_controller.dart';
import 'core/firebase_options.dart';
import 'core/theme.dart';
import 'views/screens/upload_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (err) {
    debugPrint('Firebase initialization skipped: $err');
  }
  runApp(const BloomCheckApp());
}

class BloomCheckApp extends StatelessWidget {
  const BloomCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController(),
        ),
        ChangeNotifierProvider<PaperController>(
          create: (_) => PaperController(),
        ),
        ChangeNotifierProvider<EnhanceController>(
          create: (_) => EnhanceController(),
        ),
      ],
      child: MaterialApp(
        title: 'BloomCheck',
        debugShowCheckedModeBanner: false,
        theme: BloomTheme.lightTheme,
        home: const UploadScreen(),
      ),
    );
  }
}
