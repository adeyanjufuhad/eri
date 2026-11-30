import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eri/core/money.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/widgets.dart';
import 'package:eri/matching/expenses.dart';
import 'package:eri/parsing/bank_alert.dart' show banks;
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/motion.dart';

/// Settings: which bank apps Eri reads (nothing else on the phone is read), and the Canary switch.
class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canaryOn = ref.watch(canaryOnProvider).value ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Settings', style: display(22)),
        const SizedBox(height: 16),
        const BankAppsCard(),
        const SizedBox(height: 12),
        EriCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: canaryOn,
                  onChanged: (v) async {
                    await ref.read(dbProvider).setSetting('canary', v ? 'on' : 'off');
                    ref.invalidate(canaryOnProvider);
                  },
                  title: const Text('Scam warnings from other vendors', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Canary network'),
                ),
                const Text(
                  'Eri checks a one-way fingerprint of a sender’s name or a receipt against fakes other Eri vendors '
                  'caught. Only the fingerprint is sent: never names, numbers, pictures or messages. You choose when '
                  'to warn others.',
                  style: TextStyle(color: EriColors.mutedForeground, height: 1.4, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Change what a debit was (and Eri remembers it for that recipient).
class ExpenseSheet extends ConsumerWidget {
  const ExpenseSheet(this.e, this.current, {super.key});
  final BankEvent e;
  final ExpenseCategory current;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('${naira(e.amountKobo)} to ${e.counterparty ?? 'someone'}', style: display(20)),
      const SizedBox(height: 4),
      const Text('What was this? Eri will remember for next time.', style: TextStyle(color: EriColors.mutedForeground)),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in ExpenseCategory.values)
            PressScale(
              child: ChoiceChip(
                label: Text(c.label),
                selected: c == current,
                shape: const StadiumBorder(),
                onSelected: (_) {
                  ref.read(salesProvider).setExpenseCategory(e.id, c);
                  Navigator.pop(context);
                },
              ),
            ),
        ],
      ),
    ],
  );
}

/// "⚠ Flagged by 3 Eri vendors in the last 30 days" — from the Canary network (hashes only). Shows nothing
/// when the count is 0, the switch is off, or there's no network.
class CanaryNote extends ConsumerWidget {
  const CanaryNote({super.key, this.sender, this.imageHash});
  final String? sender;
  final String? imageHash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(canaryFlagsProvider((sender: sender, imageHash: imageHash))).value ?? 0;
    if (n == 0) return const SizedBox.shrink();
    final v = Theme.of(context).extension<EriVerdicts>()!;
    return EnterOnce(
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Pill(
          'Flagged by $n Eri ${n == 1 ? 'vendor' : 'vendors'} in the last 30 days',
          color: v.notReceived.withValues(alpha: 0.1),
          textColor: v.notReceived,
        ),
      ),
    );
  }
}

/// Deliberate, one tap: sends only hashes (sender name, screenshot) so other vendors get warned.
class WarnVendorsButton extends ConsumerWidget {
  const WarnVendorsButton({super.key, this.sender, this.imageHash});
  final String? sender;
  final String? imageHash;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    icon: const Icon(Icons.campaign_outlined, size: 18),
    label: const Text('Warn other vendors'),
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      String msg;
      try {
        await (await ref.read(canaryProvider.future)).report(sender: sender, imageHash: imageHash);
        ref.invalidate(canaryFlagsProvider);
        msg = 'Other Eri vendors will be warned. Only a fingerprint was shared, no names or pictures.';
      } catch (_) {
        msg = 'Couldn’t reach the network. Try again when you’re online.';
      }
      messenger.showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
    },
  );
}

/// "Bank apps Eri reads": one switch per bank. Eri reads alerts only from the apps ticked here; chat apps, SMS and
/// everything else are never read. Banks whose app isn't on this phone are shown but can't be ticked.
class BankAppsCard extends ConsumerWidget {
  const BankAppsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(bankAppsProvider).value ?? const <String>{};
    final installed = ref.watch(installedBankAppsProvider).value;
    return EriCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
      // the switches' ripples paint on the nearest Material; the card's own background would hide them
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bank apps Eri reads', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Text(
                'Eri logs money only from the alerts these apps show on this phone. Nothing else is read: '
                'not WhatsApp, not SMS, not any other app. Alerts stay on the phone.',
                style: TextStyle(color: EriColors.mutedForeground, height: 1.4, fontSize: 13),
              ),
            ),
            const SizedBox(height: 4),
            for (final b in banks)
              Builder(
                builder: (context) {
                  final onPhone = installed == null || b.packages.any(installed.contains);
                  final on = b.packages.any(picked.contains);
                  return SwitchListTile(
                    key: ValueKey('bank-${b.name}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: on,
                    onChanged: kIsWeb || !onPhone
                        ? null
                        : (v) async {
                            final next = {...picked};
                            v ? next.addAll(b.packages) : next.removeAll(b.packages);
                            await ref.read(bridgeProvider).setBankApps(next);
                            ref.invalidate(bankAppsProvider);
                          },
                    title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: onPhone ? null : const Text('Not on this phone'),
                  );
                },
              ),
            if (kIsWeb)
              const Text('Available in the Android app.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
