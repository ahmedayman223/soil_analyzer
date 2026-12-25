import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

import 'analysis_screen.dart';
import 'robot_result_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),

      appBar: AppBar(
        title: const Text("Smart Sand Analysis"),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('analysis_results')
            .where('userId', isEqualTo: user?.uid)
            .snapshots(),

        builder: (context, snapshot) {
          // ================= LOADING =================
          if (snapshot.hasError)
            return const Center(child: Text("تعذّر تحميل البيانات"));
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          // ================= COUNTERS =================

          final camera = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final type = data['type'] ?? '';
            return type.toString().toLowerCase() == 'camera';
          }).length;

          final robot = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final type = data['type'] ?? '';
            return type.toString().toLowerCase() == 'robot' ||
                type.toString().toLowerCase() == 'robot_analysis';
          }).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                // ================= WELCOME =================
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(user?.uid)
                      .get(),
                  builder: (context, userSnapshot) {
                    String name = "User";

                    if (userSnapshot.hasData && userSnapshot.data!.exists) {
                      final data =
                          userSnapshot.data!.data() as Map<String, dynamic>;

                      name = data['name'] ?? "User";
                    }

                    return Container(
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            "Welcome 👋",
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                          const Text(
                            "Smart Soil Analysis System",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 25),

                // ================= CHART =================
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(blurRadius: 10, color: Colors.black12),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Analytics",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                            sections: [
                              // CAMERA
                              PieChartSectionData(
                                value: camera.toDouble(),
                                title: "Camera",
                                color: Colors.blue,
                                radius: 65,
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              // ROBOT
                              PieChartSectionData(
                                value: robot.toDouble(),
                                title: "Robot",
                                color: Colors.orange,
                                radius: 65,
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ================= MINI CARDS =================
                Row(
                  children: [
                    _miniCard("Camera", camera, Colors.blue),

                    const SizedBox(width: 10),

                    _miniCard("Robot", robot, Colors.orange),
                  ],
                ),

                const SizedBox(height: 30),

                // ================= BUTTONS =================
                _actionButton(
                  context,
                  "تحليل التربة بالكاميرا",
                  Icons.camera_alt,
                  Colors.blue,
                  const AnalysisScreen(),
                ),

                const SizedBox(height: 15),

                _actionButton(
                  context,
                  "عرض نتيجة الروبوت",
                  Icons.smart_toy,
                  Colors.orange,
                  const RobotResultScreen(),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= MAIN STAT =================

  // ================= MINI CARD =================
  Widget _miniCard(String title, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(blurRadius: 10, color: Colors.black12)],
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              "$value",
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ACTION BUTTON =================
  Widget _actionButton(
    BuildContext context,
    String text,
    IconData icon,
    Color color,
    Widget page,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => page));
        },

        icon: Icon(icon, color: Colors.white),

        label: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
