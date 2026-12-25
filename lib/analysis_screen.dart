import 'services/final_decision_service.dart';

import 'dart:io';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  File? imageFile;
  bool isLoading = false;
  String result = "";

  final picker = ImagePicker();

  Future<void> pickFromGallery() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (mounted && picked != null) {
      setState(() {
        imageFile = File(picked.path);
        result = "";
      });
    }
  }

  Future<void> pickFromCamera() async {
    final picked = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );

    if (mounted && picked != null) {
      setState(() {
        imageFile = File(picked.path);
        result = "";
      });
    }
  }

  Future<void> analyzeImage() async {
    if (imageFile == null) {
      setState(() {
        result = "من فضلك اختر صورة أولاً";
      });
      return;
    }

    setState(() {
      isLoading = true;
      result = "";
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw StateError('Login required');
      final request = http.MultipartRequest(
        'POST',
        FinalDecisionService.resolve('predict-camera'),
      );
      request.headers['Accept'] = 'application/json';
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile!.path),
      );
      final response = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final body = await response.stream.bytesToString().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != 200) throw const FormatException();
      final jsonData = jsonDecode(body);
      final prediction = jsonData['result'];
      final confidence = jsonData['confidence'];
      if (prediction is! String ||
          prediction.trim().isEmpty ||
          confidence is! num) {
        throw const FormatException();
      }
      if (FirebaseAuth.instance.currentUser?.uid != userId) return;
      await FirebaseFirestore.instance.collection('analysis_results').add({
        "userId": userId,
        "prediction": prediction,
        "confidence": confidence,
        "type": "camera",
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (mounted) setState(() => result = "$prediction\nالثقة: $confidence");
    } catch (_) {
      if (mounted)
        setState(
          () => result = "تعذّر التحليل. تحقق من إعداد الخادم والاتصال.",
        );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),

      appBar: AppBar(
        title: const Text("Camera Analysis"),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ================= IMAGE CARD =================
            Container(
              width: double.infinity,
              height: 240,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(blurRadius: 10, color: Colors.black12),
                ],
              ),
              child: imageFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.file(imageFile!, fit: BoxFit.cover),
                    )
                  : const Center(
                      child: Icon(Icons.image, size: 80, color: Colors.grey),
                    ),
            ),

            const SizedBox(height: 20),

            // ================= PICK BUTTONS =================
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    "Gallery",
                    Icons.photo,
                    Colors.blue,
                    pickFromGallery,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionButton(
                    "Camera",
                    Icons.camera_alt,
                    Colors.green,
                    pickFromCamera,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ================= ANALYZE BUTTON =================
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : analyzeImage,
                icon: const Icon(Icons.analytics),
                label: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Analyze Image"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ================= RESULT CARD =================
            if (result.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(blurRadius: 10, color: Colors.black12),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.insights, size: 50, color: Colors.orange),
                    const SizedBox(height: 10),
                    Text(
                      result,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: Icon(icon, color: Colors.white),
        label: Text(title),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
