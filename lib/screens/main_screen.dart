import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'active_navigation_screen.dart';
import 'live_camera_screen.dart';
import 'text_reader_screen.dart';
import 'profile_screen.dart';
import 'smart_building_screen.dart';
import 'face_person_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = -1;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _loadProfileImage();
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _profileImageUrl = prefs.getString('profile_image_url');
    });
  }

  Future<void> _saveProfileImage(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url != null && url.isNotEmpty) {
      await prefs.setString('profile_image_url', url);
    } else {
      await prefs.remove('profile_image_url');
    }
    if (!mounted) return;
    setState(() {
      _profileImageUrl = url;
    });
  }

  Widget _buildCategoryButton(BuildContext context, int index, String title, VoidCallback onTap) {
    bool isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 15.0),
      child: InkWell(
        onTap: () {
          setState(() { _selectedIndex = _selectedIndex == index ? -1 : index; });
          onTap();
        },
        borderRadius: BorderRadius.circular(15.0),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15.0),
            gradient: isSelected
                ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF93F5D6), Color(0xFF73A7FA)])
                : null,
            color: isSelected ? null : const Color(0xFFF9FAFB),
            boxShadow: [if (isSelected) BoxShadow(color: const Color(0xFF73A7FA).withValues(alpha: 0.4), blurRadius: 15, offset: const Offset(0, 5))],
            border: isSelected ? null : Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 25.0, horizontal: 15.0),
            child: Text(
              title,
              style: TextStyle(color: isSelected ? const Color(0xFF12333D) : const Color(0xFF4B5563), fontSize: 16, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubCategoryItem(String title, String subtitle, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10, left: 15, right: 15),
      decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E7EB), width: 1)),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1F2937))),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF9CA3AF)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Erişilebilir Okul'), centerTitle: true),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFFF3F4F6)),
              child: InkWell(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => ProfileScreen(
                    currentImageUrl: _profileImageUrl, 
                    onSave: (val) => _saveProfileImage(val)
                  )));
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                        ? CircleAvatar(radius: 35, backgroundImage: FileImage(File(_profileImageUrl!)), backgroundColor: Colors.transparent)
                        : const Icon(Icons.account_circle, size: 60, color: Color(0xFF6B7280)),
                    const SizedBox(height: 10),
                    const Text('Profilim', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                  ],
                ),
              ),
            ),
            ListTile(leading: const Icon(Icons.settings), title: const Text('Ayarlar (planlanıyor)'), enabled: false),
            ListTile(leading: const Icon(Icons.history), title: const Text('Kullanım Geçmişi (planlanıyor)'), enabled: false),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 30, top: 10),
        child: Column(
          children: [
            _buildCategoryButton(context, 0, "GÖRME ASİSTANI\n(Sesli Navigasyon)", () {}),
            if (_selectedIndex == 0) ...[
              _buildSubCategoryItem("Sesli Navigasyon", "Sesli hedef ve harita yönlendirmesi", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ActiveNavigationScreen()))),
              _buildSubCategoryItem("Engel ve Tehlike Algılama", "Tek karede nesne algılama · deneysel", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const LiveCameraScreen()))),
              _buildSubCategoryItem("Metin Okuyucu (OCR)", "Tabela, menü ve kapı yazıları", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TextReaderScreen()))),
              _buildSubCategoryItem("Akıllı Bina Entegrasyonu", "BLE cihaz keşfi · prototip", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SmartBuildingScreen()))),
              _buildSubCategoryItem("Yüz ve Kişi Algılama", "Kimlik kaydetmeden yüz algılama", () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FacePersonScreen()))),
              const SizedBox(height: 10),
            ],
            _buildCategoryButton(context, 1, "HAREKET VE KONTROL\n(Fiziksel Erişim)", () {}),
            _buildCategoryButton(context, 2, "İŞARET DİLİ ÇEVİRMENİ", () {}),
            _buildCategoryButton(context, 3, "ALTERNATİF İLETİŞİM", () {}),
            if (_selectedIndex > 0) const Padding(padding: EdgeInsets.all(20), child: Text("Bu modül yol haritasında; henüz kullanıma hazır değil.")),
          ],
        ),
      ),
    );
  }
}
