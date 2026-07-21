import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/main.dart'; // Senin projenin adı 'app' olduğu için böyle kalmalı
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Uygulama başlatma testi', (WidgetTester tester) async {
    // MyApp yerine bizim gerçek sınıfımız olan AccessibilityApp'i çağırıyoruz
    await tester.pumpWidget(const AccessibilityApp());
    await tester.pumpAndSettle();

    // Uygulamanın çökmeksizin ekrana geldiğini doğrula
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Erişilebilir Okul'), findsOneWidget);
    expect(find.textContaining('GÖRME ASİSTANI'), findsOneWidget);
  });

  testWidgets('Gorme asistani alt modullerini gosterir', (WidgetTester tester) async {
    await tester.pumpWidget(const AccessibilityApp());
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('GÖRME ASİSTANI'));
    await tester.pumpAndSettle();

    expect(find.text('Sesli Navigasyon'), findsOneWidget);
    expect(find.text('Engel ve Tehlike Algılama'), findsOneWidget);
    expect(find.text('Metin Okuyucu (OCR)'), findsOneWidget);
    expect(find.text('Akıllı Bina Entegrasyonu'), findsOneWidget);
    expect(find.text('Yüz ve Kişi Tanıma'), findsOneWidget);
  });
}
