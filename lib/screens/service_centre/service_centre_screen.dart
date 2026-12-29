import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/launch_utils.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_avatar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/service_centre.dart';
import '../../state/app_state.dart';
import 'service_centre_form_screen.dart';

/// Saved service centres and brand support contacts with one-tap call/email.
class ServiceCentreScreen extends StatefulWidget {
  const ServiceCentreScreen({super.key});

  @override
  State<ServiceCentreScreen> createState() => _ServiceCentreScreenState();
}

class _ServiceCentreScreenState extends State<ServiceCentreScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({ServiceCentre? centre}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ServiceCentreFormScreen(centre: centre),
      ),
    );
    if (saved != true || !mounted) return;
    showAppSnackBar(
      context,
      centre == null
          ? 'Service centre added.'
          : 'Service centre updated.',
      isSuccess: true,
    );
  }

  Future<void> _delete(ServiceCentre centre) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete service centre?',
      message:
          '"${centre.name}" will be removed from your saved contacts. This cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted || centre.id == null) return;
    await context.read<AppState>().deleteServiceCentre(centre.id!);
    if (!mounted) return;
    showAppSnackBar(context, '${centre.name} deleted.');
  }

  Future<void> _call(ServiceCentre centre) async {
    final number = Formatters.dialablePhone(centre.phone);
    if (number.isEmpty) return;
    await launchExternal(
      context,
      Uri.parse('tel:$number'),
      failureMessage: 'No phone app is available to place the call.',
    );
  }

  Future<void> _email(ServiceCentre centre) async {
    final email = centre.email.trim();
    if (email.isEmpty) return;
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: <String, String>{
        'subject': 'Service request - ${centre.name}',
      },
    );
    await launchExternal(
      context,
      uri,
      failureMessage: 'No email app is available to send the message.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final centres = appState.serviceCentres;
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? centres
        : centres.where((centre) {
            final haystack = <String>[
              centre.name,
              centre.brand,
              centre.city,
              centre.address,
              centre.phone,
              centre.email,
              centre.notes,
            ].join(' ').toLowerCase();
            return haystack.contains(query);
          }).toList();

    final hasAny = centres.isNotEmpty;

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
          title: const Text('Service Centres'),
          actions: <Widget>[
            if (hasAny)
              IconButton(
                tooltip: 'Add service centre',
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            const SizedBox(width: 4),
          ],
        ),
        floatingActionButton: hasAny
            ? FloatingActionButton.extended(
                onPressed: () => _openForm(),
                tooltip: 'Add service centre',
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              )
            : null,
        body: !hasAny
            ? EmptyState(
                icon: Icons.support_agent_rounded,
                title: 'No service centres saved',
                message:
                    'Save brand-authorised service centres and helpline contacts here for quick calls and emails when a product needs attention.',
                actionLabel: 'Add Service Centre',
                actionIcon: Icons.add_rounded,
                onAction: () => _openForm(),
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
                        hintText: 'Search centre, brand, city or phone',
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
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyState(
                            compact: true,
                            icon: Icons.search_off_rounded,
                            title: 'No service centres match',
                            message:
                                'Try a different name, brand or city, or add a new service centre.',
                            actionLabel: 'Clear search',
                            actionIcon: Icons.restart_alt_rounded,
                            onAction: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10, left: 2),
                                child: Text(
                                  '${filtered.length} of ${centres.length} ${centres.length == 1 ? 'contact' : 'contacts'}  •  saved on this device',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              ...filtered.map(
                                (centre) => _ServiceCentreCard(
                                  centre: centre,
                                  onCall: () => _call(centre),
                                  onEmail: () => _email(centre),
                                  onEdit: () => _openForm(centre: centre),
                                  onDelete: () => _delete(centre),
                                ),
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

class _ServiceCentreCard extends StatelessWidget {
  const _ServiceCentreCard({
    required this.centre,
    required this.onCall,
    required this.onEmail,
    required this.onEdit,
    required this.onDelete,
  });

  final ServiceCentre centre;
  final VoidCallback onCall;
  final VoidCallback onEmail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final brand = centre.brand.trim();
    final location = centre.location;
    final address = centre.address.trim();
    final city = centre.city.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BrandAvatar(
                  brand: brand.isEmpty ? centre.name : brand,
                  size: 46,
                  icon: Icons.support_agent_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        centre.name,
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: <Widget>[
                          if (brand.isNotEmpty)
                            SoftChip(
                              label: brand,
                              icon: Icons.verified_outlined,
                              color: AppColors.primary,
                              background: AppColors.primaryLight,
                            )
                          else
                            const SoftChip(
                              label: 'Multi-brand',
                              icon: Icons.public_rounded,
                              color: AppColors.teal,
                              background: AppColors.tealBg,
                            ),
                          if (city.isNotEmpty)
                            SoftChip(
                              label: city,
                              icon: Icons.location_on_outlined,
                              color: AppColors.violet,
                              background: AppColors.violetBg,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Service centre options',
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.edit_outlined, size: 19),
                          SizedBox(width: 10),
                          Text('Edit contact'),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: AppColors.danger,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Delete',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (location.isNotEmpty || centre.notes.trim().isNotEmpty || centre.hasPhone || centre.hasEmail)
              const SizedBox(height: 10),
            if (city.isEmpty && address.isNotEmpty)
              _InfoLine(icon: Icons.place_outlined, text: address),
            if (location.isNotEmpty && city.isNotEmpty)
              _InfoLine(icon: Icons.place_outlined, text: location),
            if (centre.hasPhone)
              _InfoLine(
                icon: Icons.phone_outlined,
                text: Formatters.phone(centre.phone),
              ),
            if (centre.hasEmail)
              _InfoLine(icon: Icons.mail_outline_rounded, text: centre.email.trim()),
            if (centre.notes.trim().isNotEmpty)
              _InfoLine(
                icon: Icons.sticky_note_2_outlined,
                text: centre.notes.trim(),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _ContactButton(
                      label: 'Call',
                      icon: Icons.call_outlined,
                      enabled: centre.hasPhone,
                      onTap: onCall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ContactButton(
                      label: 'Email',
                      icon: Icons.mail_outline_rounded,
                      enabled: centre.hasEmail,
                      onTap: onEmail,
                    ),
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

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: AppColors.textLight),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.8,
                height: 1.38,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton.icon(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: BorderSide(
            color: enabled
                ? AppColors.primarySoft
                : AppColors.border,
            width: 1.2,
          ),
          foregroundColor: enabled ? AppColors.primary : AppColors.textLight,
          backgroundColor:
              enabled ? AppColors.surface : AppColors.fieldFill,
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
