import 'dart:ui';

import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType keyboardType;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(fontWeight: FontWeight.w400)),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: AppSizes.iconMd),
          ),
        ),
      ],
    );
  }
}

/// The one main action on a screen. Fills the available width.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  const PrimaryButton({super.key, required this.label, required this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            // Not onPrimary: a disabled button is not filled with primary.
            ? const SizedBox.square(
                dimension: AppSizes.iconLg,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      ),
    );
  }
}

/// Shows a snackbar. Pass the `error` or `success` color as [status] to add a dot in it.
void showAppMessage(
  BuildContext context,
  String text, {
  Color? status,
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          if (status != null) ...[
            Icon(Icons.circle, size: 10, color: status),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(child: Text(text)),
        ],
      ),
      duration: duration,
    ),
  );
}

/// `$45` or `$89.99`.
String formatPrice(double price) => '\$${price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2)}';

/// The price, with the original price crossed out before it if it was higher.
class ItemPrice extends StatelessWidget {
  final double price;
  final double? originalPrice;

  const ItemPrice({super.key, required this.price, this.originalPrice});

  @override
  Widget build(BuildContext context) {
    final original = originalPrice;
    final showOriginal = original != null && original > price;

    return Semantics(
      label: showOriginal
          ? '${formatPrice(price)}, originally ${formatPrice(original)}'
          : formatPrice(price),
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(formatPrice(price), style: AppText.heading),
          if (showOriginal)
            Text(
              formatPrice(original),
              style: AppText.caption.copyWith(
                color: AppColors.textSecondary,
                decoration: TextDecoration.lineThrough,
              ),
            ),
        ],
      ),
    );
  }
}

/// An item photo that fills its parent, with a hanger while loading or if it is missing.
class ItemPhoto extends StatelessWidget {
  final String url;

  const ItemPhoto(this.url, {super.key});

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(child: Icon(Icons.checkroom, size: 40, color: AppColors.outline));

    return ColoredBox(
      color: AppColors.surface,
      child: SizedBox.expand(
        child: url.isEmpty
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                // Portraits: keep faces and shoulders in short crops.
                alignment: const Alignment(0, -0.4),
                excludeFromSemantics: true,
                loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Fades [child] out towards [end], so a photo melts into the tinted card behind it.
class FadeOut extends StatelessWidget {
  final Alignment begin;
  final Alignment end;
  final Widget child;

  const FadeOut({super.key, required this.begin, required this.end, required this.child});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: LinearGradient(
        begin: begin,
        end: end,
        colors: const [Colors.white, Colors.transparent],
        stops: const [0.72, 1],
      ).createShader,
      child: child,
    );
  }
}

/// A faint glow in the photo's own colors. Put it behind a photo, in a `Stack` that does not clip.
class PhotoGlow extends StatelessWidget {
  final String url;

  const PhotoGlow(this.url, {super.key});

  @override
  Widget build(BuildContext context) {
    // Keeps the blur out of repaints elsewhere on the screen.
    return RepaintBoundary(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 34, sigmaY: 34, tileMode: TileMode.decal),
        child: url.isEmpty
            ? null
            : Image.network(
                url,
                fit: BoxFit.cover,
                color: const Color.fromRGBO(153, 153, 153, 0.75),
                colorBlendMode: BlendMode.modulate,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}
