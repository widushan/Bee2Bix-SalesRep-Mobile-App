import 'package:flutter/material.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../widgets/bee2bix_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authController,
    required this.onBackToLanding,
  });

  final AuthController authController;
  final VoidCallback onBackToLanding;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final TextEditingController _serverUrlCtrl;

  bool _obscurePassword = true;
  bool _submitting = false;
  bool _showServerSettings = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _serverUrlCtrl = TextEditingController(text: widget.authController.baseUrl);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _serverUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await widget.authController.login(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        customBaseUrl: _showServerSettings ? _serverUrlCtrl.text.trim() : null,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not sign in. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BeeColors.surface,
      body: Stack(
        children: [
          // Top decorative Navy arc header
          Container(
            height: 235,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [BeeColors.navyDark, BeeColors.navy, BeeColors.navyLight],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
            ),
          ),
          // Soft honey orb
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: BeeColors.honey.withValues(alpha: 0.14),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row with back button & Sales Rep Login pill
                  Row(
                    children: [
                      IconButton(
                        onPressed: widget.onBackToLanding,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: BeeColors.honey,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'SALES REP LOGIN',
                          style: BeeTypography.heading(
                            size: 10.5,
                            weight: FontWeight.w800,
                            color: BeeColors.navyDark,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Welcome Headline inside navy banner
                  Text(
                    'Welcome Back',
                    style: BeeTypography.heading(
                      size: 28,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sign in with the Sales Rep email and password created by your distributor.',
                    style: BeeTypography.body(
                      size: 13,
                      color: BeeColors.lightGrey.withValues(alpha: 0.9),
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Main Login Form Card
                  BeeCard(
                    padding: const EdgeInsets.all(22),
                    borderRadius: 24,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Image.asset(
                              'assets/images/bee2bix-logo.png',
                              height: 40,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (_errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: BeeColors.roseSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: BeeColors.rose.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: BeeColors.rose,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: BeeTypography.body(
                                        size: 12.5,
                                        weight: FontWeight.w500,
                                        color: BeeColors.rose,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          Text(
                            'Sales Rep Email Address',
                            style: BeeTypography.body(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: BeeColors.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              hintText: 'salesrep@distributor.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                            ),
                            validator: (val) {
                              final v = (val ?? '').trim();
                              if (v.isEmpty) return 'Please enter your sales rep email.';
                              if (!v.contains('@')) return 'Please enter a valid email address.';
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          Text(
                            'Password',
                            style: BeeTypography.body(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: BeeColors.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _handleLogin(),
                            decoration: InputDecoration(
                              hintText: 'Enter your password',
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please enter your password.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 22),

                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _submitting ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BeeColors.navy,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _submitting
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: BeeColors.honey,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Signing in...',
                                          style: BeeTypography.heading(
                                            size: 15.5,
                                            weight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Sign In to Sales Rep Portal',
                                          style: BeeTypography.heading(
                                            size: 16,
                                            weight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.login_rounded,
                                          size: 20,
                                          color: BeeColors.honey,
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Info Box
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: BeeColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: BeeColors.lightGrey),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: BeeColors.navyLight,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Your assigned lorry deliveries, shop payment approvals, and live distributor stock sync automatically.',
                                    style: BeeTypography.body(
                                      size: 11.5,
                                      color: BeeColors.textSecondary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Collapsible API Server Config (defaults to live Render API v1)
                  Center(
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _showServerSettings = !_showServerSettings),
                      icon: Icon(
                        _showServerSettings ? Icons.expand_less_rounded : Icons.dns_outlined,
                        size: 16,
                        color: BeeColors.textMuted,
                      ),
                      label: Text(
                        _showServerSettings
                            ? 'Hide Server Settings'
                            : 'API: ${Uri.tryParse(widget.authController.baseUrl)?.host ?? 'bee2bix.onrender.com'}',
                        style: BeeTypography.body(
                          size: 11.5,
                          color: BeeColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  if (_showServerSettings)
                    BeeCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bee2Bix REST API v1 Base URL',
                            style: BeeTypography.body(
                              size: 12,
                              weight: FontWeight.w600,
                              color: BeeColors.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _serverUrlCtrl,
                            decoration: const InputDecoration(
                              hintText: SalesRepApi.defaultBaseUrl,
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                _serverUrlCtrl.text = SalesRepApi.defaultBaseUrl;
                                widget.authController
                                    .updateBaseUrl(SalesRepApi.defaultBaseUrl);
                              },
                              child: const Text('Reset to Production (Render)'),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
