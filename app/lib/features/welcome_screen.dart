import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eri/features/sheets.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/kit.dart';
import 'package:eri/theme/logo.dart';
import 'package:eri/theme/bits.dart';
import 'package:eri/theme/motion.dart';

/// First run: what Eri is, what it reads, WHICH BANK APPS the vendor uses (nothing is read until they pick), keeping
/// Eri running past battery savers, then Android's Notification access. When they come back with access on and a bank picked, it moves on.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const _points = [
    (
      Icons.account_balance_outlined,
      'Reads only the bank apps you pick',
      'GTBank, OPay, Moniepoint, Kuda, PalmPay and more. No SMS, no WhatsApp, no other app.',
    ),
    (
      Icons.phone_android_outlined,
      'The full alert stays on this phone',
      'Eri keeps the amount, sender and the buyer’s description. The alert text itself is deleted after 7 days.',
    ),
    (Icons.lock_outline, 'No bank login, ever', 'Eri never asks for your bank password or PIN.'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(bankAppsProvider).value ?? const <String>{};
    final granted = ref.watch(permissionProvider).value ?? false;
    // coming back from Android's settings with access on → straight to the dashboard (once a bank is picked)
    ref.listen(permissionProvider, (_, next) {
      if (next.value == true && picked.isNotEmpty) context.go('/');
    });

    final muted = Theme.of(context).textTheme.bodyLarge?.copyWith(color: EriColors.mutedForeground, height: 1.45);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            const Align(alignment: Alignment.centerLeft, child: EriWordmark(height: 26)),
            const SizedBox(height: 28),
            // first run only: four short steps (React Bits Stepper), the connector fills as the vendor goes
            EnterOnce(
              rise: 12,
              child: EriStepper(
                onSkip: () => context.go('/'),
                steps: [
                  EriStep(
                    title: 'Proof, not screenshots.',
                    body: Text(
                      'Eri logs every real payment the moment your bank alert lands, with what the buyer wrote on '
                      'the transfer, and checks “I’ve paid” screenshots against the money that actually came.',
                      style: muted,
                    ),
                  ),
                  EriStep(
                    title: 'What Eri reads, and what it never does',
                    body: Container(
                      decoration: BoxDecoration(
                        color: EriColors.card,
                        borderRadius: BorderRadius.circular(EriRadius.lg),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          for (final (icon, title, body) in _points)
                            EriRow(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: EriColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(icon, size: 20, color: EriColors.primary),
                              ),
                              title: Text(title),
                              subtitle: Text(body),
                            ),
                        ],
                      ),
                    ),
                  ),
                  EriStep(
                    title: 'Which bank apps do you use?',
                    // nothing is read until at least one is ticked; Settings can change it later
                    canContinue: picked.isNotEmpty,
                    body: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Tick every bank app you get paid into. You can change this later in Settings.',
                          style: muted,
                        ),
                        const SizedBox(height: 14),
                        const BankAppsCard(),
                      ],
                    ),
                  ),
                  EriStep(
                    title: 'Keep Eri running',
                    body: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('So payments still log while your phone is locked.', style: muted),
                        const SizedBox(height: 14),
                        const KeepRunningCard(),
                      ],
                    ),
                  ),
                  EriStep(
                    title: 'Turn on bank alerts',
                    body: granted
                        ? Text('Bank alerts are already on. You’re ready.', style: muted)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Android will ask you to turn on “Eri bank alerts”. You can turn it off any time, '
                                'and Eri never asks for your bank login.',
                                style: muted,
                              ),
                              const SizedBox(height: 12),
                              // Android 13+ blocks this for apps installed from a browser until the owner allows it
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(
                                      text: 'Android says “App was denied access” or “Restricted setting”? ',
                                      style: TextStyle(fontWeight: FontWeight.w600, color: EriColors.foreground),
                                    ),
                                    const TextSpan(
                                      text:
                                          'It does that for apps downloaded from a browser. Open Eri’s App info, tap ⋮ '
                                          '(top right) → “Allow restricted settings”, then come back and try again.',
                                    ),
                                  ],
                                ),
                                style: muted?.copyWith(fontSize: 14),
                              ),
                              EriButton(
                                label: 'Open Eri’s App info',
                                kind: EriButtonKind.ghost,
                                small: true,
                                onPressed: () => ref.read(bridgeProvider).openAppSettings(),
                              ),
                            ],
                          ),
                  ),
                ],
                finish: granted
                    ? EriButton(label: 'Start using Eri', expand: true, onPressed: () => context.go('/'))
                    : EriButton(
                        label: 'Allow notification access',
                        expand: true,
                        onPressed: () => ref.read(bridgeProvider).openPermissionSettings(),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
