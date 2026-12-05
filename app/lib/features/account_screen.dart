import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eri/account/auth.dart';
import 'package:eri/account/snapshot.dart';
import 'package:eri/core/time.dart';
import 'package:eri/features/widgets.dart';
import 'package:eri/providers.dart';
import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/kit.dart';
import 'package:eri/theme/logo.dart';
import 'package:eri/theme/micro.dart';
import 'package:eri/theme/motion.dart';

/// Sign in with email + password, or create an account. Everyone signs in first, so their books are backed up and
/// come back on a new phone (lib/account/cloud_backup.dart).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController(), shop = TextEditingController();
  bool creating = true; // new phones are mostly new vendors
  bool busy = false;
  bool showPassword = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    shop.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    final auth = ref.read(authProvider);
    try {
      if (creating) {
        await auth.signUp(email: email.text, password: password.text, shopName: shop.text);
      } else {
        await auth.signIn(email: email.text, password: password.text);
      }
      ref.invalidate(accountProvider);
      if (!mounted) return;
      await afterSignIn(context, ref);
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Forgot password: a code by email, a new password, and the vendor is signed in.
  Future<void> _forgot() async {
    final signedIn = await showEriSheet<bool>(context, (_) => ResetPasswordSheet(email: email.text));
    if (signedIn != true || !mounted) return;
    ref.invalidate(accountProvider);
    setState(() => busy = true);
    try {
      await afterSignIn(context, ref);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyLarge?.copyWith(color: EriColors.mutedForeground, height: 1.45);
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              const Align(alignment: Alignment.centerLeft, child: EriWordmark(height: 26)),
              const SizedBox(height: 28),
              Swap(
                child: Text(
                  creating ? 'Create your Eri account' : 'Welcome back',
                  key: ValueKey(creating),
                  style: display(28),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                creating
                    ? 'Your books are backed up to your account, so a new or lost phone never means lost sales.'
                    : 'Sign in and your products, sales and books come back to this phone.',
                style: muted,
              ),
              const SizedBox(height: 24),
              if (creating) ...[
                TextFormField(
                  controller: shop,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: field('Shop name', hint: 'Adaeze Stores'),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'What’s your shop called?' : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                decoration: field('Email', hint: 'you@yourstore.com'),
                validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter your email',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: password,
                obscureText: !showPassword,
                autofillHints: [creating ? AutofillHints.newPassword : AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => busy ? null : _submit(),
                decoration: field('Password').copyWith(
                  helperText: creating ? 'At least 8 characters' : null,
                  suffixIcon: GestureDetector(
                    onTap: () => setState(() => showPassword = !showPassword),
                    child: Semantics(
                      button: true,
                      label: showPassword ? 'Hide password' : 'Show password',
                      child: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                ),
                validator: (v) => (v ?? '').length < 8 ? 'At least 8 characters' : null,
              ),
              if (!creating)
                Align(
                  alignment: Alignment.centerRight,
                  child: EriButton(
                    label: 'Forgot password?',
                    kind: EriButtonKind.ghost,
                    small: true,
                    onPressed: busy ? null : _forgot,
                  ),
                ),
              if (error != null) ...[
                const SizedBox(height: 14),
                EnterOnce(
                  key: ValueKey(error),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).extension<EriVerdicts>()!.notReceived,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              EriButton(
                label: busy ? 'One moment…' : (creating ? 'Create account' : 'Sign in'),
                expand: true,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: 8),
              Center(
                child: EriButton(
                  label: creating ? 'I already have an account' : 'I’m new: create an account',
                  kind: EriButtonKind.ghost,
                  small: true,
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          creating = !creating;
                          error = null;
                        }),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'What’s backed up: your products, stock, orders, sales, expenses and the amount, sender and '
                'description of each bank alert. Never the full alert text, your bank login or your chats.',
                style: TextStyle(color: EriColors.mutedForeground, fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Forgot password, in two steps on one sheet: email → "Send code"; then the 6-digit code from the email and a new
/// password → signed in. Pops `true` once signed in.
class ResetPasswordSheet extends ConsumerStatefulWidget {
  const ResetPasswordSheet({super.key, this.email = ''});
  final String email;

  @override
  ConsumerState<ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends ConsumerState<ResetPasswordSheet> {
  final _form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.email.trim());
  final code = TextEditingController(), password = TextEditingController();
  bool sent = false, busy = false, showPassword = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await f();
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _send() => _run(() async {
    await ref.read(authProvider).sendResetCode(email.text);
    if (mounted) setState(() => sent = true);
  });

  Future<void> _reset() => _run(() async {
    await ref.read(authProvider).resetPassword(email: email.text, code: code.text, newPassword: password.text);
    if (mounted) Navigator.pop(context, true);
  });

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: EriColors.mutedForeground, height: 1.4);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(sent ? 'Check your email' : 'Reset your password', style: display(22)),
          const SizedBox(height: 6),
          Text(
            sent
                ? 'If ${email.text.trim()} has an Eri account, a 6-digit code is on its way from Neon Auth. '
                      'It can take a minute (check spam too), and it works for 5 minutes.'
                : 'Enter the email you signed up with. We’ll send you a code to set a new password.',
            style: muted,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: email,
            enabled: !sent && !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: field('Email', hint: 'you@yourstore.com'),
            validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter your email',
          ),
          if (sent) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              textInputAction: TextInputAction.next,
              decoration: field('Code from the email', hint: '123456'),
              validator: (v) => RegExp(r'^\d{4,8}$').hasMatch((v ?? '').trim()) ? null : 'Enter the code',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: password,
              obscureText: !showPassword,
              autofillHints: const [AutofillHints.newPassword],
              onFieldSubmitted: (_) => busy ? null : _reset(),
              decoration: field('New password').copyWith(
                helperText: 'At least 8 characters',
                suffixIcon: GestureDetector(
                  onTap: () => setState(() => showPassword = !showPassword),
                  child: Semantics(
                    button: true,
                    label: showPassword ? 'Hide password' : 'Show password',
                    child: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  ),
                ),
              ),
              validator: (v) => (v ?? '').length < 8 ? 'At least 8 characters' : null,
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: TextStyle(
                color: Theme.of(context).extension<EriVerdicts>()!.notReceived,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          EriButton(
            label: busy ? 'One moment…' : (sent ? 'Set new password' : 'Send code'),
            expand: true,
            onPressed: busy ? null : (sent ? _reset : _send),
          ),
          if (sent)
            Center(
              child: EriButton(
                label: 'Send a new code',
                kind: EriButtonKind.ghost,
                small: true,
                onPressed: busy
                    ? null
                    : () {
                        code.clear();
                        _send();
                      },
              ),
            ),
        ],
      ),
    );
  }
}

/// After signing in: bring the account's books to this phone, or this phone's books to the account, then carry on
/// to onboarding (or Today if it's already set up).
Future<void> afterSignIn(BuildContext context, WidgetRef ref) async {
  final backup = ref.read(cloudBackupProvider);
  final db = ref.read(dbProvider);
  // not matched up yet: no automatic backup may replace the account's books until this finishes
  await backup.markSynced(false);
  try {
    final remote = await backup.fetch();
    final local = await hasBooks(db);
    if (remote != null && !local) {
      await backup.restore(remote);
    } else if (remote != null && local) {
      if (!context.mounted) return;
      final useBackup = await showEriConfirm(
        context,
        title: 'Restore your backup?',
        body:
            'Your account has a backup from ${dayLabel(remote.updatedAt)}. This phone already has books too. '
            'Restoring replaces what’s on this phone with the backup.',
        confirm: 'Restore backup',
        cancel: 'Keep this phone’s',
      );
      useBackup ? await backup.restore(remote) : await backup.upload();
    } else if (local) {
      await backup.upload();
    }
    await backup.markSynced(true);
  } on AuthException catch (e) {
    if (context.mounted) showEriToast(context, '${e.message} Eri will try again later.');
  } catch (_) {
    if (context.mounted) showEriToast(context, 'Couldn’t reach your backup. Eri will try again later.');
  }
  ref.invalidate(backupAtProvider);
  if (!context.mounted) return;
  final granted = await ref.read(bridgeProvider).isPermissionGranted();
  final banks = await ref.read(bridgeProvider).bankApps();
  if (context.mounted) context.go(granted && banks.isNotEmpty ? '/' : '/welcome');
}

/// "8 Dec, 2:14 PM" / "today, 2:14 PM".
String dayLabel(DateTime t) {
  final now = DateTime.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${today ? 'today' : '${t.day} ${months[t.month - 1]}'}, ${clock(t)}';
}

/// Settings: who's signed in, when the books were last backed up, back up now, sign out.
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({super.key});

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool busy = false;

  Future<void> _backUp() async {
    setState(() => busy = true);
    try {
      await ref.read(cloudBackupProvider).upload();
      await ref.read(cloudBackupProvider).markSynced(true); // the vendor chose this phone's books
      ref.invalidate(backupAtProvider);
      if (mounted) showEriToast(context, 'Backed up. Your books are safe in your account.');
    } on AuthException catch (e) {
      if (mounted) showEriToast(context, e.message);
    } catch (_) {
      if (mounted) showEriToast(context, 'Couldn’t back up. Check your data connection.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await showEriConfirm(
      context,
      title: 'Sign out?',
      body:
          'Eri backs up your books first, then clears them from this phone. Sign in again (here or on a new '
          'phone) to get everything back.',
      confirm: 'Back up and sign out',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    try {
      await ref.read(cloudBackupProvider).upload(); // never sign out with unsaved books
      await importSnapshot(ref.read(dbProvider), const {'version': snapshotVersion}); // clear this phone
      await ref.read(authProvider).signOut();
      ref.invalidate(accountProvider);
      if (mounted) context.go('/signin');
    } on AuthException catch (e) {
      if (mounted) showEriToast(context, '${e.message} You’re still signed in.');
    } catch (_) {
      if (mounted) showEriToast(context, 'Couldn’t back up, so you’re still signed in. Try again with data on.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final at = ref.watch(backupAtProvider).value;
    final v = Theme.of(context).extension<EriVerdicts>()!;
    if (account == null) return const SizedBox.shrink();
    return EriCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.shopName.isEmpty ? 'Your account' : account.shopName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 2),
          Text(account.email, style: const TextStyle(color: EriColors.mutedForeground, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                at == null ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                size: 20,
                color: at == null ? EriColors.mutedForeground : v.landed,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  at == null ? 'Not backed up yet' : 'Backed up ${dayLabel(at)}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: at == null ? null : v.landed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              EriButton(
                label: busy ? 'Backing up…' : 'Back up now',
                icon: Icons.cloud_upload_outlined,
                kind: EriButtonKind.secondary,
                small: true,
                onPressed: busy ? null : _backUp,
              ),
              EriButton(label: 'Sign out', kind: EriButtonKind.ghost, small: true, onPressed: busy ? null : _signOut),
            ],
          ),
        ],
      ),
    );
  }
}
