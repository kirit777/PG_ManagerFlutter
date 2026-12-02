import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/dashboard/widgets/property_selector_card.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class ModuleOverviewScreen extends ConsumerWidget {
  const ModuleOverviewScreen({
    required this.title,
    required this.phaseLabel,
    required this.description,
    required this.icon,
    super.key,
    this.showBackButton = true,
    this.showPropertySelector = true,
  });

  final String title;
  final String phaseLabel;
  final String description;
  final IconData icon;
  final bool showBackButton;
  final bool showPropertySelector;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final properties =
        ref.watch(accessiblePropertiesProvider).valueOrNull ?? const <PgProperty>[];
    final selectedPropertyId = ref.watch(selectedPropertyIdProvider);

    return Scaffold(
      appBar: PgAppBar(
        title: title,
        subtitle: phaseLabel,
        showBackButton: showBackButton,
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              if (showPropertySelector) ...[
                PropertySelectorCard(
                  properties: properties,
                  selectedPropertyId: selectedPropertyId,
                  onSelected: (propertyId) {
                    ref
                        .read(selectedPropertyIdProvider.notifier)
                        .selectProperty(propertyId);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Expanded(
                child: PgCard(
                  child: PgEmptyState(
                    icon: icon,
                    title: '$title Ready for $phaseLabel',
                    message: description,
                    actionLabel: 'Back to Home Dashboard',
                    onAction: () => context.go(AppRoutes.home),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
