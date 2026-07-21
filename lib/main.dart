import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'screens/main_screen.dart';

// Kamera listesi tüm sayfalardan (screens) ulaşılabilsin diye burada tanımlandı
List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint("Kameralar başlatılamadı: $e");
  }
  runApp(const AccessibilityApp());
}

class AccessibilityApp extends StatelessWidget {
  const AccessibilityApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Erişilebilir Okul',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFFFFF),
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF1F2937)),
          titleTextStyle: TextStyle(color: Color(0xFF1F2937), fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
      // Uygulama doğrudan bizim yeni klasördeki main_screen.dart dosyasına yönlendirildi
      home: const MainScreen(),
    );
  }
}
