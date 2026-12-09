import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/motion/app_motion.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/app_snackbar.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';

PageRoute<T> clothingFormRoute<T>(BuildContext context, WidgetBuilder builder) {
  final duration = AppMotion.duration(
    context,
    const Duration(milliseconds: 300),
  );
  return PageRouteBuilder<T>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).chain(CurveTween(curve: AppMotion.curve)).animate(animation),
          child: child,
        ),
  );
}

class ClothingFormPage extends StatefulWidget {
  const ClothingFormPage({
    super.key,
    required this.api,
    this.item,
    this.locationLabel,
    this.onEditLocation,
    this.onItemCreated,
  });

  final ApiClient api;
  final Map<String, dynamic>? item;
  final String? locationLabel;
  final VoidCallback? onEditLocation;
  final VoidCallback? onItemCreated;

  @override
  State<ClothingFormPage> createState() => _ClothingFormPageState();
}

class _ClothingFormPageState extends State<ClothingFormPage> {
  static const _categories = <String, String>{
    'top': 'Top',
    'bottom': 'Bottom',
    'dress': 'Dress',
    'outerwear': 'Outerwear',
    'footwear': 'Footwear',
    'bag': 'Bag',
    'accessory': 'Accessory',
    'other': 'Other',
  };
  static const _sizes = <String>['XS', 'S', 'M', 'L', 'XL', 'XXL', 'other'];
  static const _conditions = <String, String>{
    'new': 'New',
    'like_new': 'Like new',
    'good': 'Good',
    'fair': 'Well loved',
  };

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _exchangeMethods = <String>{};

  final _photos = <XFile>[];
  final _photoBytes = <Uint8List>[];
  String? _type;
  String? _size;
  String? _condition;
  String? _error;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      _exchangeMethods.add('meetup');
      return;
    }
    _nameController.text = item['name']?.toString() ?? '';
    _descriptionController.text = item['description']?.toString() ?? '';
    _type = item['type']?.toString();
    _size = item['size']?.toString();
    _condition = item['condition']?.toString();
    _exchangeMethods.addAll(
      (item['exchange_methods'] as List? ?? const []).whereType<String>(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_remainingPhotoSlots <= 0) return;
    final photo = await _picker.pickImage(source: ImageSource.gallery);
    if (photo == null || !mounted) return;
    final extension = photo.name.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      setState(() => _error = 'Pilih foto JPG, PNG, atau WebP.');
      return;
    }
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 5 * 1024 * 1024) {
      setState(() => _error = 'Ukuran foto maksimal 5 MB.');
      return;
    }
    setState(() {
      _photos.add(photo);
      _photoBytes.add(bytes);
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty && widget.item == null) {
      setState(() => _error = 'Tambahkan foto pakaian terlebih dahulu.');
      return;
    }
    if (_exchangeMethods.isEmpty) {
      setState(() => _error = 'Pilih setidaknya satu metode tukar.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final savedItem = await widget.api.request(
        widget.item == null ? 'POST' : 'PATCH',
        widget.item == null ? 'clothing/' : 'clothing/${widget.item!['uuid']}/',
        data: {
          'name': _nameController.text.trim(),
          'description': _descriptionController.text.trim(),
          'type': _type!,
          'size': _size!,
          'condition': _condition!,
          'exchange_methods': _exchangeMethods.toList(),
        },
        photo: _photos.isEmpty ? null : _photos.first,
        photos: _photos.skip(1).toList(),
        photoFieldName: 'new_image',
        photosFieldName: 'new_images',
      );
      if (!mounted) return;
      final savedPhotoCount = (savedItem['image_urls'] as List?)?.length;
      final expectedPhotoCount = _existingPhotoUrls.length + _photos.length;
      final apiSavedOnlyCover =
          _photos.isNotEmpty &&
          expectedPhotoCount > 1 &&
          (savedPhotoCount == null || savedPhotoCount < expectedPhotoCount);
      if (widget.item != null) {
        showAppMessage(
          context,
          apiSavedOnlyCover
              ? 'Item tersimpan, tetapi API aktif hanya menyimpan foto sampul. Perbarui backend agar semua foto tersimpan.'
              : 'Item updated.',
          kind: apiSavedOnlyCover
              ? AppMessageKind.info
              : AppMessageKind.success,
        );
        Navigator.of(context).pop(true);
      } else if (widget.onItemCreated != null) {
        widget.onItemCreated!.call();
      } else {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(
        () =>
            _error = 'Gagal menyimpan · HTTP ${error.status}\n${error.message}',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Tidak dapat menyimpan pakaian: $error');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Container(
              color: Colors.white,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.pop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFF6F4F4),
                            foregroundColor: const Color(0xFF191717),
                            fixedSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const CircleBorder(),
                          ),
                          icon: const Icon(Icons.chevron_left, size: 26),
                          tooltip: 'Back',
                        ),
                        Expanded(
                          child: Text(
                            widget.item == null ? 'Add new item' : 'Edit item',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF191717),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                        children: [
                          Text(
                            'Thoughtfully listed. Ready for their next chapter.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SwapifyColors.muted,
                            ),
                          ),
                          const SizedBox(height: 9),
                          _buildLabel('Add your goodies’ best pictures *'),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(child: _photoSlot(0)),
                              const SizedBox(width: 7),
                              Expanded(child: _photoSlot(1)),
                              const SizedBox(width: 7),
                              Expanded(child: _photoSlot(2)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Up to 3 photos · JPG, PNG, or WebP, max 5 MB each.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 13),
                          _buildLabel(
                            widget.item == null
                                ? 'Name the goodies *'
                                : 'Name *',
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(fontSize: 14),
                            maxLength: 150,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _fieldDecoration('Its name'),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Item name is required.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Category *'),
                                    const SizedBox(height: 7),
                                    _selectionField(
                                      value: _type,
                                      hint: 'Select',
                                      options: _categories.entries
                                          .map(
                                            (entry) => (entry.key, entry.value),
                                          )
                                          .toList(),
                                      validator: (value) => value == null
                                          ? 'Choose a category.'
                                          : null,
                                      onChanged: (value) => setState(() {
                                        _type = value;
                                        _error = null;
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Size *'),
                                    const SizedBox(height: 7),
                                    _selectionField(
                                      value: _size,
                                      hint: 'Select',
                                      options: _sizes
                                          .map(
                                            (size) =>
                                                (size, size.toUpperCase()),
                                          )
                                          .toList(),
                                      validator: (value) => value == null
                                          ? 'Choose a size.'
                                          : null,
                                      onChanged: (value) => setState(() {
                                        _size = value;
                                        _error = null;
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildLabel('Condition *'),
                          const SizedBox(height: 7),
                          _selectionField(
                            value: _condition,
                            hint: 'How has it been loved?',
                            options: _conditions.entries
                                .map((entry) => (entry.key, entry.value))
                                .toList(),
                            validator: (value) =>
                                value == null ? 'Choose a condition.' : null,
                            onChanged: (value) => setState(() {
                              _condition = value;
                              _error = null;
                            }),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F5F0),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFF4CE87),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset(
                                            'assets/images/onboarding/honesty_sparkles.png',
                                            width: 16,
                                            height: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          const Expanded(
                                            child: Text(
                                              'A little guide to being honest',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Text.rich(
                                        TextSpan(
                                          style: const TextStyle(
                                            fontSize: 11,
                                            height: 1.4,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: 'New: ',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: 'unworn, with no signs of use.\n',
                                            ),
                                            const TextSpan(
                                              text: 'Like new: ',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: 'barely worn, no visible flaws.\n',
                                            ),
                                            const TextSpan(
                                              text: 'Good: ',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: 'gently worn, minor signs of use.\n',
                                            ),
                                            const TextSpan(
                                              text: 'Well loved: ',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: 'visible wear, still plenty of life left.',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 4),
                                SizedBox(
                                  width: 68,
                                  height: 78,
                                  child: MascotMotion(
                                    style: MascotMotionStyle.hop,
                                    child: Image.asset(
                                      'assets/images/onboarding/goodies_mascot.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildLabel('Tell the goodie’s story'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _descriptionController,
                            onTapOutside: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            style: const TextStyle(fontSize: 14, height: 1.35),
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _fieldDecoration(
                              'Fabric, fit, little flaws, why you loved it…',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Description is required.'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          _buildLabel('Choose your swapping method *'),
                          const SizedBox(height: 6),
                          _exchangeCard(
                            value: 'meetup',
                            title: 'Meet nearby',
                            subtitle:
                                'Arrange a handover in a safe, public place.',
                          ),
                          const SizedBox(height: 8),
                          _exchangeCard(
                            value: 'delivery',
                            title: 'Send a package',
                            subtitle: 'Agree on delivery. Each partner covers their own shipping.',
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: widget.onEditLocation,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFCFAFA),
                                border: Border.all(color: SwapifyColors.border),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                    color: SwapifyColors.muted,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      widget.locationLabel?.trim().isNotEmpty ==
                                              true
                                          ? 'Listed in ${widget.locationLabel}. Your exact address stays private.'
                                          : 'Your exact address stays private. Agree on a handover after matching.',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: SwapifyColors.muted,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  if (widget.onEditLocation != null) ...[
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Update',
                                      style: TextStyle(
                                        color: SwapifyColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            _ErrorPanel(message: _error!),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: SwapifyColors.border),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                widget.item == null
                                    ? 'Add Item'
                                    : 'Save changes',
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoSlot(int index) {
    final existingPhotos = _existingPhotoUrls;
    final existingCount = existingPhotos.length;
    final newPhotoIndex = index - existingCount;
    final hasExistingPhoto = index < existingCount;
    final hasNewPhoto =
        newPhotoIndex >= 0 && newPhotoIndex < _photoBytes.length;
    final imageUrl = hasExistingPhoto ? existingPhotos[index] : '';
    final isCover = index == 0;
    final borderColor = isCover
        ? const Color(0xFFF08B95)
        : const Color(0xFFE2DCDD);

    return Semantics(
      button: true,
      label: (hasExistingPhoto || hasNewPhoto)
          ? 'Photo ${index + 1}'
          : 'Add photo ${index + 1}',
      child: InkWell(
        onTap: _isSubmitting || hasExistingPhoto
            ? null
            : hasNewPhoto
            ? () => setState(() {
                _photos.removeAt(newPhotoIndex);
                _photoBytes.removeAt(newPhotoIndex);
              })
            : _remainingPhotoSlots == 0
            ? null
            : _pickPhoto,
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(
          foregroundPainter: _DashedBorderPainter(
            color: borderColor,
            radius: 14,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: SizedBox(
              height: 108,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: const Color(0xFFF7F4F4),
                    child: hasNewPhoto
                        ? Image.memory(
                            _photoBytes[newPhotoIndex],
                            fit: BoxFit.cover,
                          )
                        : hasExistingPhoto
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.add_a_photo_outlined,
                              color: SwapifyColors.primary,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                size: 22,
                                color: SwapifyColors.primary,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Add photo',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: SwapifyColors.primary,
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (hasNewPhoto)
                    const Positioned(
                      top: 4,
                      right: 4,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: SwapifyColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  int get _remainingPhotoSlots {
    final existingCount = _existingPhotoUrls.length;
    return (3 - existingCount - _photos.length).clamp(0, 3).toInt();
  }

  List<String> get _existingPhotoUrls {
    final urls = (widget.item?['image_urls'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final cover = widget.item?['image_url']?.toString() ?? '';
    if (urls.isEmpty && cover.isNotEmpty) urls.add(cover);
    return urls;
  }

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFFF7F4F4),
    counterText: '',
    hintStyle: const TextStyle(fontSize: 14, color: Color(0xFFAA9FA0)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: SwapifyColors.primary),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _selectionField({
    required String? value,
    required String hint,
    required List<(String, String)> options,
    required String? Function(String?) validator,
    required ValueChanged<String?> onChanged,
  }) => FormField<String>(
    initialValue: value,
    validator: validator,
    builder: (field) => LayoutBuilder(
      builder: (context, constraints) {
        final selectedLabels = options
            .where((option) => option.$1 == field.value)
            .map((option) => option.$2)
            .toList();
        final selectedLabel = selectedLabels.isEmpty
            ? null
            : selectedLabels.first;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MenuAnchor(
              style: MenuStyle(
                backgroundColor: const WidgetStatePropertyAll(Colors.white),
                elevation: const WidgetStatePropertyAll(8),
                shadowColor: const WidgetStatePropertyAll(Colors.black12),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(vertical: 8),
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: SwapifyColors.border),
                  ),
                ),
              ),
              menuChildren: [
                for (final option in options)
                  SizedBox(
                    width: constraints.maxWidth,
                    child: MenuItemButton(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              field.didChange(option.$1);
                              onChanged(option.$1);
                            },
                      style: MenuItemButton.styleFrom(
                        foregroundColor: SwapifyColors.text,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        minimumSize: Size(constraints.maxWidth, 48),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.$2,
                              style: TextStyle(
                                fontSize: 14,
                                color: field.value == option.$1
                                    ? SwapifyColors.primary
                                    : SwapifyColors.text,
                                fontWeight: field.value == option.$1
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (field.value == option.$1)
                            const Icon(
                              Icons.check,
                              size: 18,
                              color: SwapifyColors.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
              builder: (context, controller, child) => InkWell(
                onTap: _isSubmitting
                    ? null
                    : () => controller.isOpen
                          ? controller.close()
                          : controller.open(),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 50),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F4F4),
                    borderRadius: BorderRadius.circular(24),
                    border: field.hasError
                        ? Border.all(color: Theme.of(context).colorScheme.error)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedLabel ?? hint,
                          style: TextStyle(
                            fontSize: 14,
                            color: selectedLabel == null
                                ? const Color(0xFFAA9FA0)
                                : SwapifyColors.text,
                          ),
                        ),
                      ),
                      Icon(
                        controller.isOpen
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 22,
                        color: SwapifyColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (field.errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 5),
                child: Text(
                  field.errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _exchangeCard({
    required String value,
    required String title,
    required String subtitle,
  }) {
    final selected = _exchangeMethods.contains(value);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
      child: InkWell(
        onTap: _isSubmitting
            ? null
            : () => setState(() {
                if (!_exchangeMethods.add(value)) {
                  _exchangeMethods.remove(value);
                }
                _error = null;
              }),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFBF4F5) : Colors.white,
            border: Border.all(
              color: selected ? SwapifyColors.primary : SwapifyColors.border,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? SwapifyColors.primary : SwapifyColors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SwapifyColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    const labelStyle = TextStyle(
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: SwapifyColors.primary,
    );
    final requiredMarkerIndex = label.lastIndexOf('*');
    if (requiredMarkerIndex == -1) {
      return Text(label, style: labelStyle);
    }

    return Text.rich(
      TextSpan(
        style: labelStyle,
        children: [
          TextSpan(text: label.substring(0, requiredMarkerIndex)),
          const TextSpan(
            text: '*',
            style: TextStyle(color: Color(0xFFD22E1D)),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 8) {
        canvas.drawPath(metric.extractPath(start, start + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: SelectableText(message),
    ),
  );
}
