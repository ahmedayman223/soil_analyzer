import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'services/final_decision_service.dart';

class RobotResultScreen extends StatefulWidget {
  const RobotResultScreen({super.key});

  @override
  State<RobotResultScreen> createState() => _RobotResultScreenState();
}

class _RobotResultScreenState extends State<RobotResultScreen> {
  bool isLoading = false;
  Map<String, dynamic>? data;
  Uint8List? robotImage;

  @override
  void initState() {
    super.initState();
    fetchResult();
  }

  Future<void> fetchResult() async {
    if (isLoading) return;
    final owner = FirebaseAuth.instance.currentUser?.uid;
    setState(() => isLoading = true);

    try {
      final result = await FinalDecisionService.getFinalDecision();

      final details = result["details"] ?? {};

      Uint8List? imageBytes;

      final raw = details["last_image_base64"];

      if (raw != null && raw.toString().isNotEmpty) {
        String base64Str = raw.toString();

        if (base64Str.contains(',')) {
          base64Str = base64Str.split(',').last;
        }

        base64Str = base64Str.replaceAll(RegExp(r'\s'), '');

        try {
          imageBytes = base64Decode(base64Str);
        } catch (_) {
          imageBytes = null;
        }
      }

      if (!mounted || owner != FirebaseAuth.instance.currentUser?.uid) return;
      setState(() {
        data = result;
        robotImage = imageBytes;
        isLoading = false;
      });

      final user = FirebaseAuth.instance.currentUser;

      if (user != null && details["final_decision"] != null) {
        await FirebaseFirestore.instance.collection('analysis_results').add({
          "userId": user.uid,
          "prediction": result["message"] ?? "robot_result",
          if (details["confidence"] is num) "confidence": details["confidence"],
          "type": "robot",
          "createdAt": FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        data = {
          "message": "Error loading data",
          "color": "grey",
          "details": {},
        };
        robotImage = null;
      });
    }
  }

  Color getColor(String status) {
    switch (status.toLowerCase()) {
      case "acceptable":
        return Colors.green;

      case "unacceptable":
        return Colors.red;

      case "warning":
        return Colors.orange;

      default:
        return const Color.fromARGB(255, 143, 142, 142);
    }
  }

  IconData getIcon(String status) {
    switch (status.toLowerCase()) {
      case "acceptable":
        return Icons.check_circle;

      case "unacceptable":
        return Icons.cancel;

      case "warning":
        return Icons.warning;

      default:
        return Icons.help_outline;
    }
  }

  String formatDate(dynamic date) {
    try {
      DateTime parsed = DateTime.parse(date.toString());
      return DateFormat('MMM dd, yyyy\nh:mm a').format(parsed);
    } catch (_) {
      return "-";
    }
  }

  String getSensorStatus(String sensor, dynamic value) {
    final v = (value is num)
        ? value.toDouble()
        : double.tryParse(value.toString());
    if (v == null || !v.isFinite) return 'Unknown';

    switch (sensor) {
      case "temperature":
        if (v < 15) return "Low";
        if (v > 35) return "High";
        return "Normal";

      case "moisture":
        if (v < 30) return "Normal";
        return "High";

      case "ph":
        if (v < 5.5) return "Low";
        if (v > 8.5) return "High";
        return "Normal";

      case "ec":
        if (v < 2.0) return "Low";
        if (v > 4.0) return "High";
        return "Normal";

      case "turbidity":
        if (v < 100.0) return "Normal";
        return "High";

      default:
        return "-";
    }
  }

  bool isNormal(String sensor, dynamic value) {
    return getSensorStatus(sensor, value) == "Normal";
  }

  @override
  Widget build(BuildContext context) {
    final details = (data?["details"] is Map) ? data!["details"] : {};

    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Robot Result",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (data?['message'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        data!['message'].toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 170,
                      width: double.infinity,
                      child: robotImage == null
                          ? Container(
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: Icon(
                                  Icons.image_not_supported,
                                  size: 45,
                                ),
                              ),
                            )
                          : Image.memory(robotImage!, fit: BoxFit.cover),
                    ),
                  ),

                  const SizedBox(height: 18),

                  _analysisCard(
                    title: "AI Camera Analysis",
                    status: "${details["camera_status"] ?? "-"}",
                    icon: Icons.camera_alt,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 14),

                  _analysisCard(
                    title: "Sensor Analysis",
                    status: "${details["sensor_status"] ?? "-"}",
                    icon: Icons.water_drop,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 14),

                  _analysisCard(
                    title: "Final Decision",
                    status: "${details["final_decision"] ?? "-"}",
                    icon: Icons.verified_rounded,
                    color: Colors.deepPurple,
                  ),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Soil Parameters",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        _parameterTile(
                          icon: Icons.thermostat,
                          iconColor: Colors.red,
                          title: "Temperature",
                          value: "${details["temperature"] ?? "-"} °C",
                          range: "15 - 35 °C",
                          status: getSensorStatus(
                            "temperature",
                            details["temperature"],
                          ),
                        ),

                        _parameterTile(
                          icon: Icons.water_drop,
                          iconColor: Colors.blue,
                          title: "Moisture",
                          value: "${details["moisture"] ?? "-"} %",
                          range: "0 - 30 %",
                          status: getSensorStatus(
                            "moisture",
                            details["moisture"],
                          ),
                        ),

                        _parameterTile(
                          icon: Icons.science,
                          iconColor: Colors.deepPurple,
                          title: "pH",
                          value: "${details["ph"] ?? "-"}",
                          range: "5.5 - 8.5",
                          status: getSensorStatus("ph", details["ph"]),
                        ),

                        _parameterTile(
                          icon: Icons.bolt,
                          iconColor: Colors.orange,
                          title: "EC",
                          value: "${details["ec"] ?? "-"}",
                          range: "2 - 4",
                          status: getSensorStatus("ec", details["ec"]),
                        ),

                        _parameterTile(
                          icon: Icons.blur_on,
                          iconColor: Colors.teal,
                          title: "Turbidity",
                          value: "${details["turbidity"] ?? "-"}",
                          range: "0 - 100",
                          status: getSensorStatus(
                            "turbidity",
                            details["turbidity"],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.deepPurple.withValues(
                            alpha: .1,
                          ),
                          child: const Icon(
                            Icons.calendar_month,
                            color: Colors.deepPurple,
                          ),
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Analysis Time",
                                style: TextStyle(
                                  color: Colors.deepPurple,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                formatDate(details["last_update"]),
                                style: const TextStyle(fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 134, 2, 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: isLoading ? null : fetchResult,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: const Text(
                        "Analyze Again",
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
    );
  }

  Widget _analysisCard({
    required String title,
    required String status,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 6),

                Row(
                  children: [
                    Icon(getIcon(status), color: getColor(status), size: 18),
                    const SizedBox(width: 6),
                    Text(
                      status,
                      style: TextStyle(
                        color: getColor(status),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _parameterTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String range,
    required String status,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: iconColor.withValues(alpha: .12),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text("Range: $range", style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: status == "Normal"
              ? Colors.green.withValues(alpha: .1)
              : status == "Low"
              ? Colors.orange.withValues(alpha: .1)
              : Colors.red.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.circle,
              size: 10,
              color: status == "Normal"
                  ? Colors.green
                  : status == "Low"
                  ? Colors.orange
                  : Colors.red,
            ),
            const SizedBox(width: 5),
            Text(
              status,
              style: TextStyle(
                color: status == "Normal"
                    ? Colors.green
                    : status == "Low"
                    ? Colors.orange
                    : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
