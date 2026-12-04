import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eri/core/money.dart';
import 'package:eri/data/db.dart';
import 'package:eri/features/account_screen.dart';
import 'package:eri/features/widgets.dart';
import 'package:eri/matching/expenses.dart';
import 'package:eri/parsing/bank_alert.dart' show banks;
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/kit.dart';
import 'package:eri/theme/micro.dart';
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
        const SheetHeader('Settings'),
        const SizedBox(height: 16),
        const AccountCard(),
        const SizedBox(height: 12),
        const BankAppsCard(),
        const SizedBox(height: 12),
        const KeepRunningCard(),
        const SizedBox(height: 12),
        EriCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SquishSwitchTile(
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
            EriChip(
              label: c.label,
              selected: c == current,
              onTap: () {
                ref.read(salesProvider).setExpenseCategory(e.id, c);
                Navigator.pop(context);
              },
            ),
        ],
      ),
      const SizedBox(height: 24),
      const EriDivider(),
      const SizedBox(height: 12),
      const Text(
        'Not your money, or counted twice? Delete it and it leaves your alerts and your books.',
        style: TextStyle(color: EriColors.mutedForeground, height: 1.4),
      ),
      const SizedBox(height: 4),
      Align(
        alignment: Alignment.centerLeft,
        child: EriButton(
          label: 'Delete this debit',
          kind: EriButtonKind.danger,
          small: true,
          onPressed: () async {
            final sales = ref.read(salesProvider);
            final gone = await sales.deleteDebit(e.id);
            if (!context.mounted) return;
            if (gone != null) {
              showEriToast(
                context,
                'Deleted ${naira(e.amountKobo)} to ${e.counterparty ?? 'someone'}.',
                onUndo: () => sales.restoreDebit(gone),
              );
            }
            Navigator.pop(context);
          },
        ),
      ),
    ],
  );
}

/// A credit Eri already placed (a sale, an order, "not a sale"): change what it was, or delete it.
class CreditSheet extends ConsumerWidget {
  const CreditSheet(this.e, {super.key, this.status});
  final BankEvent e;
  final String? status;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('${naira(e.amountKobo)} from ${e.counterparty ?? 'someone'}', style: display(20)),
      if (status != null) ...[
        const SizedBox(height: 4),
        Text(status!, style: const TextStyle(color: EriColors.mutedForeground)),
      ],
      const SizedBox(height: 20),
      EriButton(
        label: 'Change what this was',
        kind: EriButtonKind.secondary,
        expand: true,
        onPressed: () {
          ref.read(salesProvider).undo(e.id);
          Navigator.pop(context);
        },
      ),
      const SizedBox(height: 8),
      const Text(
        'It goes back to “Needs you”. If it was logged as a sale, the stock goes back too.',
        style: TextStyle(color: EriColors.mutedForeground, height: 1.4),
      ),
      const SizedBox(height: 24),
      const EriDivider(),
      const SizedBox(height: 12),
      const Text(
        'A test transfer, your own money, or counted twice? Delete it and it leaves your alerts and your books.',
        style: TextStyle(color: EriColors.mutedForeground, height: 1.4),
      ),
      const SizedBox(height: 4),
      Align(
        alignment: Alignment.centerLeft,
        child: EriButton(
          label: 'Delete this credit',
          kind: EriButtonKind.danger,
          small: true,
          onPressed: () async {
            await deleteCredit(context, ref, e);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ),
    ],
  );
}

/// Deletes a credit (taking back its sale first) and offers Undo. Used by the "Needs you" card and [CreditSheet].
Future<void> deleteCredit(BuildContext context, WidgetRef ref, BankEvent e) async {
  final sales = ref.read(salesProvider);
  final gone = await sales.deleteCredit(e.id);
  if (gone == null || !context.mounted) return;
  showEriToast(
    context,
    'Deleted ${naira(e.amountKobo)} from ${e.counterparty ?? 'someone'}.',
    onUndo: () => sales.restoreCredit(gone),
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
  Widget build(BuildContext context, WidgetRef ref) => EriButton(
    label: 'Warn other vendors',
    icon: Icons.campaign_outlined,
    kind: EriButtonKind.secondary,
    small: true,
    onPressed: () async {
      String msg;
      try {
        await (await ref.read(canaryProvider.future)).report(sender: sender, imageHash: imageHash);
        ref.invalidate(canaryFlagsProvider);
        msg = 'Other Eri vendors will be warned. Only a fingerprint was shared, no names or pictures.';
      } catch (_) {
        msg = 'Couldn’t reach the network. Try again when you’re online.';
      }
      if (context.mounted) showEriToast(context, msg);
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
                  return SquishSwitchTile(
                    key: ValueKey('bank-${b.name}'),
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

/// "Keep Eri running": battery savers (Tecno, Infinix, Xiaomi…) stop background apps, and a stopped listener means
/// alerts stop logging. One tap asks Android to leave Eri alone; the brand tip covers the makers' own extra switch,
/// which no app can check, so it's always shown.
class KeepRunningCard extends ConsumerWidget {
  const KeepRunningCard({super.key});

  static String tipFor(String maker) => switch (maker) {
    'TECNO' || 'INFINIX' || 'ITEL' =>
      'On Tecno, Infinix and itel phones, also open Phone Master (or Settings → Apps → Eri) and turn on '
          'auto-start and background activity for Eri.',
    'XIAOMI' ||
    'REDMI' ||
    'POCO' => 'On Xiaomi phones, also open App info → turn on Autostart, and set Battery saver to “No restrictions”.',
    'SAMSUNG' => 'On Samsung phones, also open App info → Battery → choose “Unrestricted”.',
    'OPPO' ||
    'REALME' ||
    'VIVO' ||
    'ONEPLUS' => 'On this phone, also open App info → Battery and allow background activity and auto-launch.',
    _ => 'If alerts stop while your phone is locked, open App info → Battery and allow background use.',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ok = ref.watch(batteryOkProvider).value;
    final maker = ref.watch(manufacturerProvider).value ?? '';
    final v = Theme.of(context).extension<EriVerdicts>()!;
    return EriCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Keep Eri running', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
            'Phones save battery by stopping apps in the background. If Android stops Eri, payments that land '
            'while your phone is locked won’t be logged.',
            style: TextStyle(color: EriColors.mutedForeground, height: 1.4, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (ok == true)
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: v.landed, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Android will leave Eri running',
                    style: TextStyle(fontWeight: FontWeight.w600, color: v.landed),
                  ),
                ),
              ],
            )
          else
            EriButton(
              key: const ValueKey('battery-ask'),
              label: 'Let Eri run in the background',
              icon: Icons.battery_charging_full_rounded,
              expand: true,
              onPressed: kIsWeb ? null : () => ref.read(bridgeProvider).askBatteryUnrestricted(),
            ),
          const SizedBox(height: 12),
          Text(tipFor(maker), style: const TextStyle(fontSize: 13, height: 1.4)),
          const SizedBox(height: 8),
          EriButton(
            label: 'Open Eri’s App info',
            icon: Icons.open_in_new_rounded,
            kind: EriButtonKind.secondary,
            small: true,
            onPressed: kIsWeb ? null : () => ref.read(bridgeProvider).openAppSettings(),
          ),
        ],
      ),
    );
  }
}
