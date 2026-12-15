import 'dart:async';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/user_db/user_database.dart';
import '../../core/services/monetization/entitlement_service.dart';
import '../../core/services/sync/cloud_sync_service.dart';
import '../../core_imports.dart';
import '../quran/presentation/quran_providers.dart';

final cloudSyncServiceProvider = Provider<CloudSyncService>((Ref ref) {
  return CloudSyncService(userDao: ref.watch(userDatabaseProvider).userDao);
});

final pendingOutboxCountProvider = StreamProvider<int>((Ref ref) {
  return ref.watch(userDatabaseProvider).userDao.watchPendingOutboxCount();
});

/// Local-first privacy transparency, optional encrypted Cloud Sync & reset.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _encryptSensitive = true;
  bool _syncing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;
    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final outboxCount =
        ref.watch(pendingOutboxCountProvider).asData?.value ?? 0;
    final syncService = ref.watch(cloudSyncServiceProvider);
    final user = syncService.currentUser;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyScreenTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(20),
        children: <Widget>[
          CalmCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.lock_outline_rounded, color: tokens.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.privacyStatusOffline,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.onboardingPrivacyBody,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Opt-In Encrypted Cloud Backup Card
          CalmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.cloud_done_outlined, color: tokens.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.privacyCloudSyncTitle,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    Switch(
                      value: prefs?.cloudSyncEnabled ?? false,
                      onChanged: (bool enabled) =>
                          unawaited(_toggleCloudSync(enabled)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  user != null
                      ? l10n.syncSignedInAs(user.email ?? user.uid)
                      : l10n.onboardingPrivacyPointOffline,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.syncPendingCount(outboxCount),
                  style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.syncEncryptLabel),
                  subtitle: Text(
                    l10n.syncEncryptSubtitle,
                    style: textTheme.bodySmall,
                  ),
                  value: _encryptSensitive,
                  onChanged: (bool v) => setState(() => _encryptSensitive = v),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (user == null)
                      FilledButton.tonal(
                        onPressed: () => unawaited(_showSignInDialog(context)),
                        child: Text(l10n.syncSignInButton),
                      )
                    else ...<Widget>[
                      FilledButton(
                        onPressed:
                            _syncing ? null : () => unawaited(_runSyncNow()),
                        child: _syncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.syncNowButton),
                      ),
                      OutlinedButton(
                        onPressed: () => unawaited(_signOut()),
                        child: Text(l10n.syncSignOutButton),
                      ),
                    ],
                    OutlinedButton(
                      onPressed: () => unawaited(_copyBackupKey(context)),
                      child: Text(l10n.syncBackupKeyCopy),
                    ),
                    OutlinedButton(
                      onPressed: () => unawaited(_showImportKeyDialog(context)),
                      child: Text(l10n.syncBackupKeyImport),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Reset Local Worship Data
          CalmCard(
            borderColor: tokens.error.withValues(alpha: 0.45),
            onTap: () => unawaited(_confirmReset(context)),
            child: Row(
              children: <Widget>[
                Icon(Icons.delete_outline_rounded, color: tokens.error),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.privacyResetTitle,
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.error,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.privacyResetSubtitle,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleCloudSync(bool enabled) async {
    await ref.read(userDatabaseProvider).userDao.updatePreferences(
          UserPreferencesCompanion(cloudSyncEnabled: Value<bool>(enabled)),
        );
  }

  Future<void> _runSyncNow() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _syncing = true);
    final res = await ref
        .read(cloudSyncServiceProvider)
        .syncNow(encryptSensitive: _encryptSensitive);
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.error ?? l10n.syncSuccessNotice(res.pushed, res.pulled),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await ref.read(cloudSyncServiceProvider).signOut();
    await ref.read(plusEntitlementProvider.notifier).syncUserIdentity(null);
    if (mounted) setState(() {});
  }

  Future<void> _copyBackupKey(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final key = await ref.read(cloudSyncServiceProvider).exportEncryptionKey();
    await Clipboard.setData(ClipboardData(text: key));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.syncBackupKeyCopied)),
    );
  }

  Future<void> _showImportKeyDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.syncBackupKeyTitle),
          content: TextField(controller: ctrl),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.syncBackupKeyImport),
            ),
          ],
        );
      },
    );
    final keyText = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && keyText.isNotEmpty) {
      try {
        await ref.read(cloudSyncServiceProvider).importEncryptionKey(keyText);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    }
  }

  Future<void> _showSignInDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var createMode = false;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            return AlertDialog(
              title: Text(l10n.syncSignInTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: l10n.syncEmailLabel),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration:
                        InputDecoration(labelText: l10n.syncPasswordLabel),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.syncCreateAccount),
                    value: createMode,
                    onChanged: (bool? v) =>
                        setLocal(() => createMode = v ?? false),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.cancelAction),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(
                    createMode ? l10n.syncSignUpButton : l10n.syncSignInButton,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    final email = emailCtrl.text.trim();
    final pass = passCtrl.text;
    emailCtrl.dispose();
    passCtrl.dispose();

    if (submitted == true && email.isNotEmpty && pass.isNotEmpty) {
      final err = await ref.read(cloudSyncServiceProvider).signInWithEmail(
            email: email,
            password: pass,
            createAccount: createMode,
          );
      if (!mounted) return;
      if (err == null) {
        await _toggleCloudSync(true);
        final uid = ref.read(cloudSyncServiceProvider).currentUser?.uid;
        await ref.read(plusEntitlementProvider.notifier).syncUserIdentity(uid);
        if (mounted) setState(() {});
      } else {
        ScaffoldMessenger.of(this.context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.privacyResetConfirmTitle),
          content: Text(l10n.privacyResetConfirmBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: tokens.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.privacyResetConfirmAction),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    await ref.read(userDatabaseProvider).userDao.resetAllPrivateData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.privacyResetDone)),
    );
  }
}
