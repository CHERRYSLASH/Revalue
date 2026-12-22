import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_event.dart';

typedef PickPhotos = Future<List<XFile>> Function(ImageSource source, int limit);

/// Asks the phone for photos, shrunk so they upload quickly.
// shortcut: photos are lost if Android closes the app while the camera is open; add retrieveLostData if it happens.
Future<List<XFile>> _pickFromPhone(ImageSource source, int limit) async {
  final picker = ImagePicker();
  const side = 1600.0;
  // The gallery cannot be asked for several photos with a limit of one.
  if (source == ImageSource.camera || limit == 1) {
    final photo = await picker.pickImage(source: source, maxWidth: side, maxHeight: side);
    return [?photo];
  }
  return picker.pickMultiImage(maxWidth: side, maxHeight: side, limit: limit);
}

/// The form for selling an item. Closes with `true` once it is listed.
class SellScreen extends StatefulWidget {
  final PickPhotos pickPhotos;

  const SellScreen({super.key, this.pickPhotos = _pickFromPhone});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  // The same limits and conditions as the server's.
  static const _maxPhotos = 5;
  static const _conditions = ['New with tags', 'Like new', 'Good', 'Well loved'];
  static const _sizes = ['XS', 'S', 'M', 'L', 'XL'];

  final _name = TextEditingController();
  final _price = TextEditingController();
  final _originalPrice = TextEditingController();
  final _description = TextEditingController();
  final List<Uint8List> _photos = [];
  String? _size;
  String? _condition;
  bool _isSending = false;

  @override
  void dispose() {
    for (final controller in [_name, _price, _originalPrice, _description]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showError(String text) => showAppMessage(context, text, status: AppColors.error);

  Future<void> _addPhotos() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (source, icon, label) in [
              (ImageSource.camera, Icons.photo_camera_outlined, 'Take a photo'),
              (ImageSource.gallery, Icons.photo_library_outlined, 'Choose from your photos'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label, style: AppText.body),
                onTap: () => Navigator.pop(context, source),
              ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final room = _maxPhotos - _photos.length;
      final files = await widget.pickPhotos(source, room);
      // Some phones ignore the limit.
      final photos = await Future.wait(files.take(room).map((file) => file.readAsBytes()));
      if (mounted) setState(() => _photos.addAll(photos));
    } on PlatformException {
      if (mounted) _showError('Could not open your photos. Check the app\'s permissions.');
    }
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final price = int.tryParse(_price.text);
    final condition = _condition;
    if (_photos.isEmpty) return _showError('Add at least one photo');
    if (name.isEmpty) return _showError('Give your item a name');
    if (price == null) return _showError('Set a price');
    if (condition == null) return _showError('Choose the condition');

    setState(() => _isSending = true);
    final products = context.read<ProductBloc>();
    try {
      await products.repository.remoteDataSource.addProduct(
        name: name,
        price: price,
        originalPrice: int.tryParse(_originalPrice.text),
        size: _size,
        condition: condition,
        description: _description.text.trim(),
        photos: _photos,
      );
      products.add(LoadProducts());
      if (!mounted) return;
      showAppMessage(context, 'Item listed', status: AppColors.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showError('$e');
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)];

    return Scaffold(
      appBar: AppBar(title: const Text('Sell an item'), titleSpacing: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            _buildPhotos(),
            AppTextField(
              label: 'Name',
              hint: 'For example, linen shirt',
              controller: _name,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Price in ₹',
                    hint: '0',
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                  ),
                ),
                Expanded(
                  child: AppTextField(
                    label: 'Price when new',
                    hint: 'Optional',
                    controller: _originalPrice,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                  ),
                ),
              ],
            ),
            _buildChoices('Size, if it has one', _sizes, _size, (size) => _size = size),
            _buildChoices('Condition', _conditions, _condition, (condition) => _condition = condition),
            AppTextField(
              label: 'Description',
              hint: 'Anything a buyer should know?',
              controller: _description,
              maxLines: 3,
              inputFormatters: [LengthLimitingTextInputFormatter(1000)],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        // Keeps the button above the keyboard.
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
          child: PrimaryButton(label: 'List item', onPressed: _submit, isLoading: _isSending),
        ),
      ),
    );
  }

  Widget _buildPhotos() {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size((box.maxWidth - 2 * AppSpacing.sm) / 3, 106);

        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (index, photo) in _photos.indexed)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: SizedBox.fromSize(
                  size: size,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        photo,
                        fit: BoxFit.cover,
                        cacheWidth: 400,
                        semanticLabel: 'Photo ${index + 1}',
                        errorBuilder: (_, _, _) => const ItemPhoto(''),
                      ),
                      Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          tooltip: 'Remove photo ${index + 1}',
                          onPressed: () => setState(() => _photos.removeAt(index)),
                          icon: const CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            child: Icon(Icons.close, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_photos.length < _maxPhotos)
              SizedBox.fromSize(
                size: size,
                child: TextButton(
                  onPressed: _addPhotos,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      spacing: 6,
                      children: [Icon(Icons.photo_camera_outlined, size: 26), Text('Add photo')],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Choosing the selected one again clears it.
  Widget _buildChoices(String label, List<String> options, String? selected, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(fontWeight: FontWeight.w400)),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 6,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(option),
                selected: option == selected,
                onSelected: (on) => setState(() => onChanged(on ? option : null)),
                showCheckmark: false,
                backgroundColor: AppColors.surface,
                selectedColor: AppColors.primary,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                labelStyle: AppText.label.copyWith(
                  color: option == selected ? AppColors.onPrimary : AppColors.textSecondary,
                  fontWeight: option == selected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
