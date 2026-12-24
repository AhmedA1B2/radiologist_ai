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
        //
        var response = await _crud.postRequest(linkLogIn, {
          "user_name": username,
          "pass": passwordController.text,
        });
        //

        if (response['status'] == "success") {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil("main_dashboard", (route) => false);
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


  @override
  Widget build(BuildContext context) {
    final textAlign = AppStrings.isArabic ? TextAlign.right : TextAlign.left;

    return Directionality(
      textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F5F9),
        body: Stack(
          children: [
            Positioned(
              top: -115,
              right: -90,
              child: Container(
                width: 330,
                height: 330,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF3F4).withOpacity(0.7),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -150,
              left: -90,
              child: Container(
                width: 390,
                height: 390,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1EAF3).withOpacity(0.8),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;

                  final brandPanel = Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [Color(0xFF143A54), Color(0xFF0A2037)],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0C2940).withOpacity(0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppColors.cyanAccent.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(21),
                                border: Border.all(
                                  color: AppColors.cyanAccent.withOpacity(0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.biotech_rounded,
                                color: Color(0xFF51DCE9),
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 27),
                            const Text(
                              'RADIOLOGIST AI',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              AppStrings.t('system_title'),
                              textAlign: textAlign,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                height: 1.55,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 15),
                            Text(
                              AppStrings.t('about_hero_subtitle'),
                              textAlign: textAlign,
                              style: const TextStyle(
                                color: Color(0xFFB9CBD9),
                                fontSize: 13,
                                height: 1.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        Wrap(
                          spacing: 9,
                          runSpacing: 9,
                          children: [
                            _LoginFeatureChip(
                              icon: Icons.image_search_outlined,
                              label: AppStrings.t('about_upload_title'),
                            ),
                            _LoginFeatureChip(
                              icon: Icons.analytics_outlined,
                              label: AppStrings.t('about_results_title'),
                            ),
                            _LoginFeatureChip(
                              icon: Icons.picture_as_pdf_outlined,
                              label: AppStrings.t('about_pdf_title'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  final formPanel = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 34,
                      vertical: 38,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0xFFE4ECF2)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF102A43).withOpacity(0.07),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppStrings.t('welcome_back'),
                          textAlign: textAlign,
                          style: const TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF17324A),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          AppStrings.t('login_subtitle'),
                          textAlign: textAlign,
                          style: TextStyle(
                            color: Colors.blueGrey.shade500,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 32),
                        _LoginFieldLabel(text: AppStrings.t('username')),
                        const SizedBox(height: 9),
                        TextField(
                          controller: usernameController,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            color: Color(0xFF17324A),
                            fontSize: 14,
                          ),
                          decoration: _loginInputDecoration(
                            hint: AppStrings.t('username_hint'),
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _LoginFieldLabel(text: AppStrings.t('password')),
                        const SizedBox(height: 9),
                        TextField(
                          controller: passwordController,
                          obscureText: obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => login(),
                          style: const TextStyle(
                            color: Color(0xFF17324A),
                            fontSize: 14,
                          ),
                          decoration: _loginInputDecoration(
                            hint: AppStrings.t('password_hint'),
                            icon: Icons.lock_outline_rounded,
                          ).copyWith(
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  obscurePassword = !obscurePassword;
                                });
                              },
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFF8CA0B1),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF087F91),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            icon: const Icon(Icons.login_rounded, size: 20),
                            label: Text(
                              AppStrings.t('sign_in'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              color: Colors.blueGrey.shade300,
                              size: 16,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                AppStrings.t('research_tag'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blueGrey.shade400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1050),
                        child: wide
                            ? IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(flex: 5, child: brandPanel),
                                    const SizedBox(width: 22),
                                    Expanded(flex: 6, child: formPanel),
                                  ],
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  brandPanel,
                                  const SizedBox(height: 18),
                                  formPanel,
                                ],
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _loginInputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9BAEBC), fontSize: 13),
      prefixIcon: Icon(icon, color: const Color(0xFF0A8091), size: 21),
      filled: true,
      fillColor: const Color(0xFFF5F8FA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE3EBF1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE3EBF1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.cyanAccentDark, width: 1.5),
      ),
    );
  }
}

class _LoginFieldLabel extends StatelessWidget {
  const _LoginFieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.start,
      style: const TextStyle(
        color: Color(0xFF26435A),
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
  }
}

class _LoginFeatureChip extends StatelessWidget {
  const _LoginFeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF54D7E6)),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFE1EBF2),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
