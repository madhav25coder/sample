import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../models/service_centre.dart';
import '../../state/app_state.dart';

/// Add or edit a service centre / brand support contact.
class ServiceCentreFormScreen extends StatefulWidget {
  const ServiceCentreFormScreen({super.key, this.centre});

  final ServiceCentre? centre;

  @override
  State<ServiceCentreFormScreen> createState() =>
      _ServiceCentreFormScreenState();
}

class _ServiceCentreFormScreenState extends State<ServiceCentreFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  final _brandFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _notesFocus = FocusNode();

  bool _saving = false;
  String? _contactError;

  @override
  void initState() {
    super.initState();
    final centre = widget.centre;
    if (centre != null) {
      _nameController.text = centre.name;
      _brandController.text = centre.brand;
      _phoneController.text = centre.phone;
      _emailController.text = centre.email;
      _cityController.text = centre.city;
      _addressController.text = centre.address;
      _notesController.text = centre.notes;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _brandFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _cityFocus.dispose();
    _addressFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  String? _validateOptionalPhone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return Validators.phone(text);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    final noContact = _phoneController.text.trim().isEmpty &&
        _emailController.text.trim().isEmpty;
    if (!formValid || noContact) {
      setState(() {
        _contactError = noContact
            ? 'Add at least a phone number or an email address so you can reach this centre.'
            : null;
      });
      if (noContact) {
        showAppSnackBar(
          context,
          'Add a phone number or email address for this service centre.',
          isError: true,
        );
      }
      return;
    }

    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) {
      showAppSnackBar(
        context,
        'Your session expired. Please sign in again.',
        isError: true,
      );
      return;
    }

    setState(() {
      _saving = true;
      _contactError = null;
    });

    final now = DateTime.now();
    final existing = widget.centre;
    try {
      if (existing == null) {
        final centre = ServiceCentre(
          userId: userId,
          name: _nameController.text.trim(),
          brand: _brandController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          city: _cityController.text.trim(),
          address: _addressController.text.trim(),
          notes: _notesController.text.trim(),
          createdAt: now,
          updatedAt: now,
        );
        await appState.addServiceCentre(centre);
      } else {
        final updated = ServiceCentre(
          id: existing.id,
          userId: existing.userId,
          name: _nameController.text.trim(),
          brand: _brandController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          city: _cityController.text.trim(),
          address: _addressController.text.trim(),
          notes: _notesController.text.trim(),
          createdAt: existing.createdAt,
          updatedAt: now,
        );
        await appState.updateServiceCentre(updated);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        'Could not save the service centre. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.centre != null;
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
          title: Text(editing ? 'Edit Service Centre' : 'Add Service Centre'),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.support_agent_rounded,
                          color: AppColors.primary,
                          size: 21,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Save authorised service centres, brand helplines or your trusted repair shop. Call or email them in one tap and attach them to claim requests.',
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 12.5,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _FormLabel(text: 'Centre details'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Centre name *',
                      hintText: 'e.g. Sai Samsung Service Centre',
                      prefixIcon: Icon(Icons.store_mall_directory_outlined),
                      counterText: '',
                    ),
                    validator: Validators.centreName,
                    onFieldSubmitted: (_) => _brandFocus.requestFocus(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _brandController,
                    focusNode: _brandFocus,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      labelText: 'Brand (optional)',
                      hintText: 'e.g. Samsung',
                      prefixIcon: Icon(Icons.sell_outlined),
                      helperText: 'Leave blank for a multi-brand service centre.',
                      counterText: '',
                    ),
                    onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                      hintText: 'e.g. 1800 407 26764',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: _validateOptionalPhone,
                    onChanged: (_) {
                      if (_contactError != null) {
                        setState(() => _contactError = null);
                      }
                    },
                    onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _emailController,
                    focusNode: _emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      hintText: 'e.g. support@example.com',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                    validator: Validators.optionalEmail,
                    onChanged: (_) {
                      if (_contactError != null) {
                        setState(() => _contactError = null);
                      }
                    },
                    onFieldSubmitted: (_) => _cityFocus.requestFocus(),
                  ),
                  if (_contactError != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _contactError!,
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 12.5,
                                height: 1.38,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _cityController,
                    focusNode: _cityFocus,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      labelText: 'City (optional)',
                      hintText: 'e.g. Bengaluru',
                      prefixIcon: Icon(Icons.location_city_outlined),
                      counterText: '',
                    ),
                    onFieldSubmitted: (_) => _addressFocus.requestFocus(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    focusNode: _addressFocus,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.newline,
                    maxLines: 2,
                    maxLength: 180,
                    decoration: const InputDecoration(
                      labelText: 'Address (optional)',
                      hintText: 'Shop number, street, landmark',
                      prefixIcon: Icon(Icons.place_outlined),
                      alignLabelWithHint: true,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _notesController,
                    focusNode: _notesFocus,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
                    maxLength: 250,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText:
                          'e.g. Open Mon–Sat, 10 AM–7 PM. Carry original invoice.',
                      prefixIcon: Icon(Icons.sticky_note_2_outlined),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: AppColors.textLight,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Contact details are stored only on this device.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.textDark.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: AppButton(
                label: editing ? 'Update Service Centre' : 'Save Service Centre',
                icon: Icons.check_circle_outline_rounded,
                loading: _saving,
                onPressed: _save,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textDark,
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.1,
      ),
    );
  }
}
