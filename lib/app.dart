import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/wallpaper.dart';
import 'models/experience_config.dart';
import 'screens/home_screen.dart';
import 'screens/wallpaper_detail_screen.dart';
import 'services/ads_service.dart';
import 'services/font_loader_service.dart';
import 'services/wallpaper_repository.dart';

class LumoraApp extends StatefulWidget {
 const LumoraApp({super.key});
 @override State<LumoraApp> createState()=>_LumoraAppState();
}
class _LumoraAppState extends State<LumoraApp> {
 late ThemeData _theme;
 @override void initState(){
  super.initState();final d=ExperienceConfig.defaults();
  _theme=buildLumoraTheme(theme:d.themeById(d.defaultThemeId),font:d.fontById(d.defaultFontId),style:d.styleById(d.defaultStyleId));
 }
 void _updateTheme(ThemeData theme){if(mounted)setState(()=>_theme=theme);}
 @override Widget build(BuildContext context)=>MaterialApp(title:'Lumora Walls',debugShowCheckedModeBanner:false,theme:_theme,home:AppShell(onThemeChanged:_updateTheme));
}

class AppShell extends StatefulWidget {
  const AppShell({super.key,required this.onThemeChanged});
  final ValueChanged<ThemeData> onThemeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final WallpaperRepository _repository = WallpaperRepository();
  int _tab = 0;
  bool _loading = true;
  bool _adFree = false;
  bool _wasBackgrounded = false;
  String? _error;
  WallpaperCatalog _catalog = WallpaperCatalog.empty();
  ExperienceConfig _experience = ExperienceConfig.defaults();
  String? _selectedThemeId,_selectedFontId,_selectedStyleId;
  Set<String> _favorites = <String>{};
  NativeAd? _nativeAd;
  bool _nativeAdReady = false;
  bool _nativeAdListenerAttached = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitialData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nativeAd?.dispose();
    if (_nativeAdListenerAttached) {
      AdsService.instance.adsReady.removeListener(_prepareNativeAdIfNeeded);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      if (!_adFree) AdsService.instance.showAppOpenAd();
      unawaited(_refreshContent(showSpinner: false));
    }
  }

  Future<void> _loadInitialData() async {
    final preferences = await SharedPreferences.getInstance();
    final savedFavorites = preferences.getStringList('lumora_favorites') ?? [];
    final adFreeUntil = preferences.getInt('lumora_ad_free_until') ?? 0;
    _selectedThemeId=preferences.getString('lumora_theme_id');
    _selectedFontId=preferences.getString('lumora_font_id');
    _selectedStyleId=preferences.getString('lumora_style_id');
    if (mounted) {
      setState(() {
        _favorites = savedFavorites.toSet();
        _adFree = DateTime.now().millisecondsSinceEpoch < adFreeUntil;
      });
    }
    await _refreshContent(showSpinner: true);
  }

  Future<void> _refreshContent({required bool showSpinner}) async {
    if(showSpinner&&mounted)setState(()=>_loading=true);
    WallpaperCatalog? catalog;
    String? contentError;
    try{catalog=await _repository.fetchCatalog();}
    catch(_){
      catalog=await _repository.readCachedCatalog();
      contentError=catalog==null?'Could not reach the wallpaper catalogue. Check your internet and try again.':'Showing the last saved catalogue. Pull down to refresh.';
    }
    ExperienceConfig experience;
    try{experience=await _repository.fetchExperienceConfig();}
    catch(_){experience=await _repository.readCachedExperienceConfig()??ExperienceConfig.defaults();}
    final theme=experience.themeById(_selectedThemeId??experience.defaultThemeId);
    var font=experience.fontById(_selectedFontId??experience.defaultFontId);
    final style=experience.styleById(_selectedStyleId??experience.defaultStyleId);
    try{await FontLoaderService.ensureLoaded(font);}catch(_){font=experience.fontById('system');}
    if(!mounted)return;
    setState((){
      _catalog=catalog??WallpaperCatalog.empty();_experience=experience;
      _selectedThemeId=theme.id;_selectedFontId=font.id;_selectedStyleId=style.id;
      _loading=false;_error=contentError;
    });
    widget.onThemeChanged(buildLumoraTheme(theme:theme,font:font,style:style));
    _prepareNativeAdIfNeeded();
  }
  void _publishAppearance(){
    widget.onThemeChanged(buildLumoraTheme(
      theme:_experience.themeById(_selectedThemeId),
      font:_experience.fontById(_selectedFontId),
      style:_experience.styleById(_selectedStyleId),
    ));
  }
  Future<void> _saveAppearanceValue(String key,String value) async {
    final prefs=await SharedPreferences.getInstance();await prefs.setString(key,value);
  }
  void _selectTheme(ThemePreset theme){
    setState(()=>_selectedThemeId=theme.id);_publishAppearance();
    unawaited(_saveAppearanceValue('lumora_theme_id',theme.id));
  }
  Future<void> _selectFont(FontPreset font) async {
    try{await FontLoaderService.ensureLoaded(font);}
    catch(error){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not load ${font.name}: $error')));
      return;
    }
    if(!mounted)return;
    setState(()=>_selectedFontId=font.id);_publishAppearance();
    await _saveAppearanceValue('lumora_font_id',font.id);
  }
  void _selectStyle(AppStylePreset style){
    setState(()=>_selectedStyleId=style.id);_publishAppearance();
    unawaited(_saveAppearanceValue('lumora_style_id',style.id));
  }

  void _prepareNativeAdIfNeeded() {
    if (_adFree || _catalog.wallpapers.length < 4 || _nativeAd != null) {
      return;
    }
    if (!AdsService.instance.adsReady.value) {
      if (!_nativeAdListenerAttached) {
        AdsService.instance.adsReady.addListener(_prepareNativeAdIfNeeded);
        _nativeAdListenerAttached = true;
      }
      unawaited(AdsService.instance.initialize());
      return;
    }
    if (_nativeAdListenerAttached) {
      AdsService.instance.adsReady.removeListener(_prepareNativeAdIfNeeded);
      _nativeAdListenerAttached = false;
    }
    final ad = AdsService.instance.createNativeAd(
      onLoaded: () {
        if (mounted) setState(() => _nativeAdReady = true);
      },
      onFailed: () {
        if (mounted) setState(() => _nativeAdReady = false);
      },
    );
    if (ad == null) return;
    _nativeAd = ad;
    ad.load();
  }

  Future<void> _toggleFavorite(Wallpaper wallpaper) async {
    final next = Set<String>.from(_favorites);
    if (!next.add(wallpaper.id)) next.remove(wallpaper.id);
    setState(() => _favorites = next);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('lumora_favorites', next.toList());
  }

  Future<void> _openWallpaper(Wallpaper wallpaper) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WallpaperDetailScreen(
          wallpaper: wallpaper,
          isFavorite: _favorites.contains(wallpaper.id),
          onToggleFavorite: () => _toggleFavorite(wallpaper),
          onApplied: () {
            if (!_adFree) AdsService.instance.onWallpaperApplied();
          },
        ),
      ),
    );
  }

  Future<void> _grantAdFreeHour() async {
    final until = DateTime.now().add(const Duration(hours: 1));
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      'lumora_ad_free_until',
      until.millisecondsSinceEpoch,
    );
    if (mounted) setState(() => _adFree = true);
  }

  Future<void> _showAdFreeOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enjoy one hour ad-free',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose an optional ad. You will get one hour without in-app ads after the reward is earned.',
                style: TextStyle(color: Color(0xFFB5B8CA), height: 1.45),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: const Text('Rewarded video'),
                subtitle: const Text('Watch when you choose'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdsService.instance.showRewardedAd(
                    onRewardEarned: _grantAdFreeHour,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.slideshow_rounded),
                title: const Text('Rewarded interstitial'),
                subtitle: const Text('Optional ad with a skip choice'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdsService.instance.showRewardedInterstitial(
                    onRewardEarned: _grantAdFreeHour,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _catalog.wallpapers
        .where((wallpaper) => _favorites.contains(wallpaper.id))
        .toList();

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            title: 'Discover',
            subtitle: 'A little more you, every time you unlock.',
            wallpapers: _catalog.wallpapers,
            categories: _catalog.categories,
            favorites: _favorites,
            loading: _loading,
            error: _error,
            nativeAd: _nativeAd,
            nativeAdReady: _nativeAdReady,
            onRefresh: () => _refreshContent(showSpinner: false),
            onOpen: _openWallpaper,
            onToggleFavorite: _toggleFavorite,
          ),
          HomeScreen(
            title: 'Saved',
            subtitle: 'Your favourite looks, all in one place.',
            wallpapers: saved,
            categories: const [],
            favorites: _favorites,
            loading: false,
            error: null,
            onRefresh: () => _refreshContent(showSpinner: false),
            onOpen: _openWallpaper,
            onToggleFavorite: _toggleFavorite,
          ),
          SettingsScreen(
            adFree:_adFree,onGetAdFree:_showAdFreeOptions,
            onRefresh:()=>_refreshContent(showSpinner:true),
            experience:_experience,
            selectedThemeId:_selectedThemeId??_experience.defaultThemeId,
            selectedFontId:_selectedFontId??_experience.defaultFontId,
            selectedStyleId:_selectedStyleId??_experience.defaultStyleId,
            onThemeSelected:_selectTheme,
            onFontSelected:(font)=>unawaited(_selectFont(font)),
            onStyleSelected:_selectStyle,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_adFree) const BannerSlot(),
            NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (index) => setState(() => _tab = index),
              backgroundColor: Theme.of(context).colorScheme.surface,
              indicatorColor: Theme.of(context).colorScheme.primary.withValues(alpha:.22),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore_rounded),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border_rounded),
                  selectedIcon: Icon(Icons.bookmark_rounded),
                  label: 'Saved',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_rounded),
                  selectedIcon: Icon(Icons.tune_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key});

  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _banner;

  @override
  void initState() {
    super.initState();
    AdsService.instance.adsReady.addListener(_handleAdsReady);
    unawaited(AdsService.instance.initialize());
    _handleAdsReady();
  }

  void _handleAdsReady() {
    if (!AdsService.instance.adsReady.value || _banner != null) return;
    final ad = AdsService.instance.createBannerAd();
    if (ad == null) return;
    setState(() => _banner = ad);
    ad.load();
  }

  @override
  void dispose() {
    AdsService.instance.adsReady.removeListener(_handleAdsReady);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _banner;
    if (ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key,required this.adFree,required this.onGetAdFree,required this.onRefresh,required this.experience,required this.selectedThemeId,required this.selectedFontId,required this.selectedStyleId,required this.onThemeSelected,required this.onFontSelected,required this.onStyleSelected});

  final bool adFree;
  final VoidCallback onGetAdFree,onRefresh;
  final ExperienceConfig experience;
  final String selectedThemeId,selectedFontId,selectedStyleId;
  final ValueChanged<ThemePreset> onThemeSelected;
  final ValueChanged<FontPreset> onFontSelected;
  final ValueChanged<AppStylePreset> onStyleSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/brand/lumora_icon.webp',
                  width: 58,
                  height: 58,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lumora Walls',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your screen, your mood.',
                      style: TextStyle(color: Color(0xFFB5B8CA)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Text(
            'YOUR EXPERIENCE',
            style: TextStyle(
              letterSpacing: 1.5,
              fontSize: 11,
              color: Color(0xFF9A91CE),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.sync_rounded,
            title: 'Refresh wallpaper catalogue',
            subtitle: 'Check GitHub for new wallpapers without reinstalling.',
            onTap: onRefresh,
          ),
          const SizedBox(height: 10),
          AppearancePicker(experience:experience,selectedThemeId:selectedThemeId,selectedFontId:selectedFontId,selectedStyleId:selectedStyleId,onThemeSelected:onThemeSelected,onFontSelected:onFontSelected,onStyleSelected:onStyleSelected),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.privacy_tip_outlined,
            title: 'Manage privacy choices',
            subtitle: 'Review the consent options for advertising.',
            onTap: () => AdsService.instance.showPrivacyOptionsForm(),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.volunteer_activism_rounded,
            title: adFree ? 'Ad-free hour active' : 'Enjoy one hour ad-free',
            subtitle: adFree
                ? 'Thanks for supporting Lumora.'
                : 'Choose an optional rewarded ad. No payment required.',
            onTap: adFree ? null : onGetAdFree,
          ),
          const SizedBox(height: 30),
          const Text(
            'ABOUT',
            style: TextStyle(
              letterSpacing: 1.5,
              fontSize: 11,
              color: Color(0xFF9A91CE),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Lumora Walls is built to receive new wallpaper drops from its GitHub catalogue. The app itself does not need an update for catalogue changes.',
            style: TextStyle(color: Color(0xFFB5B8CA), height: 1.55),
          ),
          const SizedBox(height: 14),
          const Text(
            'Version 1.0.0 • Build 1',
            style: TextStyle(color: Color(0xFF777C91), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF9DA2B8), height: 1.35),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class AppearancePicker extends StatelessWidget {
 const AppearancePicker({super.key,required this.experience,required this.selectedThemeId,required this.selectedFontId,required this.selectedStyleId,required this.onThemeSelected,required this.onFontSelected,required this.onStyleSelected});
 final ExperienceConfig experience;
 final String selectedThemeId,selectedFontId,selectedStyleId;
 final ValueChanged<ThemePreset> onThemeSelected;
 final ValueChanged<FontPreset> onFontSelected;
 final ValueChanged<AppStylePreset> onStyleSelected;
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;
  return Card(color:colors.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(Theme.of(context).extension<AppStyleTokens>()?.cardRadius??22),side:BorderSide(color:colors.primary.withValues(alpha:.16))),
   child:Padding(padding:const EdgeInsets.fromLTRB(16,16,16,18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('PERSONALISE YOUR APP',style:TextStyle(fontSize:11,letterSpacing:1.4,fontWeight:FontWeight.w800)),
    const SizedBox(height:5),
    Text('These choices sync from GitHub. Refresh this page after editing the remote catalogue.',style:TextStyle(fontSize:11,height:1.4,color:colors.onSurface.withValues(alpha:.66))),
    const SizedBox(height:18),
    _PickerHeading(icon:Icons.palette_outlined,label:'Colour themes'),
    const SizedBox(height:9),
    Wrap(spacing:8,runSpacing:8,children:experience.themes.map((item)=>ChoiceChip(avatar:CircleAvatar(radius:7,backgroundColor:item.primary),label:Text(item.name),selected:item.id==selectedThemeId,onSelected:(v){if(v)onThemeSelected(item);})).toList()),
    const SizedBox(height:18),
    _PickerHeading(icon:Icons.text_fields_rounded,label:'Font styles'),
    const SizedBox(height:9),
    Wrap(spacing:8,runSpacing:8,children:experience.fonts.map((item)=>ChoiceChip(label:Text(item.name,style:TextStyle(fontFamily:item.family)),selected:item.id==selectedFontId,onSelected:(v){if(v)onFontSelected(item);})).toList()),
    const SizedBox(height:18),
    _PickerHeading(icon:Icons.dashboard_customize_outlined,label:'App styles'),
    const SizedBox(height:9),
    Wrap(spacing:8,runSpacing:8,children:experience.styles.map((item)=>ChoiceChip(label:Text(item.name),selected:item.id==selectedStyleId,onSelected:(v){if(v)onStyleSelected(item);})).toList()),
   ])));
 }
}
class _PickerHeading extends StatelessWidget {
 const _PickerHeading({required this.icon,required this.label});
 final IconData icon;final String label;
 @override Widget build(BuildContext context)=>Row(children:[Icon(icon,size:17,color:Theme.of(context).colorScheme.primary),const SizedBox(width:8),Text(label,style:const TextStyle(fontWeight:FontWeight.w800))]);
}

