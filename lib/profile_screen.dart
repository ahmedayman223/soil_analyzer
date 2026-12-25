import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'services/storage_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>?> _userDataFuture;

  @override
  void initState() {
    super.initState();
    _userDataFuture = _getCurrentUserData();
  }

  Future<Map<String, dynamic>?> _getCurrentUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          return {
            'id': user.uid,
            'name': userDoc['name'] ?? 'User',
            'email': user.email ?? '',
            'phone': userDoc['phone'] ?? '',
          };
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),

      appBar: AppBar(
        title: const Text("Profile"),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),

      body: FutureBuilder<Map<String, dynamic>?>(
        future: _userDataFuture,

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = snapshot.data;

          final name = userData?['name'] ?? 'User';
          final email = userData?['email'] ?? '';
          final phone = userData?['phone'] ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),

            child: Column(
              children: [
                // ================= PROFILE CARD =================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(25),

                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),

                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
                    ),

                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 20,
                        color: Colors.black26,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),

                  child: Column(
                    children: [
                      // AVATAR
                      Container(
                        width: 110,
                        height: 110,

                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),

                        child: const Icon(
                          Icons.person,
                          size: 70,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // NAME
                      Text(
                        name,
                        textAlign: TextAlign.center,

                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // EMAIL
                      Text(
                        email,
                        textAlign: TextAlign.center,

                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white70,
                        ),
                      ),

                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 6),

                        Text(
                          phone,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // ================= SETTINGS =================
                _sectionTitle("Settings"),

                const SizedBox(height: 15),

                _menuButton(
                  icon: Icons.info_outline,
                  title: "About Application",
                  color: Colors.blue,
                  onTap: () => _showAboutDialog(context),
                ),

                const SizedBox(height: 15),

                _menuButton(
                  icon: Icons.help_outline,
                  title: "Help & Support",
                  color: Colors.orange,
                  onTap: () => _showSupportDialog(context),
                ),

                const SizedBox(height: 15),

                _menuButton(
                  icon: Icons.logout_rounded,
                  title: "Logout",
                  color: Colors.red,
                  onTap: () => _showLogoutDialog(context),
                ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= SECTION TITLE =================
  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }

  // ================= MODERN TILE =================

  // ================= MENU BUTTON =================
  Widget _menuButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,

      child: ElevatedButton.icon(
        onPressed: onTap,

        icon: Icon(icon, color: Colors.white),

        label: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          elevation: 5,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  // ================= LOGOUT =================
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,

      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: const Text("Logout"),

        content: const Text("Are you sure you want to logout?"),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),

          TextButton(
            onPressed: () async {
              await StorageService.logoutFromFirebase();

              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,

                  MaterialPageRoute(builder: (_) => const LoginScreen()),

                  (route) => false,
                );
              }
            },

            child: const Text("Logout", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ================= ABOUT =================
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,

      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: const Text("About App"),

        content: const Text(
          "تطبيق Smart Sand Analysis هو تطبيق ذكي لتحليل التربة والرمل باستخدام تقنيات الذكاء الاصطناعي.",
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  // ================= SUPPORT =================
  void _showSupportDialog(BuildContext context) {
    showDialog(
      context: context,

      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),

        title: const Text("Help & Support"),

        content: const Text(
          "للحصول على أفضل النتائج، تأكد من أن صورة التربة واضحة ومضاءة جيدًا.",
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}
