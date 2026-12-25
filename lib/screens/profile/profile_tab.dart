import 'package:flutter/material.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/alert_sound.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/bee2bix_widgets.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    required this.authController,
    required this.outForDeliveryCount,
    required this.pendingPaymentsCount,
  });

  final AuthController authController;
  final int outForDeliveryCount;
  final int pendingPaymentsCount;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _updatingPw = false;

  @override
  void dispose() {
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (_currentPwCtrl.text.isEmpty || _newPwCtrl.text.length < 8) {
      showBeeSnack(context, 'Enter current password and a new password (min 8 chars).',
          isError: true);
      return;
    }
    if (_newPwCtrl.text != _confirmPwCtrl.text) {
      showBeeSnack(context, 'New passwords do not match.', isError: true);
      return;
    }

    setState(() => _updatingPw = true);
    try {
      final res = await SalesRepApi.instance.changePassword(
        currentPassword: _currentPwCtrl.text,
        password: _newPwCtrl.text,
        passwordConfirmation: _confirmPwCtrl.text,
      );
      if (!mounted) return;
      _currentPwCtrl.clear();
      _newPwCtrl.clear();
      _confirmPwCtrl.clear();
      showBeeSnack(context, asString(res['message'], 'Password updated successfully!'));
    } catch (e) {
      if (!mounted) return;
      showBeeSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _updatingPw = false);
    }
  }

  Future<void> _confirmSignOut({bool allDevices = false}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(allDevices ? 'Sign Out All Devices?' : 'Sign Out?'),
        content: Text(
          allDevices
              ? 'This will revoke your Sales Rep session on every phone and browser.'
              : 'You will need your Sales Rep email and password to sign back in.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: BeeColors.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.authController.logout(allDevices: allDevices);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        // Branded Sales Rep ID Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [BeeColors.navyDark, BeeColors.navy, BeeColors.navyLight],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: BeeColors.honey, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: BeeColors.honey,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (user?.name ?? 'SR').substring(0, (user?.name.length ?? 2) >= 2 ? 2 : 1).toUpperCase(),
                      style: BeeTypography.heading(size: 20, color: BeeColors.navyDark),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: BeeColors.honey,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'SALES REPRESENTATIVE',
                            style: BeeTypography.heading(
                              size: 9.5,
                              color: BeeColors.navyDark,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          user?.name ?? 'Sales Rep',
                          style: BeeTypography.heading(size: 19, color: Colors.white),
                        ),
                        Text(
                          user?.displayDistributor ?? 'Bee2Bix Distributor',
                          style: BeeTypography.body(size: 12.5, color: BeeColors.honeyLight),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    if (user?.salesRepIdNo != null && user!.salesRepIdNo!.trim().isNotEmpty) ...[
                      _IdRow(
                        icon: Icons.badge_outlined,
                        label: 'ID No',
                        value: user.salesRepIdNo!.trim(),
                      ),
                      const SizedBox(height: 6),
                    ],
                    _IdRow(icon: Icons.mail_outline_rounded, label: 'Email', value: user?.email ?? '-'),
                    const SizedBox(height: 6),
                    _IdRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: (user?.phone?.isNotEmpty ?? false) ? user!.phone! : 'Not provided',
                    ),
                    const SizedBox(height: 6),
                    _IdRow(
                      icon: Icons.business_rounded,
                      label: 'Distributor',
                      value: user?.displayDistributor ?? '-',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Route Status & Sound Test
        BeeCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Field Session Status', style: BeeTypography.heading(size: 14.5)),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.outForDeliveryCount} active delivery stops • ${widget.pendingPaymentsCount} pending slips',
                      style: BeeTypography.body(size: 12, color: BeeColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  BeeAlertSound.playDispatchChime(force: true);
                  showBeeSnack(context, 'Dispatch alert chime tested!');
                },
                icon: const Icon(Icons.volume_up_rounded, size: 16),
                label: const Text('Test Sound'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Change Password Card
        BeeCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Change Account Password', style: BeeTypography.heading(size: 15.5)),
              const SizedBox(height: 4),
              Text(
                'Update your login password for this Sales Rep account.',
                style: BeeTypography.body(size: 12, color: BeeColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _currentPwCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _newPwCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password (min 8 chars)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmPwCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm New Password'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _updatingPw ? null : _updatePassword,
                  child: _updatingPw
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: BeeColors.honey),
                        )
                      : const Text('Update Password'),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Sign Out Actions
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => _confirmSignOut(allDevices: false),
            style: ElevatedButton.styleFrom(
              backgroundColor: BeeColors.rose,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: const Text('Sign Out'),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _confirmSignOut(allDevices: true),
            child: Text(
              'Sign Out from All Devices',
              style: BeeTypography.body(
                size: 12.5,
                weight: FontWeight.w600,
                color: BeeColors.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IdRow extends StatelessWidget {
  const _IdRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: BeeColors.honey),
        const SizedBox(width: 8),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: BeeTypography.body(size: 11.5, color: BeeColors.lightGrey),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BeeTypography.body(size: 12, weight: FontWeight.w600, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
