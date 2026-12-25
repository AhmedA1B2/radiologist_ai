import 'package:flutter/material.dart';
import 'package:radiologist_ai/api/crud.dart';
import 'package:radiologist_ai/api/links.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/core/app_strings.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final Crud _crud = Crud();

  bool obscurePassword = true;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void login() async {
    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('login_missing'))),
      );
      return;
    } else {
      try {
        var response = await _crud.postRequest(linkLogIn, {
          "user_name": username,
          "pass": passwordController.text,
        });

        if (response['status'] == "success") {
          Navigator.of(context).pushNamedAndRemoveUntil(
            "main_dashboard",
            (route) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppStrings.t('login_invalid'))),
          );
          return;
        }
      } catch (e) {
        debugPrint('Login failed: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.t('login_error'))),
        );
      }
    }
  }

  Widget _buildBrandPanel() {
    return Container(
      padding: const EdgeInsets.all(34),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.slateGrey, Color(0xFF0B1B2B), AppColors.cyanAccentDark],
        ),
        borderRadius: BorderRadiusDirectional.horizontal(
          start: Radius.circular(26),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.cyanAccent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(21),
                  border: Border.all(color: AppColors.cyanAccent.withOpacity(0.5)),
                ),
                child: const Icon(Icons.biotech_rounded, color: AppColors.cyanAccent, size: 38),
              ),
              const SizedBox(height: 27),
              const Text(
                'RADIOLOGIST AI',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 27,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.t('login_subtitle'),
                style: const TextStyle(
                  color: Color(0xFFD1DEE9),
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 1, color: Colors.white.withOpacity(0.18)),
              const SizedBox(height: 19),
              Row(
                children: [
                  _buildFeatureDot(Icons.memory_rounded, AppStrings.isArabic ? 'تحليل محلي' : 'LOCAL AI'),
                  const SizedBox(width: 9),
                  _buildFeatureDot(Icons.center_focus_strong_rounded, 'GRAD-CAM'),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                AppStrings.isArabic ? 'منصة مساعدة لتحليل صور الأشعة' : 'AI-ASSISTED RADIOLOGY WORKSPACE',
                style: const TextStyle(
                  color: Color(0xFFAFC3D4),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureDot(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.11)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.cyanAccent, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    final labelStyle = const TextStyle(
      color: AppColors.slateGrey,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(34, 36, 34, 30),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.panelTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.lock_person_outlined, color: AppColors.cyanAccentDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('welcome_back'),
                      style: const TextStyle(
                        color: AppColors.slateGrey,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.isArabic ? 'سجّل الدخول إلى مساحة العمل' : 'Sign in to your clinical workspace',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 29),
          Text(AppStrings.t('username'), style: labelStyle),
          const SizedBox(height: 8),
          TextField(
            style: const TextStyle(color: AppColors.slateGrey),
            controller: usernameController,
            keyboardType: TextInputType.text,
            decoration: InputDecoration(
              hintText: AppStrings.t('username_hint'),
              hintStyle: const TextStyle(color: Color(0xFF9AAABA), fontSize: 13),
              prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.cyanAccentDark),
              filled: true,
              fillColor: AppColors.panelSoft,
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.cyanAccent, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 19),
          Text(AppStrings.t('password'), style: labelStyle),
          const SizedBox(height: 8),
          TextField(
            style: const TextStyle(color: AppColors.slateGrey),
            controller: passwordController,
            obscureText: obscurePassword,
            decoration: InputDecoration(
              hintText: AppStrings.t('password_hint'),
              hintStyle: const TextStyle(color: Color(0xFF9AAABA), fontSize: 13),
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.cyanAccentDark),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    obscurePassword = !obscurePassword;
                  });
                },
                icon: Icon(
                  obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: AppColors.textMuted,
                ),
              ),
              filled: true,
              fillColor: AppColors.panelSoft,
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.cyanAccent, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 26),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: login,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cyanAccentDark,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(AppStrings.t('sign_in'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 9),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified_user_outlined, color: AppColors.textMuted, size: 14),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  AppStrings.t('system_title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 10, height: 1.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1B2B),
      body: Stack(
        children: [
          Positioned(
            top: -130,
            right: -100,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cyanAccent.withOpacity(0.08), width: 2),
              ),
            ),
          ),
          Positioned(
            bottom: -180,
            left: -110,
            child: Container(
              width: 430,
              height: 430,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.05), width: 2),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1050),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 760;
                    return Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(27),
                        border: Border.all(color: Colors.white.withOpacity(0.4)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 42,
                            offset: const Offset(0, 22),
                          ),
                        ],
                      ),
                      child: wide
                          ? SizedBox(
                              height: 570,
                              child: Row(
                                children: [
                                  Expanded(flex: 5, child: _buildBrandPanel()),
                                  Expanded(flex: 4, child: _buildLoginForm()),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                SizedBox(height: 220, child: _buildBrandPanel()),
                                _buildLoginForm(),
                              ],
                            ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}