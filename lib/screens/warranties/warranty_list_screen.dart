import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/warranty_card.dart';
import '../../models/warranty.dart';
import '../../state/app_state.dart';
import 'add_warranty_screen.dart';
import 'warranty_details_screen.dart';

/// Searchable, filterable list of every saved warranty.
class WarrantyListScreen extends StatefulWidget {
  const WarrantyListScreen({super.key});

  @override
  State<WarrantyListScreen> createState() => _WarrantyListScreenState();
}

enum _StatusFilter { all, active, expiringSoon, expired }

class _WarrantyListScreenState extends State<WarrantyListScreen> {
  final _searchController = TextEditingController();
  _StatusFilter _filter = _StatusFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAdd() async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(builder: (_) => const AddWarrantyScreen()),
    );
    if (saved == null || !mounted) return;
    final remindersOn = context.read<AppState>().remindersEnabled;
    showAppSnackBar(
      context,
      remindersOn
          ? '${saved.productName} added. Expiry reminders are set.'
          : '${saved.productName} added. Expiry reminders are currently off.',
      isSuccess: true,
    );
  }

  Future<void> _openEdit(Warranty warranty) async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(
        builder: (_) => AddWarrantyScreen(existing: warranty),
      ),
    );
    if (saved == null || !mounted) return;
    showAppSnackBar(context, '${saved.productName} updated.', isSuccess: true);
  }

  Future<void> _delete(Warranty warranty) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete warranty?',
      message:
          '"${warranty.productName}" will be removed along with its receipt and generated claims. This cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted || warranty.id == null) return;
    await context.read<AppState>().deleteWarranty(warranty.id!);
    if (!mounted) return;
    showAppSnackBar(context, '${warranty.productName} deleted.');
  }

  String _labelFor(_StatusFilter filter) {
    switch (filter) {
      case _StatusFilter.all:
        return 'All';
      case _StatusFilter.active:
        return 'Active';
      case _StatusFilter.expiringSoon:
        return 'Expiring soon';
      case _StatusFilter.expired:
        return 'Expired';
    }
  }

  bool _matchesFilter(WarrantyStatus status) {
    switch (_filter) {
      case _StatusFilter.all:
        return true;
      case _StatusFilter.active:
        return status == WarrantyStatus.active;
      case _StatusFilter.expiringSoon:
        return status == WarrantyStatus.expiringSoon;
      case _StatusFilter.expired:
        return status == WarrantyStatus.expired;
    }
  }

  int _countFor(_StatusFilter filter, AppState appState) {
    switch (filter) {
      case _StatusFilter.all:
        return appState.totalCount;
      case _StatusFilter.active:
        return appState.activeCount;
      case _StatusFilter.expiringSoon:
        return appState.expiringSoonCount;
      case _StatusFilter.expired:
        return appState.expiredCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final now = DateTime.now();
    final normalizedQuery = _query.trim().toLowerCase();

    final filtered = appState.warranties.where((warranty) {
      if (!_matchesFilter(warranty.statusOn(now))) return false;
      if (normalizedQuery.isEmpty) return true;
      final haystack = <String>[
        warranty.productName,
        warranty.brand,
        warranty.category,
        warranty.storeName,
        warranty.serialNumber,
      ].join(' ').toLowerCase();
      return haystack.contains(normalizedQuery);
    }).toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

    final hasAny = appState.totalCount > 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.surface,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('My Warranties'),
          actions: <Widget>[
            if (hasAny)
              IconButton(
                tooltip: 'Add warranty',
                onPressed: _openAdd,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            const SizedBox(width: 4),
          ],
        ),
        floatingActionButton: hasAny
            ? FloatingActionButton.extended(
                onPressed: _openAdd,
                tooltip: 'Add warranty',
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              )
            : null,
        body: !hasAny
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No warranties yet',
                message:
                    'Add a product warranty or scan a receipt to start building your digital warranty wallet.',
                actionLabel: 'Add Warranty',
                actionIcon: Icons.add_rounded,
                onAction: _openAdd,
                secondaryLabel: 'Scan a receipt instead',
                onSecondary: () => showAppSnackBar(
                  context,
                  'Open the Scan tab in the bottom bar to scan a receipt.',
                ),
              )
            : Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search product, brand, store or serial',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 54,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      itemCount: _StatusFilter.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final filter = _StatusFilter.values[index];
                        final selected = _filter == filter;
                        final count = _countFor(filter, appState);
                        return ChoiceChip(
                          selected: selected,
                          onSelected: (_) => setState(() => _filter = filter),
                          label: Text('${_labelFor(filter)} ($count)'),
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : AppColors.textDark,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          showCheckmark: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyState(
                            compact: true,
                            icon: Icons.filter_alt_off_outlined,
                            title: 'No matching warranties',
                            message:
                                'Try a different search term or clear the active filter to see all of your products.',
                            actionLabel: 'Clear filters',
                            actionIcon: Icons.restart_alt_rounded,
                            onAction: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _filter = _StatusFilter.all;
                              });
                            },
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
                            itemCount: filtered.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 10, left: 2),
                                  child: Text(
                                    'Showing ${filtered.length} of ${appState.totalCount} warranties  •  sorted by expiry date',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }
                              final warranty = filtered[index - 1];
                              return WarrantyCard(
                                warranty: warranty,
                                margin: const EdgeInsets.only(bottom: 10),
                                onTap: () {
                                  if (warranty.id == null) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => WarrantyDetailsScreen(
                                        warrantyId: warranty.id!,
                                      ),
                                    ),
                                  );
                                },
                                onEdit: () => _openEdit(warranty),
                                onDelete: () => _delete(warranty),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Small shared helper for expiry labels on list rows.
String warrantyExpiryLabel(Warranty warranty, {DateTime? now}) {
  final days = warranty.daysRemainingOn(now ?? DateTime.now());
  return '${AppDates.relativeDaysLabel(days)}  •  ${AppDates.formatDate(warranty.expiryDate)}';
}
