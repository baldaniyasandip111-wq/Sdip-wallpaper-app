import 'dart:async';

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
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
    if (widget.wallpaper.category.toLowerCase() == 'live') {
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String get _liveTime {
    final hour = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    return '$hour:${_now.minute.toString().padLeft(2, '0')}';
  }

  String get _liveDate {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return '${weekdays[_now.weekday - 1]}, ${_now.day} ${months[_now.month - 1]}';
  }

  Future<void> _showApplyOptions() async {
    if (_applying) return;

    final target = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * .76,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set wallpaper',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose where you want this wallpaper to appear.',
                  style: TextStyle(
                    color: Theme.of(sheetContext)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: .68),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                _ApplyDestinationTile(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Live wallpaper',
                  subtitle: 'Real-time clock, date and motion effect',
                  onTap: () => Navigator.pop(sheetContext, 'live'),
                ),
                const SizedBox(height: 8),
                _ApplyDestinationTile(
                  icon: Icons.home_rounded,
                  title: 'Home screen',
                  subtitle: 'Set only on your home screen',
                  onTap: () => Navigator.pop(sheetContext, 'home'),
                ),
                const SizedBox(height: 8),
                _ApplyDestinationTile(
                  icon: Icons.lock_rounded,
                  title: 'Lock screen',
                  subtitle: 'Set only on your lock screen',
                  onTap: () => Navigator.pop(sheetContext, 'lock'),
                ),
                const SizedBox(height: 8),
                _ApplyDestinationTile(
                  icon: Icons.phone_android_rounded,
                  title: 'Both screens',
                  subtitle: 'Use this wallpaper on both screens',
                  onTap: () => Navigator.pop(sheetContext, 'both'),
                ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (target != null && mounted) {
      await _apply(target);
    }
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

      if (target == 'live') {
        await WallpaperPlatform.applyLive(
          imageBytes: Uint8List.fromList(response.bodyBytes),
        );
      } else {
        await WallpaperPlatform.apply(
          imageBytes: Uint8List.fromList(response.bodyBytes),
          target: target,
        );
      }

      widget.onApplied?.call();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (target) {
            'live' => 'Choose Apply on the Android live wallpaper preview.',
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
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Use the complete available screen area for the image. BoxFit.cover
            // fills the portrait preview without leaving unused black space.
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return CachedNetworkImage(
                    imageUrl: wallpaper.imageUrl,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                    fadeInDuration: const Duration(milliseconds: 180),
                    placeholder: (_, __) => const ColoredBox(
                      color: Colors.black,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (_, __, ___) => const ColoredBox(
                      color: Colors.black,
                      child: Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 34,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (wallpaper.category.toLowerCase() == 'live')
              Positioned(
                top: MediaQuery.of(context).size.height * .19,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      Text(
                        _liveDate,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _liveTime,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 86,
                          height: 1.0,
                          fontWeight: FontWeight.w200,
                          letterSpacing: -3,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 16)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 190,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: .58),
                        Colors.black.withValues(alpha: .16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 340,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: .28),
                        Colors.black.withValues(alpha: .72),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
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
                      iconColor: _isFavorite
                          ? const Color(0xFFFF8DAA)
                          : Colors.white,
                      onTap: () {
                        setState(() => _isFavorite = !_isFavorite);
                        widget.onToggleFavorite();
                      },
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 22,
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.5,
                          color: Colors.white,
                        ),
                      ),
                      if ((wallpaper.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          wallpaper.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD5D5E0),
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _applying ? null : _showApplyOptions,
                          icon: _applying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.wallpaper_rounded),
                          label: Text(
                            _applying ? 'Applying wallpaper...' : 'Set wallpaper',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(context).colorScheme.onPrimary,
                            disabledBackgroundColor:
                                Theme.of(context).colorScheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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

class _ApplyDestinationTile extends StatelessWidget {
  const _ApplyDestinationTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(17),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .16),
          child: Icon(icon, color: colors.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
