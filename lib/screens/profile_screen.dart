import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart'; // GALERİ İÇİN EKLENDİ
import 'dart:io'; // YEREL DOSYA İÇİN EKLENDİ

class ProfileScreen extends StatefulWidget {
  final String? currentImageUrl;
  final ValueChanged<String?> onSave;
  const ProfileScreen({Key? key, this.currentImageUrl, required this.onSave}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _tempImageUrl;
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _surnameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tempImageUrl = widget.currentImageUrl;
    _loadProfileData(); 
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameController.text = prefs.getString('profile_name') ?? '';
      _surnameController.text = prefs.getString('profile_surname') ?? '';
      _phoneController.text = prefs.getString('profile_phone') ?? '';
      _studentIdController.text = prefs.getString('profile_student_id') ?? '';
    });
  }

  Future<void> _saveProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', _nameController.text);
    await prefs.setString('profile_surname', _surnameController.text);
    await prefs.setString('profile_phone', _phoneController.text);
    await prefs.setString('profile_student_id', _studentIdController.text);
    
    widget.onSave(_tempImageUrl);
    if (mounted) Navigator.pop(context);
  }

  // YENİ: GALERİDEN FOTOĞRAF SEÇME FONKSİYONU
  Future<void> _pickImageFromGallery() async {
    final ImagePicker picker = ImagePicker();
    // Galeriyi aç ve fotoğraf seçtir
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        // Seçilen fotoğrafın telefondaki gerçek yolunu (path) kaydet
        _tempImageUrl = image.path; 
      });
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isOptional = false, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          hintText: isOptional ? "İsteğe Bağlı" : "Bilgiyi giriniz...",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _phoneController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Bilgileri')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImageFromGallery, // TIKLANDIĞINDA ARTIK GALERİ AÇILACAK
              child: CircleAvatar(
                radius: 60,
                backgroundColor: const Color(0xFFF3F4F6),
                // YENİ: NetworkImage YERİNE FileImage KULLANILDI
                backgroundImage: _tempImageUrl != null && _tempImageUrl!.isNotEmpty 
                    ? FileImage(File(_tempImageUrl!)) 
                    : null,
                child: _tempImageUrl == null || _tempImageUrl!.isEmpty 
                    ? const Icon(Icons.add_a_photo, size: 40, color: Color(0xFF9CA3AF)) 
                    : null,
              ),
            ),
            const SizedBox(height: 30),
            _buildTextField("İsim", _nameController),
            _buildTextField("Soyisim", _surnameController),
            _buildTextField("Telefon Numarası", _phoneController, keyboardType: TextInputType.phone),
            _buildTextField("Öğrenci Numarası", _studentIdController, isOptional: true, keyboardType: TextInputType.number),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveProfileData,
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text("KAYDET", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
