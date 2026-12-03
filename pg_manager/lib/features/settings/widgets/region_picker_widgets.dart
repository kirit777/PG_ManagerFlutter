import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/settings/providers/region_provider.dart';

Future<void> showCountryPickerModal({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final countries = await ref.read(allCountriesProvider.future);
  if (!context.mounted) return;

  final current = ref.read(appRegionProvider);
  var query = '';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final colors = context.colors;
          final textTheme = Theme.of(context).textTheme;
          final filtered = query.trim().isEmpty
              ? countries
              : countries
                  .where(
                    (c) =>
                        c.name.toLowerCase().contains(query.toLowerCase()) ||
                        c.isoCode.toLowerCase().contains(query.toLowerCase()) ||
                        c.phoneCode.contains(query),
                  )
                  .toList();

          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Select Country / Region', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search country or dial code...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onChanged: (val) => setModalState(() => query = val),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: colors.border),
                      itemBuilder: (context, index) {
                        final country = filtered[index];
                        final isSelected = country.isoCode == current.isoCode;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Text(
                            country.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          title: Text(
                            country.name,
                            style: textTheme.titleSmall?.copyWith(
                              color: isSelected
                                  ? colors.primary
                                  : colors.textPrimary,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '+${country.phoneCode}',
                                style: textTheme.bodySmall,
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: colors.primary,
                                  size: 20,
                                ),
                              ],
                            ],
                          ),
                          onTap: () async {
                            await ref
                                .read(appRegionProvider.notifier)
                                .setCountry(country);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class RegionStateCityFields extends ConsumerStatefulWidget {
  const RegionStateCityFields({
    required this.stateController,
    required this.cityController,
    this.showCountryHeader = true,
    super.key,
  });

  final TextEditingController stateController;
  final TextEditingController cityController;
  final bool showCountryHeader;

  @override
  ConsumerState<RegionStateCityFields> createState() =>
      _RegionStateCityFieldsState();
}

class _RegionStateCityFieldsState extends ConsumerState<RegionStateCityFields> {
  String? _selectedStateIso;
  String? _lastCountryCode;

  Future<void> _openStateSelector(
    String countryCode,
    String countryName,
  ) async {
    final states = await ref.read(statesForCountryProvider(countryCode).future);
    if (!mounted) return;

    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final colors = context.colors;
            final textTheme = Theme.of(context).textTheme;
            final filtered = query.trim().isEmpty
                ? states
                : states
                    .where(
                      (s) => s.name.toLowerCase().contains(query.toLowerCase()),
                    )
                    .toList();

            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.72,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Select State ($countryName)',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Search state or province...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (val) => setModalState(() => query = val),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: TextButton.icon(
                                icon: const Icon(Icons.edit_outlined),
                                label: Text(
                                  query.trim().isEmpty
                                      ? 'No states found — enter manually'
                                      : 'Use "${query.trim()}" as State',
                                ),
                                onPressed: () {
                                  if (query.trim().isNotEmpty) {
                                    widget.stateController.text = query.trim();
                                    setState(() => _selectedStateIso = null);
                                  }
                                  Navigator.of(sheetContext).pop();
                                },
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  Divider(height: 1, color: colors.border),
                              itemBuilder: (context, index) {
                                final st = filtered[index];
                                final isCurrent = st.name.toLowerCase() ==
                                    widget.stateController.text
                                        .trim()
                                        .toLowerCase();
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    st.name,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: isCurrent
                                          ? colors.primary
                                          : colors.textPrimary,
                                    ),
                                  ),
                                  trailing: isCurrent
                                      ? Icon(
                                          Icons.check_circle_rounded,
                                          color: colors.primary,
                                          size: 20,
                                        )
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      _selectedStateIso = st.isoCode;
                                      if (widget.stateController.text !=
                                          st.name) {
                                        widget.stateController.text = st.name;
                                        widget.cityController.clear();
                                      }
                                    });
                                    Navigator.of(sheetContext).pop();
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openCitySelector(String countryCode) async {
    final states = await ref.read(statesForCountryProvider(countryCode).future);
    var resolvedStateIso = _selectedStateIso;

    if (resolvedStateIso == null &&
        widget.stateController.text.trim().isNotEmpty) {
      final target = widget.stateController.text.trim().toLowerCase();
      for (final st in states) {
        if (st.name.toLowerCase() == target) {
          resolvedStateIso = st.isoCode;
          _selectedStateIso = st.isoCode;
          break;
        }
      }
    }

    final List<csc.City> cities = resolvedStateIso != null
        ? await ref.read(
            citiesForStateProvider(
              (countryCode: countryCode, stateCode: resolvedStateIso),
            ).future,
          )
        : await csc.getCountryCities(countryCode);

    if (!mounted) return;

    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final colors = context.colors;
            final textTheme = Theme.of(context).textTheme;
            final trimmed = query.trim();
            final filtered = trimmed.isEmpty
                ? cities
                : cities
                    .where(
                      (c) => c.name.toLowerCase().contains(trimmed.toLowerCase()),
                    )
                    .toList();

            final hasExactMatch = trimmed.isNotEmpty &&
                filtered.any(
                  (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
                );

            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.75,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.stateController.text.trim().isNotEmpty
                          ? 'Select City (${widget.stateController.text.trim()})'
                          : 'Select City',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Search city or type custom city name...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (val) => setModalState(() => query = val),
                    ),
                    if (trimmed.isNotEmpty && !hasExactMatch) ...[
                      const SizedBox(height: AppSpacing.xs),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        tileColor: colors.softPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.smAll,
                        ),
                        leading: Icon(
                          Icons.add_location_alt_outlined,
                          color: colors.primary,
                        ),
                        title: Text(
                          'Use "$trimmed"',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        subtitle: Text(
                          'City not in list? Tap to enter custom city',
                          style: textTheme.labelSmall,
                        ),
                        onTap: () {
                          setState(() => widget.cityController.text = trimmed);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: colors.border),
                        itemBuilder: (context, index) {
                          final city = filtered[index];
                          final isCurrent = city.name.toLowerCase() ==
                              widget.cityController.text.trim().toLowerCase();
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              city.name,
                              style: textTheme.titleSmall?.copyWith(
                                color: isCurrent
                                    ? colors.primary
                                    : colors.textPrimary,
                              ),
                            ),
                            trailing: isCurrent
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: colors.primary,
                                    size: 20,
                                  )
                                : null,
                            onTap: () {
                              setState(
                                () => widget.cityController.text = city.name,
                              );
                              Navigator.of(sheetContext).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final region = ref.watch(appRegionProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    if (_lastCountryCode != null && _lastCountryCode != region.isoCode) {
      _selectedStateIso = null;
    }
    _lastCountryCode = region.isoCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showCountryHeader) ...[
          InkWell(
            onTap: () => showCountryPickerModal(context: context, ref: ref),
            borderRadius: AppRadius.smAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.softPurple,
                borderRadius: AppRadius.smAll,
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Text(region.flag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Country: ${region.name}',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Change',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Row(
          children: [
            Expanded(
              child: PgTextField(
                label: 'State / Province',
                controller: widget.stateController,
                hintText: 'Select State',
                readOnly: true,
                suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                onTap: () => _openStateSelector(region.isoCode, region.name),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Select state';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PgTextField(
                label: 'City',
                controller: widget.cityController,
                hintText: 'Select or enter city',
                readOnly: true,
                suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                onTap: () => _openCitySelector(region.isoCode),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Select or enter city';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
