import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';

class ClothingFormPage extends StatefulWidget {
  const ClothingFormPage({super.key, required this.api, this.item});

  final ApiClient api;
  final Map<String, dynamic>? item;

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
    'fair': 'Fair',
  };

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _exchangeMethods = <String>{};

  XFile? _photo;
  Uint8List? _photoBytes;
  String? _type;
  String? _size;
  String? _condition;
  String? _error;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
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
      _photo = photo;
      _photoBytes = bytes;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo == null && widget.item == null) {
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
      await widget.api.request(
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
        photo: _photo,
        photoFieldName: 'new_image',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.item == null
                ? 'Item added to your wardrobe.'
                : 'Item updated.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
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
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 20, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Back',
                      ),
                      Expanded(
                        child: Text(
                          widget.item == null ? 'Add new item' : 'Edit item',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Text(
                          'Thoughtfully listed. Ready for their next chapter.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SwapifyColors.muted,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('Add your item’s best picture *'),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _isSubmitting ? null : _pickPhoto,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 150,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F4F4),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _photo == null
                                    ? SwapifyColors.primary
                                    : SwapifyColors.border,
                                style: BorderStyle.solid,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _photoBytes != null
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.memory(
                                        _photoBytes!,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        right: 8,
                                        top: 8,
                                        child: IconButton.filledTonal(
                                          onPressed: _pickPhoto,
                                          icon: const Icon(Icons.edit_outlined),
                                          tooltip: 'Change photo',
                                        ),
                                      ),
                                    ],
                                  )
                                : (widget.item?['image_url']
                                          ?.toString()
                                          .isNotEmpty ??
                                      false)
                                ? Image.network(
                                    widget.item!['image_url'].toString(),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.checkroom_outlined,
                                      color: SwapifyColors.muted,
                                      size: 36,
                                    ),
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        color: SwapifyColors.primary,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Add photo',
                                        style: TextStyle(
                                          color: SwapifyColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Satu foto utama · JPG, PNG, atau WebP, maksimal 5 MB.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildLabel(
                          widget.item == null ? 'Name your item *' : 'Name *',
                        ),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _nameController,
                          maxLength: 150,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _fieldDecoration('Item name'),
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
                                  DropdownButtonFormField<String>(
                                    initialValue: _type,
                                    isExpanded: true,
                                    decoration: _fieldDecoration('Select'),
                                    items: _categories.entries
                                        .map(
                                          (entry) => DropdownMenuItem(
                                            value: entry.key,
                                            child: Text(entry.value),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: _isSubmitting
                                        ? null
                                        : (value) =>
                                              setState(() => _type = value),
                                    validator: (value) => value == null
                                        ? 'Choose a category.'
                                        : null,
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
                                  DropdownButtonFormField<String>(
                                    initialValue: _size,
                                    isExpanded: true,
                                    decoration: _fieldDecoration('Select'),
                                    items: _sizes
                                        .map(
                                          (size) => DropdownMenuItem(
                                            value: size,
                                            child: Text(size.toUpperCase()),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: _isSubmitting
                                        ? null
                                        : (value) =>
                                              setState(() => _size = value),
                                    validator: (value) =>
                                        value == null ? 'Choose a size.' : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildLabel('Condition *'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String>(
                          initialValue: _condition,
                          isExpanded: true,
                          decoration: _fieldDecoration(
                            'How has it been loved?',
                          ),
                          items: _conditions.entries
                              .map(
                                (entry) => DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (value) => setState(() => _condition = value),
                          validator: (value) =>
                              value == null ? 'Choose a condition.' : null,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F5F0),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '✨ A little guide to being honest',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'New: never worn.\nLike new: barely worn, no visible flaws.\nGood: gently worn, minor signs of use.\nFair: visible wear, still plenty of life left.',
                                style: TextStyle(fontSize: 10, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildLabel('Tell the item’s story *'),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: _descriptionController,
                          minLines: 4,
                          maxLines: 7,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _fieldDecoration(
                            'Fabric, fit, little flaws, why you loved it…',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Description is required.'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        _buildLabel('Choose your swapping methods *'),
                        const SizedBox(height: 3),
                        Text(
                          'Choose one or both methods.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SwapifyColors.muted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _exchangeCard(
                          value: 'meetup',
                          title: 'Meet nearby',
                          subtitle:
                              'Arrange a handover in a safe, public place.',
                          icon: Icons.people_outline,
                        ),
                        const SizedBox(height: 8),
                        _exchangeCard(
                          value: 'delivery',
                          title: 'Send a package',
                          subtitle: 'Agree on delivery. Each partner covers their own shipping.',
                          icon: Icons.local_shipping_outlined,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: SwapifyColors.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: SwapifyColors.muted,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Your exact address stays private. Agree on a handover after matching.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: SwapifyColors.muted,
                                  ),
                                ),
                              ),
                            ],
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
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
                              widget.item == null ? 'Add item' : 'Save changes',
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFFF7F4F4),
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: SwapifyColors.primary),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _exchangeCard({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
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
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? SwapifyColors.primary : SwapifyColors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Icon(icon, color: SwapifyColors.primary, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10,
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

  Widget _buildLabel(String label) => Text(
    label,
    style: Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700),
  );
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
