import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/app_constants.dart';
import 'package:pg_manager/core/localization/app_strings.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/notifications/providers/notification_provider.dart';
import 'package:pg_manager/features/settings/providers/locale_provider.dart';
import 'package:pg_manager/features/settings/providers/region_provider.dart';
import 'package:pg_manager/features/settings/services/business_backup_service.dart';
import 'package:pg_manager/features/settings/widgets/region_picker_widgets.dart';
import 'package:pg_manager/presentation/providers/theme_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final locale = ref.watch(appLocaleProvider);
    final region = ref.watch(appRegionProvider);
    final remPrefs = ref.watch(reminderPreferencesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final firebaseStatus =
        ref.watch(firebaseBootstrapServiceProvider).statusMessage;

    return Scaffold(
      appBar: PgAppBar(title: context.tr('settings')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('country_region'),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Sets default state & city lists, dial codes, and currency across all PG locations.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: () =>
                        showCountryPickerModal(context: context, ref: ref),
                    borderRadius: AppRadius.mdAll,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: colors.softPurple,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            region.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  region.name,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Dial Code: ${region.phoneCode} • Currency: ${region.currencySymbol}',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('language_localization'),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Select from 14 languages to translate the entire app interface immediately.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: AppStrings.supportedLanguages.map((lang) {
                      final selected = locale.languageCode == lang.code;
                      final labelText = lang.code == 'en'
                          ? '${lang.flag} ${lang.nativeName}'
                          : '${lang.flag} ${lang.nativeName} (${lang.englishName})';
                      return ChoiceChip(
                        label: Text(labelText),
                        selected: selected,
                        selectedColor: colors.softPurple,
                        labelStyle: textTheme.labelMedium?.copyWith(
                          color:
                              selected ? colors.primary : colors.textSecondary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        onSelected: (_) => ref
                            .read(appLocaleProvider.notifier)
                            .setLanguageCode(lang.code),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('automated_reminders'),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Rent Due & Overdue Reminders',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Alert ${remPrefs.daysBeforeDueReminder} days before monthly due date',
                      style: textTheme.bodySmall,
                    ),
                    value: remPrefs.rentRemindersEnabled,
                    activeTrackColor: colors.primary,
                    onChanged: (val) => ref
                        .read(reminderPreferencesProvider.notifier)
                        .updatePreferences(
                          remPrefs.copyWith(rentRemindersEnabled: val),
                        ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Maintenance & Complaint Alerts',
                      style: textTheme.titleSmall,
                    ),
                    value: remPrefs.complaintAlertsEnabled,
                    activeTrackColor: colors.primary,
                    onChanged: (val) => ref
                        .read(reminderPreferencesProvider.notifier)
                        .updatePreferences(
                          remPrefs.copyWith(complaintAlertsEnabled: val),
                        ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Tenant Agreement Expiry Alerts',
                      style: textTheme.titleSmall,
                    ),
                    value: remPrefs.agreementExpiryAlertsEnabled,
                    activeTrackColor: colors.primary,
                    onChanged: (val) => ref
                        .read(reminderPreferencesProvider.notifier)
                        .updatePreferences(
                          remPrefs.copyWith(agreementExpiryAlertsEnabled: val),
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.tr('dark_mode_theme'),
                  style: textTheme.titleSmall,
                ),
                subtitle: Text(
                  isDark ? 'Dark theme enabled' : 'Light theme enabled',
                  style: textTheme.bodySmall,
                ),
                value: isDark,
                activeTrackColor: colors.primary,
                onChanged: (_) =>
                    ref.read(themeModeProvider.notifier).toggleLightDark(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('data_backup'),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    firebaseStatus,
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgSecondaryButton(
                    label: 'Export Full Business Backup (JSON)',
                    icon: Icons.cloud_download_outlined,
                    onPressed: user == null
                        ? null
                        : () async {
                            final cache = ref.read(hiveCacheServiceProvider);
                            await BusinessBackupService.exportAndShareBackup(
                              cacheService: cache,
                              user: user,
                            );
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('account_workspace'),
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${AppConstants.appName} • ${AppConstants.appTagline}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PgSecondaryButton(
                    label: 'Edit Owner Profile',
                    icon: Icons.person_outline_rounded,
                    onPressed: () => context.push(AppRoutes.profile),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
