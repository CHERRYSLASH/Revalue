import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData? icon;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.icon,
    required this.controller,
    this.isPassword = false,
    this.keyboardType,
    this.maxLines = 1,
    this.inputFormatters,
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
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon, size: AppSizes.iconMd),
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

/// For logging out and removing things. Fills the available width.
class DestructiveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const DestructiveButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.surface, foregroundColor: AppColors.error),
        child: Text(label),
      ),
    );
  }
}

/// A person's initial in a circle, or a person icon if [name] is empty.
class InitialAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

  const InitialAvatar(this.name, {super.key, required this.size, this.color = AppColors.surface});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: color,
        foregroundColor: AppColors.textPrimary,
        child: name.isEmpty
            ? Icon(Icons.person_outline, size: size * 0.45)
            : Text(
                name.characters.first.toUpperCase(),
                style: AppText.title.copyWith(fontSize: size * 0.4),
                textScaler: TextScaler.noScaling,
              ),
      ),
    );
  }
}

/// A colored dot with a few words, such as "Reserved for Sam".
class StatusLine extends StatelessWidget {
  final Color color;
  final String text;

  const StatusLine(this.color, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Switches between parts of a screen.
class PillTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int>? onSelect;

  const PillTabs({super.key, required this.labels, required this.selected, this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
      child: Material(
        color: AppColors.surface,
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Row(
            children: [
              for (final (index, label) in labels.indexed)
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: index == selected,
                    child: Ink(
                      decoration: ShapeDecoration(
                        color: index == selected ? AppColors.selected : null,
                        shape: const StadiumBorder(),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: onSelect == null ? null : () => onSelect!(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: AppText.label.copyWith(
                              color: index == selected ? null : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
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

/// A yes-or-no question to ask before doing something.
class Question {
  final String title;
  final String text;
  final String no;
  final String yes;
  final bool isDestructive;

  const Question({
    required this.title,
    required this.text,
    required this.no,
    required this.yes,
    this.isDestructive = false,
  });

  /// True only if the user chose [yes].
  Future<bool> ask(BuildContext context) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: AppText.heading),
        content: Text(text, style: AppText.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(no)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: isDestructive ? TextButton.styleFrom(foregroundColor: AppColors.error) : null,
            child: Text(yes),
          ),
        ],
      ),
    );
    return answer ?? false;
  }
}

/// Slides up a list to pick from. Each option is its value, an optional icon and its text.
Future<T?> askToChoose<T>(BuildContext context, List<(T, IconData?, String)> options) {
  return showModalBottomSheet<T>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, icon, label) in options)
            ListTile(
              leading: icon == null ? null : Icon(icon),
              title: Text(label, style: AppText.body),
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    ),
  );
}

/// Stops at [max] characters, counted like the server does: one emoji or Hindi letter can be several.
TextInputFormatter maxLength(int max) => TextInputFormatter.withFunction((before, after) {
      if (after.text.runes.length <= max) return after;
      if (before.text.runes.length == max) return before;
      final kept = StringBuffer();
      var count = 0;
      for (final character in after.text.characters) {
        count += character.runes.length;
        if (count > max) break;
        kept.write(character);
      }
      return TextEditingValue(text: '$kept', selection: TextSelection.collapsed(offset: kept.length));
    });

/// Closes the page of [context], unless it is no longer on top: that would close another page.
void closePage<T>(BuildContext context, [T? result]) {
  if (ModalRoute.isCurrentOf(context) ?? false) Navigator.pop(context, result);
}

/// For screens whose buttons wait for the server.
mixin BusyState<T extends StatefulWidget> on State<T> {
  /// Turn buttons off while this is true, so nothing is sent twice.
  bool isBusy = false;

  /// Runs [action] and returns whether it worked. If not, it shows why.
  Future<bool> run(Future<void> Function() action) async {
    setState(() => isBusy = true);
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) showAppMessage(context, '$e', status: AppColors.error);
      return false;
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }
}

/// Shows a snackbar. Pass the `error` or `success` color as [status] to add a dot in it.
void showAppMessage(
  BuildContext context,
  String text, {
  Color? status,
  Duration duration = const Duration(seconds: 4),
}) {
  // Replaces an older message instead of waiting for it.
  ScaffoldMessenger.of(context)..clearSnackBars()..showSnackBar(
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

/// `₹649`, `₹89.99` or, with commas the Indian way, `₹1,20,000`.
String formatPrice(double price) {
  final [rupees, ...paise] = price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2).split('.');
  final grouped = rupees.replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+\d$)'), (match) => '${match[1]},');
  return ['₹$grouped', ...paise].join('.');
}

/// The price, with the original price crossed out before it if it was higher.
class ItemPrice extends StatelessWidget {
  final double price;
  final double? originalPrice;

  /// For the item's own page.
  final bool large;

  const ItemPrice({super.key, required this.price, this.originalPrice, this.large = false});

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
          Text(formatPrice(price), style: large ? AppText.title.copyWith(fontSize: 30) : AppText.heading),
          if (showOriginal)
            Text(
              formatPrice(original),
              style: AppText.caption.copyWith(
                fontSize: large ? 15 : null,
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
