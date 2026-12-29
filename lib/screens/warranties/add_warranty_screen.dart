import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/launch_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/product_avatar.dart';
import '../../core/widgets/section_header.dart';
import '../../models/parsed_receipt.dart';
import '../../models/warranty.dart';
import '../../services/receipt_storage.dart';
import '../../state/app_state.dart';
import 'receipt_viewer_screen.dart';

/// Add or edit a warranty. When [existing] is null a new warranty is created;
/// otherwise the same form updates the existing record.
///
/// When opened from the receipt scanner, [prefill] carries the fields read by
/// OCR, [initialReceiptFile] is the already-stored receipt image (deleted
/// automatically if the user leaves without saving) and [rawReceiptText] is
/// the full OCR output for reference.
class AddWarrantyScreen extends StatefulWidget {
  const AddWarrantyScreen({
    super.key,
    this.existing,
    this.prefill,
    this.initialReceiptFile,
    this.rawReceiptText,
    this.ocrError,
  });

  final Warranty? existing;
  final ParsedReceipt? prefill;
  final String? initialReceiptFile;
  final String? rawReceiptText;
  final String? ocrError;

  @override
  State<AddWarrantyScreen> createState() => _AddWarrantyScreenState();
}

class _AddWarrantyScreenState extends State<AddWarrantyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productController = TextEditingController();
  final _brandController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();
  final _storeController = TextEditingController();
  final _serialController = TextEditingController();
  final _notesController = TextEditingController();

  final _imagePicker = ImagePicker();
  late final ReceiptStorage _receipts;

  late String _category;
  late DateTime _purchaseDate;
  late DateTime _expiryDate;
  late String _unit;
  late bool _manualExpiry;

  String? _existingReceipt;
  String? _pendingReceiptFile;
  bool _removeExistingReceipt = false;
  bool _pickingReceipt = false;
  bool _saving = false;
  String? _expiryError;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _receipts = appState.receipts;

    final existing = widget.existing;
    if (existing == null) {
      final prefill = widget.prefill;
      _category = _guessCategory(
        '${prefill?.productName ?? ''} ${prefill?.brand ?? ''}',
      );
      _purchaseDate = _validPurchaseDate(prefill?.purchaseDate) ?? AppDates.today();
      final months = prefill?.warrantyMonths;
      if (months != null && months >= 12 && months % 12 == 0) {
        _unit = 'Years';
        _durationController.text = '${months ~/ 12}';
      } else if (months != null) {
        _unit = 'Months';
        _durationController.text = '$months';
      } else {
        _unit = 'Years';
        _durationController.text = '1';
      }
      _expiryDate = AppDates.addMonths(_purchaseDate, _parsedMonths() ?? 12);
      _manualExpiry = false;
      _existingReceipt = null;
      _pendingReceiptFile = widget.initialReceiptFile;
      _productController.text = prefill?.productName ?? '';
      _brandController.text = prefill?.brand ?? '';
      final price = prefill?.purchasePrice;
      if (price != null && price > 0) {
        _priceController.text = price == price.roundToDouble()
            ? price.toStringAsFixed(0)
            : price.toStringAsFixed(2);
      }
      _storeController.text = prefill?.storeName ?? '';
    } else {
      _productController.text = existing.productName;
      _brandController.text = existing.brand;
      _priceController.text = existing.purchasePrice
          .toStringAsFixed(existing.purchasePrice == existing.purchasePrice.roundToDouble() ? 0 : 2);
      _storeController.text = existing.storeName;
      _serialController.text = existing.serialNumber;
      _notesController.text = existing.notes;
      _category = AppConstants.categories.contains(existing.category)
          ? existing.category
          : 'Other';
      _purchaseDate = AppDates.dateOnly(existing.purchaseDate);
      _expiryDate = AppDates.dateOnly(existing.expiryDate);
      if (existing.warrantyMonths >= 12 && existing.warrantyMonths % 12 == 0) {
        _unit = 'Years';
        _durationController.text = '${existing.warrantyMonths ~/ 12}';
      } else {
        _unit = 'Months';
        _durationController.text = '${existing.warrantyMonths}';
      }
      final autoExpiry = AppDates.addMonths(_purchaseDate, existing.warrantyMonths);
      _manualExpiry = !_sameDate(autoExpiry, _expiryDate);
      _existingReceipt = existing.hasReceipt ? existing.receiptPath : null;
    }
    _durationController.addListener(_onDurationChanged);
  }

  @override
  void dispose() {
    _durationController.removeListener(_onDurationChanged);
    final pending = _pendingReceiptFile;
    if (pending != null) {
      unawaited(_receipts.delete(pending));
    }
    _productController.dispose();
    _brandController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _storeController.dispose();
    _serialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _isFromScan =>
      widget.existing == null &&
      (widget.rawReceiptText != null ||
          widget.ocrError != null ||
          widget.initialReceiptFile != null);

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime? _validPurchaseDate(DateTime? date) {
    if (date == null) return null;
    final today = AppDates.today();
    final value = AppDates.dateOnly(date);
    if (value.year < 2000 || value.isAfter(today)) return null;
    return value;
  }

  static String _guessCategory(String text) {
    final value = text.toLowerCase();
    bool has(String pattern) => RegExp(pattern).hasMatch(value);

    if (has(r'\b(laptop|notebook|desktop|computer|monitor|printer|scanner|keyboard|mouse|router|modem|hard disk|ssd|pen drive)\b')) {
      return 'Laptop & Computer';
    }
    if (has(r'\b(phone|smartphone|mobile|tablet|ipad|iphone|smartwatch|smart watch|earbuds|earphones|headphones|headset|speaker|soundbar|power bank|charger)\b')) {
      return 'Mobile & Tablet';
    }
    if (has(r'\b(tv|television|smart tv|led tv|camera|dslr|camcorder|projector|home theatre|home theater|playstation|xbox)\b')) {
      return 'Electronics';
    }
    if (has(r'\b(kitchen|toaster|kettle|coffee maker|induction|hob|chimney|cooktop|juicer|blender|mixer grinder|mixer|oven|microwave|dishwasher)\b')) {
      return 'Kitchen Appliance';
    }
    if (has(r'\b(refrigerator|fridge|washing machine|washer|dryer|air conditioner|split ac|window ac|inverter|ac|cooler|fan|purifier|vacuum|vacuum cleaner|iron|geyser)\b')) {
      return 'Home Appliance';
    }
    if (has(r'\b(sofa|mattress|chair|table|bed|wardrobe|recliner)\b')) {
      return 'Furniture';
    }
    if (has(r'\b(bike|scooter|motorcycle|car|tyre|tire|bicycle|cycle)\b')) {
      return 'Vehicle';
    }
    if (has(r'\b(trimmer|hair dryer|shaving|grooming)\b')) {
      return 'Personal Care';
    }
    if (has(r'\b(shoes|sneakers|jacket|shirt|jeans|trousers|watch|footwear)\b')) {
      return 'Clothing & Footwear';
    }
    return 'Electronics';
  }

  int? _parsedMonths() {
    final value = int.tryParse(_durationController.text.trim());
    if (value == null || value <= 0) return null;
    final months = _unit == 'Years' ? value * 12 : value;
    if (months < 1 || months > 600) return null;
    return months;
  }

  void _onDurationChanged() {
    if (_manualExpiry) return;
    _recalculateExpiry();
  }

  void _recalculateExpiry() {
    final months = _parsedMonths();
    if (months == null) return;
    final next = AppDates.addMonths(_purchaseDate, months);
    if (!_sameDate(next, _expiryDate)) {
      setState(() {
        _expiryDate = next;
        _expiryError = null;
      });
    }
  }

  Future<void> _pickPurchaseDate() async {
    final now = AppDates.today();
    final initial = _purchaseDate.isAfter(now) ? now : _purchaseDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Select purchase date',
      builder: _datePickerBuilder,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _purchaseDate = AppDates.dateOnly(picked);
      if (_expiryDate.isBefore(_purchaseDate)) {
        _expiryDate = _purchaseDate;
      }
      _expiryError = null;
      if (!_manualExpiry) {
        final months = _parsedMonths();
        if (months != null) {
          _expiryDate = AppDates.addMonths(_purchaseDate, months);
        }
      }
    });
  }

  Future<void> _pickExpiryDate() async {
    if (!_manualExpiry) {
      showAppSnackBar(
        context,
        'Turn on "Set expiry date manually" to choose a custom date.',
      );
      return;
    }
    final last = DateTime(
      _purchaseDate.year + 60,
      _purchaseDate.month,
      _purchaseDate.day,
    );
    final initial = _expiryDate.isBefore(_purchaseDate)
        ? _purchaseDate
        : (_expiryDate.isAfter(last) ? last : _expiryDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _purchaseDate,
      lastDate: last,
      helpText: 'Select warranty expiry date',
      builder: _datePickerBuilder,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _expiryDate = AppDates.dateOnly(picked);
      _expiryError = null;
    });
  }

  Widget _datePickerBuilder(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.primary,
            ),
      ),
      child: child!,
    );
  }

  void _toggleManualExpiry(bool value) {
    setState(() {
      _manualExpiry = value;
      _expiryError = null;
      if (!value) {
        final months = _parsedMonths();
        if (months != null) {
          _expiryDate = AppDates.addMonths(_purchaseDate, months);
        }
      }
    });
  }

  String? _effectiveReceipt() {
    if (_pendingReceiptFile != null) return _pendingReceiptFile;
    if (_removeExistingReceipt) return null;
    return _existingReceipt;
  }

  Future<void> _showReceiptSheet() async {
    if (_saving || _pickingReceipt) return;
    final hasCurrent = _effectiveReceipt() != null;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Text(
                    'Attach receipt',
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: _sheetIcon(Icons.photo_camera_outlined),
                  title: const Text(
                    'Take a photo',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  subtitle: const Text('Use your phone camera'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _chooseReceipt(ImageSource.camera);
                  },
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: _sheetIcon(Icons.photo_library_outlined),
                  title: const Text(
                    'Choose from gallery',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  subtitle: const Text('Pick an existing receipt photo'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _chooseReceipt(ImageSource.gallery);
                  },
                ),
                if (hasCurrent)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: _sheetIcon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      background: AppColors.dangerBg,
                    ),
                    title: const Text(
                      'Remove receipt',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppColors.danger,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _removeReceipt();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetIcon(
    IconData icon, {
    Color color = AppColors.primary,
    Color background = AppColors.primaryLight,
  }) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Future<void> _chooseReceipt(ImageSource source) async {
    setState(() => _pickingReceipt = true);
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2200,
      );
      if (picked == null) return;
      final fileName = await _receipts.importImage(picked.path);
      if (!mounted) {
        unawaited(_receipts.delete(fileName));
        return;
      }
      final previousPending = _pendingReceiptFile;
      setState(() {
        _pendingReceiptFile = fileName;
        _removeExistingReceipt = false;
      });
      if (previousPending != null && previousPending != fileName) {
        unawaited(_receipts.delete(previousPending));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          error.message ?? 'Could not open the camera or gallery.',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not attach that image. Please try another one.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _pickingReceipt = false);
    }
  }

  void _removeReceipt() {
    final pending = _pendingReceiptFile;
    if (pending != null) {
      unawaited(_receipts.delete(pending));
    }
    setState(() {
      _pendingReceiptFile = null;
      if (_existingReceipt != null) _removeExistingReceipt = true;
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    final months = _parsedMonths();
    String? expiryError;
    if (_expiryDate.isBefore(_purchaseDate)) {
      expiryError = 'Expiry date cannot be before the purchase date.';
    }
    if (!formValid || months == null || expiryError != null) {
      setState(() => _expiryError = expiryError);
      if (expiryError != null) {
        showAppSnackBar(context, expiryError, isError: true);
      }
      return;
    }

    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) {
      showAppSnackBar(context, 'Your session expired. Please sign in again.', isError: true);
      return;
    }

    final now = DateTime.now();
    final activeReceipt = _effectiveReceipt();
    final existing = widget.existing;
    final price = double.parse(_priceController.text.trim().replaceAll(',', ''));

    setState(() {
      _saving = true;
      _expiryError = null;
    });

    try {
      if (existing == null) {
        final warranty = Warranty(
          userId: userId,
          productName: _productController.text.trim(),
          brand: _brandController.text.trim(),
          category: _category,
          purchaseDate: AppDates.dateOnly(_purchaseDate),
          purchasePrice: price,
          warrantyMonths: months,
          expiryDate: AppDates.dateOnly(_expiryDate),
          storeName: _storeController.text.trim(),
          serialNumber: _serialController.text.trim(),
          notes: _notesController.text.trim(),
          receiptPath: activeReceipt,
          createdAt: now,
          updatedAt: now,
        );
        final saved = await appState.addWarranty(warranty);
        _pendingReceiptFile = null; // Ownership transferred to the saved warranty.
        if (!mounted) return;
        Navigator.of(context).pop(saved);
      } else {
        final updated = Warranty(
          id: existing.id,
          userId: existing.userId,
          productName: _productController.text.trim(),
          brand: _brandController.text.trim(),
          category: _category,
          purchaseDate: AppDates.dateOnly(_purchaseDate),
          purchasePrice: price,
          warrantyMonths: months,
          expiryDate: AppDates.dateOnly(_expiryDate),
          storeName: _storeController.text.trim(),
          serialNumber: _serialController.text.trim(),
          notes: _notesController.text.trim(),
          receiptPath: activeReceipt,
          createdAt: existing.createdAt,
          updatedAt: now,
        );
        await appState.updateWarranty(updated);
        _pendingReceiptFile = null;
        if (!mounted) return;
        Navigator.of(context).pop(updated);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        'Could not save the warranty. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final effectiveReceipt = _effectiveReceipt();
    final receiptPath = effectiveReceipt == null
        ? ''
        : _receipts.pathFor(effectiveReceipt);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          existing != null
              ? 'Edit Warranty'
              : (_isFromScan ? 'Review Receipt' : 'Add Warranty'),
        ),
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
                _buildReceiptSection(effectiveReceipt, receiptPath),
                if (_isFromScan) ...<Widget>[
                  const SizedBox(height: 14),
                  _buildOcrInfo(),
                ],
                if (existing == null && !_isFromScan) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.accent,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tip: Use the Scan tab to read a receipt with OCR and fill these details automatically.',
                            style: TextStyle(
                              color: Color(0xFF075985),
                              fontSize: 12.5,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                const _FormSectionTitle(
                  icon: Icons.inventory_2_outlined,
                  title: 'Product details',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _productController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  maxLength: 90,
                  decoration: const InputDecoration(
                    labelText: 'Product name *',
                    hintText: 'e.g. 55 inch Crystal UHD Smart TV',
                    prefixIcon: Icon(Icons.shopping_bag_outlined),
                    counterText: '',
                  ),
                  validator: Validators.productName,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _brandController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Brand name *',
                    hintText: 'e.g. Samsung',
                    prefixIcon: Icon(Icons.sell_outlined),
                    counterText: '',
                  ),
                  validator: Validators.brand,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(CategoryVisuals.iconFor(_category)),
                  ),
                  items: AppConstants.categories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Purchase price *',
                    hintText: 'e.g. 58999',
                    prefixText: '₹ ',
                    prefixIcon: Icon(Icons.currency_rupee_rounded),
                  ),
                  validator: Validators.price,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _storeController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Store name',
                    hintText: 'e.g. Reliance Digital',
                    prefixIcon: Icon(Icons.storefront_outlined),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _serialController,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Serial number / IMEI (optional)',
                    hintText: 'e.g. 359876543210987',
                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 22),
                const _FormSectionTitle(
                  icon: Icons.event_available_outlined,
                  title: 'Purchase & warranty period',
                ),
                const SizedBox(height: 12),
                _DateField(
                  label: 'Purchase date *',
                  value: AppDates.formatDate(_purchaseDate),
                  icon: Icons.calendar_month_rounded,
                  onTap: _pickPurchaseDate,
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Warranty duration *',
                          hintText: 'e.g. 1',
                          prefixIcon: Icon(Icons.timelapse_rounded),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Duration is required';
                          final number = int.tryParse(text);
                          if (number == null) return 'Enter a whole number';
                          if (number < 1) return 'Must be at least 1';
                          final months =
                              _unit == 'Years' ? number * 12 : number;
                          if (months > 600) {
                            return _unit == 'Years'
                                ? 'Maximum 50 years'
                                : 'Maximum 600 months';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _unit,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: 'Months',
                            child: Text('Months'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'Years',
                            child: Text('Years'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _unit = value;
                            _expiryError = null;
                          });
                          _recalculateExpiry();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DateField(
                  label: 'Warranty expiry date',
                  value: AppDates.formatDate(_expiryDate),
                  icon: _manualExpiry
                      ? Icons.edit_calendar_rounded
                      : Icons.event_available_rounded,
                  helperText: _manualExpiry
                      ? 'Custom expiry date selected. Tap to change.'
                      : 'Calculated automatically from purchase date + duration.',
                  onTap: _pickExpiryDate,
                  errorText: _expiryError,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Set expiry date manually',
                              style: TextStyle(
                                color: AppColors.textDark,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Override the auto-calculated date.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _manualExpiry,
                        onChanged: _saving ? null : _toggleManualExpiry,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const _FormSectionTitle(
                  icon: Icons.notes_rounded,
                  title: 'Notes (optional)',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Extended warranty activated online. Invoice in the name of...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.warning,
                        size: 19,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'We will remind you 30 days before expiry, 7 days before expiry and on the expiry date at 9:00 AM.',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 12.5,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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
              label: existing != null
                  ? 'Update Warranty'
                  : (_isFromScan ? 'Confirm & Save Warranty' : 'Save Warranty'),
              icon: Icons.check_circle_outline_rounded,
              loading: _saving,
              onPressed: _save,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOcrInfo() {
    final rawText = widget.rawReceiptText?.trim() ?? '';
    final failed = widget.ocrError != null;
    final banner = Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: failed ? AppColors.warningBg : AppColors.successBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            failed
                ? Icons.info_outline_rounded
                : Icons.auto_awesome_rounded,
            color: failed ? AppColors.warning : AppColors.success,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              failed
                  ? "We couldn't read text from this receipt automatically. Please type the details below — your photo is still attached."
                  : 'We read your receipt on this device and filled in what we found. Please check every field before saving.',
              style: TextStyle(
                color: failed ? AppColors.warning : AppColors.success,
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (rawText.isEmpty) return banner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        banner,
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              collapsedShape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
              leading: const Icon(
                Icons.text_snippet_outlined,
                color: AppColors.primary,
                size: 21,
              ),
              title: const Text(
                'View scanned text',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    rawText,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptSection(String? effectiveReceipt, String receiptPath) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Receipt',
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (effectiveReceipt != null)
              TextButton(
                onPressed: _pickingReceipt || _saving ? null : _showReceiptSheet,
                child: const Text('Change'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (effectiveReceipt == null)
          AppCard(
            onTap: _pickingReceipt || _saving ? null : _showReceiptSheet,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _pickingReceipt
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Attach receipt (optional)',
                        style: TextStyle(
                          color: AppColors.textDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Take a photo or choose one from your gallery.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ],
            ),
          )
        else
          Stack(
            children: <Widget>[
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReceiptViewerScreen(
                        receiptFile: effectiveReceipt,
                        title: 'Receipt preview',
                      ),
                    ),
                  );
                },
                child: ReceiptImageView(
                  path: receiptPath,
                  height: 176,
                  fit: BoxFit.cover,
                  borderRadius: 16,
                  backgroundColor: AppColors.primaryLight,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Row(
                  children: <Widget>[
                    _ReceiptActionButton(
                      tooltip: 'Change receipt',
                      icon: Icons.swap_horiz_rounded,
                      onTap:
                          _pickingReceipt || _saving ? null : _showReceiptSheet,
                    ),
                    const SizedBox(width: 8),
                    _ReceiptActionButton(
                      tooltip: 'Remove receipt',
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      onTap: _saving ? null : _removeReceipt,
                    ),
                  ],
                ),
              ),
              if (_pickingReceipt)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.textDark.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: AppColors.primary, size: 17),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.helperText,
    this.errorText,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final String? helperText;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(icon),
              suffixIcon: const Icon(Icons.expand_more_rounded),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: hasError ? AppColors.danger : AppColors.border,
                  width: hasError ? 1.2 : 1,
                ),
              ),
            ),
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else if (helperText != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: Text(
              helperText!,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }
}

class _ReceiptActionButton extends StatelessWidget {
  const _ReceiptActionButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.color = AppColors.textDark,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, color: color, size: 21),
      ),
    );
  }
}
