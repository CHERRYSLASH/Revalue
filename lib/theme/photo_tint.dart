import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Builds with a dark color taken from the photo at [url], safe behind white text.
///
/// Uses `AppColors.surface` until the photo has loaded, or if it cannot be read.
class PhotoTint extends StatefulWidget {
  final String url;
  final Widget Function(BuildContext context, Color tint) builder;

  const PhotoTint({super.key, required this.url, required this.builder});

  @override
  State<PhotoTint> createState() => _PhotoTintState();
}

class _PhotoTintState extends State<PhotoTint> {
  static final _known = <String, Color>{};

  ImageStream? _stream;
  late final _listener = ImageStreamListener(_onPhoto, onError: (_, _) {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void didUpdateWidget(PhotoTint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) _listen();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  void _listen() {
    _stream?.removeListener(_listener);
    _stream = null;
    if (widget.url.isEmpty || _known.containsKey(widget.url)) return;
    // The same provider that ItemPhoto uses, so the photo is downloaded once.
    _stream = NetworkImage(widget.url).resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  Future<void> _onPhoto(ImageInfo info, bool _) async {
    final url = widget.url;
    try {
      final tint = await _tintOf(info.image);
      if (tint != null) _known[url] = tint;
    } catch (_) {
      // Some browsers refuse to read pixels from other sites. The card stays grey.
    } finally {
      info.dispose();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _known[widget.url] ?? AppColors.surface);
}

Future<Color?> _tintOf(ui.Image photo) async {
  const side = 24;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    photo,
    Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
    const Rect.fromLTWH(0, 0, side * 1.0, side * 1.0),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  final small = await picture.toImage(side, side);
  picture.dispose();
  final bytes = await small.toByteData();
  small.dispose();
  return bytes == null ? null : tintFromPixels(bytes.buffer.asUint8List());
}

/// The main color of RGBA pixels, made dark enough that `AppColors.textSecondary` is easy to read on it.
///
/// Colorful pixels count far more than grey ones, so a white wall does not wash out the item.
/// When few pixels are colorful the tint stays near grey, so a white shirt does not take
/// the color of the wearer's skin.
Color tintFromPixels(List<int> rgba) {
  var (red, green, blue, total, colorfulCount) = (0.0, 0.0, 0.0, 0.0, 0);
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final (r, g, b) = (rgba[i], rgba[i + 1], rgba[i + 2]);
    final most = r > g ? (r > b ? r : b) : (g > b ? g : b);
    final least = r < g ? (r < b ? r : b) : (g < b ? g : b);
    final colorful = (most - least) / 255;
    final weight = 0.001 + colorful * colorful;
    if (colorful > 0.08) colorfulCount++;
    red += r * weight;
    green += g * weight;
    blue += b * weight;
    total += weight;
  }
  if (total == 0) return AppColors.surface;

  final average = HSLColor.fromColor(
    Color.fromARGB(255, (red / total).round(), (green / total).round(), (blue / total).round()),
  );
  final colorfulShare = colorfulCount / (rgba.length ~/ 4);
  var tint = average
      .withSaturation((average.saturation * 3).clamp(0, 0.42) * ((colorfulShare - 0.1) * 5).clamp(0, 1))
      .withLightness((average.lightness * 0.65).clamp(0.18, 0.32));
  while (_contrast(AppColors.textSecondary, tint.toColor()) < 4.5) {
    tint = tint.withLightness(tint.lightness - 0.01);
  }
  return tint.toColor();
}

double _contrast(Color light, Color dark) =>
    (light.computeLuminance() + 0.05) / (dark.computeLuminance() + 0.05);
