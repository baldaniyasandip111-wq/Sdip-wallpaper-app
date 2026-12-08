import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/wallpaper.dart';
import '../services/wallpaper_platform.dart';

class WallpaperDetailScreen extends StatefulWidget {
  const WallpaperDetailScreen({
    super.key,
    required this.wallpaper,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.onApplied,
  });

  final Wallpaper wallpaper;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onApplied;

  @override
  State<WallpaperDetailScreen> createState() => _WallpaperDetailScreenState();
}

class _WallpaperDetailScreenState extends State<WallpaperDetailScreen> {
  bool _applying = false;
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
  }

  Future<void> _apply(String target) async {
    if (_applying) return;
    setState(() => _applying = true);
    try {
      final response = await http
          .get(Uri.parse(widget.wallpaper.imageUrl))
          .timeout(const Duration(seconds: 45));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw Exception('Wallpaper download failed.');
      }
      await WallpaperPlatform.apply(
        imageBytes: Uint8List.fromList(response.bodyBytes),
        target: target,
      );
      widget.onApplied?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (target) {
            'home' => 'Home screen wallpaper updated.',
            'lock' => 'Lock screen wallpaper updated.',
            _ => 'Home and lock screen wallpapers updated.',
          }),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not set wallpaper: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallpaper = widget.wallpaper;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(statusBarColor:Colors.transparent,statusBarIconBrightness:Brightness.light,systemNavigationBarColor:Colors.transparent,systemNavigationBarIconBrightness:Brightness.light),
      child: Scaffold(
      backgroundColor:Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: wallpaper.imageUrl,
              width: double.infinity,height: double.infinity,
              fit: BoxFit.cover,alignment: Alignment.center,
              placeholder: (_, __) => const ColoredBox(color: Colors.black,child: Center(child: CircularProgressIndicator())),
              errorWidget: (_, __, ___) => const ColoredBox(color: Colors.black,child: Center(child: Icon(Icons.broken_image_outlined))),
            ),
          ),
          Positioned(
            top:0,left:0,right:0,height:210,
            child:IgnorePointer(child:DecoratedBox(
              decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x99000000),Color(0x33000000),Colors.transparent])),
            )),
          ),
          // Keep the wallpaper visible across the entire display. The previous
          // tall, nearly-opaque bottom scrim made most of portrait previews
          // look like a black empty area.
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 230,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x33000000),
                      Color(0x77000000),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  _RoundAction(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  _RoundAction(
                    icon: _isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    onTap: () {
                      setState(() => _isFavorite = !_isFavorite);
                      widget.onToggleFavorite();
                    },
                    iconColor: _isFavorite
                        ? const Color(0xFFFF8DAA)
                        : Colors.white,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 28,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wallpaper.category.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFD0C6FF),
                      letterSpacing: 2,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    wallpaper.title,
                    style: const TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.5,
                    ),
                  ),
                  if ((wallpaper.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      wallpaper.description!,
                      style: const TextStyle(color: Color(0xFFD5D5E0)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (_applying)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: _ApplyButton(
                            label: 'Home screen',
                            icon: Icons.home_rounded,
                            onTap: () => _apply('home'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ApplyButton(
                            label: 'Lock screen',
                            icon: Icons.lock_rounded,
                            onTap: () => _apply('lock'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _apply('both'),
                        icon: const Icon(Icons.phone_android_rounded),
                        label: const Text('Set on both screens'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: .45)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.onTap,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x77090B16),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: iconColor),
      ),
    );
  }
}

class _ApplyButton extends StatelessWidget {
  const _ApplyButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    );
  }
}
