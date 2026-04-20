import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'login_page.dart';
import 'final_homepage.dart';

class AuthCheck extends StatefulWidget {
  const AuthCheck({super.key});

  @override
  State<AuthCheck> createState() => _AuthCheckState();
}

class _AuthCheckState extends State<AuthCheck> {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _checkAndAutoLogin();
  }

  Future<void> _checkAndAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('remember_me') ?? false;
    final autoLogin = prefs.getBool('auto_login_on_start') ?? false;
    final savedUsername = prefs.getString('saved_username') ?? '';
    final savedPassword = prefs.getString('saved_password') ?? '';

    if (rememberMe && autoLogin && savedUsername.isNotEmpty && savedPassword.isNotEmpty) {
      // Auto login attempt
      try {
        final url = Uri.parse("https://digitalbadapatra.com/api/v1/login");
        final response = await http.post(
          url,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"email": savedUsername, "password": savedPassword}),
        );

        if (response.statusCode == 200) {
          final jsonResponse = jsonDecode(response.body);

          if (jsonResponse["status"] == "success") {
            String userId = jsonResponse["user_info"]?["userid"]?.toString()
                ?? jsonResponse["user_info"]?["id"]?.toString() ?? '';
            final orgCode = jsonResponse["organization_info"]?["org_code"]?.toString() ?? '';
            final orgId = jsonResponse["user_info"]?["orgid"]?.toString() ?? '';
            final token = jsonResponse["token"]?.toString() ?? '';
            final badapatradata = jsonResponse["badapatradata"] ?? [];
            final teams = jsonResponse["teams"] ?? [];
            final displayHeadingData = jsonResponse["badapatradata_display_heading"] as Map<String, dynamic>?;
            final gallery = jsonResponse["gallery"] ?? [];

            if (userId.isNotEmpty && orgId.isNotEmpty && token.isNotEmpty) {
              await _secureStorage.write(key: "userid", value: userId);
              await _secureStorage.write(key: "orgid", value: orgId);
              await _secureStorage.write(key: "orgCode", value: orgCode);
              await _secureStorage.write(key: "token", value: token);

              if (displayHeadingData != null) {
                await _secureStorage.write(
                  key: "displayHeading",
                  value: jsonEncode(displayHeadingData),
                );
              }

              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FinalHomePage(
                      userid: userId,
                      orgid: orgId,
                      orgCode: orgCode,
                      teams: teams,
                      loginData: jsonResponse,
                      token: token,
                      badapatradata: badapatradata,
                      displayHeading: displayHeadingData,
                      gallery: gallery,
                    ),
                  ),
                );
                return;
              }
            }
          }
        }
      } catch (e) {
        // Network error — fall through to login page
      }
    }

    // Go to login page
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Splash screen while checking
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFF1565C0)),
      ),
    );
  }
}