import 'dart:io';
import 'widgets/template_artwork.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, SystemUiOverlayStyle;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'services/project_files.dart';
import 'services/project_image.dart';
import 'services/face_centering.dart';
import 'services/tutorial_launch.dart';
import 'widgets/editor_guide.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'widgets/photo_background_settings.dart';
import 'widgets/photo_scene.dart';
import 'widgets/poster_signature.dart';
import 'widgets/letter_artwork.dart';
import 'widgets/procedural_frame_preview.dart';
import 'widgets/side_label_artwork.dart';
import 'widgets/tagra_sticker_artwork.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:screenshot/screenshot.dart';
import 'widgets/neon_purple_vs_template.dart';
import 'widgets/metallic_vs_battle_template.dart';
import 'widgets/dart_versus_battle_template.dart';
import 'widgets/king_number_one_template.dart';
import 'widgets/tagra_muqabala_dart_template.dart';
import 'widgets/tagra_arena.dart';
import 'widgets/template_photo_viewport.dart';
import 'widgets/advanced_text_overlay.dart';
import 'widgets/scaled_overlay.dart';
import 'widgets/text_background_plate.dart';
import 'widgets/text_background_dock.dart';
import 'widgets/premium_text_editor_panel.dart';
import 'widgets/bg_remover_page.dart';
import 'widgets/premium_vs.dart';
import 'widgets/premium_voting_sticker.dart';
import 'widgets/editor_options_panel.dart';
import 'widgets/poster_guides.dart';
import 'widgets/voting_details_dialog.dart';

import 'widgets/vs_styles_panel.dart';
import 'services/poster_share_cache.dart';
import 'services/mask_history.dart';
import 'app_language.dart';
import 'services/play_update.dart';
import 'widgets/play_update_banner.dart';
import 'widgets/system_bar_style.dart';

void _ignoreTemplatePhotoPick(bool sideA) {}

class _PhotoEditInProgress implements Exception {
  const _PhotoEditInProgress();
}

enum _PhotoPanel { remover, backgrounds }

Future<void> main() => runVotingPro();

// Integration tests can start the unchanged editor without a first-run modal.
Future<void> runVotingPro({bool automaticGuide = true}) async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Android host enables edge-to-edge once, using AndroidX WindowCompat.
  try {
    final prefs = await SharedPreferences.getInstance();
    AppLanguage.current = AppLanguage.normalize(prefs.getString(AppLanguage.preferenceKey));
  } catch (_) {
    AppLanguage.current = 'en';
  }
  runApp(PosterApp(automaticGuide: automaticGuide));
}
const mint = Color(0xFF79F0D6), gold = Color(0xFFFFD84D), dark = Color(0xFF080E19);

class PosterApp extends StatelessWidget {
  const PosterApp({super.key, this.automaticGuide = true});
  final bool automaticGuide;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: AppLanguage.changes,
    builder: (context, language, child) => MaterialApp(
      debugShowCheckedModeBanner: false, title: 'Voting Pro',
      locale: Locale(language),
      supportedLocales: AppLanguage.languages.keys.map(Locale.new).toList(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: dark),
      // Keep A/B poster geometry fixed when switching the interface language.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: votingProSystemBarStyle,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: child!,
        ),
      ),
      home: SplashScreen(automaticGuide: automaticGuide),
    ),
  );
}


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.automaticGuide = true});
  final bool automaticGuide;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            pageBuilder: (_, __, ___) => Editor(automaticGuide: widget.automaticGuide),
            transitionDuration: const Duration(milliseconds: 350),
            transitionsBuilder: (_, animation, __, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080E19),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Transform.rotate(
                    angle: _controller.value * 2 * 3.141592653589793,
                    child: child,
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    size: 100,
                    color: Color(0xFFFFD84D),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Voting Pro',
                  style: TextStyle(
                    color: Color(0xFFFFD84D),
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLanguage.tr('Poster Maker'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 48),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: _controller.value,
                          minHeight: 8,
                          backgroundColor: Color(0xFF263142),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFFFFD84D),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${AppLanguage.tr('Loading...')} ${(_controller.value * 100).round()}%',
                        style: const TextStyle(
                          color: Color(0xFFFFD84D),
                          fontSize: 13,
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
    );
  }
}

class _LetterStyleOverlay {
  _LetterStyleOverlay({required this.asset, required this.sideA});

  final String asset;
  final bool sideA;
  Offset position = const Offset(30, 30);
  double scale = 1.0;
}

class _TagraStickerOverlay {
  _TagraStickerOverlay({required this.asset});

  final String asset;
  Offset position = const Offset(70, 100);
  double scale = 1.0;
}

enum _EditorOptions {
  vs,
  stylishFrames,
  backgrounds,
  frame,
  aLabel,
  bLabel,
  emoji,
  canvas,
  templates,
  aStyle,
  bStyle,
  stickers,
  votingStickers,
  tagraStickers,
  textPreset,
  textFont,
  textColor,
  premiumTextBackground,
}

class Editor extends StatefulWidget {
  const Editor({super.key, this.updateClient, this.faceDetector,
    this.automaticGuide = false, this.tutorialClient});

  final bool automaticGuide;
  final TutorialLaunchClient? tutorialClient;

  final FaceCenteringDetector? faceDetector;

  // The optional client also lets tests exercise update flows without Play.
  final PlayUpdateClient? updateClient;

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> with WidgetsBindingObserver {
  static const String _projectSaveKey = 'voting_pro_project_v1';
  static const String _projectBackupSaveKey = 'voting_pro_project_backup_v1';
  final GlobalKey<ScaffoldState> _editorScaffoldKey = GlobalKey<ScaffoldState>();
  PlayUpdateController? _playUpdate;
  bool _updateCommandRunning = false;
  bool _installingUpdate = false;
  bool _centeringFace = false;
  bool _guideOpen = false;
  bool _guideRequested = false;
  static const _autoFaceBudget = Duration(milliseconds: 1200);
  final _faceAdjustmentRevisions = <bool, int>{};
  bool get _faceCenteringSupported => widget.faceDetector != null || AndroidFaceCenteringDetector.supported;
  Timer? _updateStatusTimer;

  void _startUpdateStatusMonitor() {
    _updateStatusTimer?.cancel();
    _updateStatusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      final updates = _playUpdate;
      if (mounted && updates != null && updates.info.inProgress) {
        unawaited(updates.check());
      }
    });
  }
  Timer? _autoSaveTimer;
  // Serialize disk writes so overlapping autosaves/lifecycle saves cannot race.
  Future<void> _saveQueue = Future<void>.value();
  bool _isRestoringProject = true;
  // A failed restore must never let a blank editor overwrite the saved project.
  bool _projectReadyForSave = false;
  bool _isRestartingProject = false;
  bool _isApplyingRestoredProjectState = false;
  bool _projectChangedDuringRestore = false;
  final Set<bool> _photoSidesChangedDuringRestore = <bool>{};
  final _signature = SignatureCycle();
  late final Future<void> projectRestoreFuture;

  @visibleForTesting
  Future<void> get projectSaveFuture => _saveQueue;
  final Set<String> _pendingProjectFiles = {};
  final Set<String> _inFlightProjectFiles = {};
  final Set<Future<void>> _inFlightProjectOperations = {};

  final picker = ImagePicker();
  final _photoPickRevisions = <bool, int>{};
  final _photoSourceRevisions = <bool, int>{};
  static const _galleryTargetKey = 'voting_pro_pending_gallery_side';
  bool _androidGalleryOpen = false;
  bool get _usesAndroidGallery => !kIsWeb && Platform.isAndroid;
  final shot = ScreenshotController();
  final _posterCaptureKey = GlobalKey();
  bool _showPosterGuides = false;
  File? a, b;
  Color background = const Color(0xFF000000), frameColor = gold;
  double frameWidth = 3, canvasRatio = 4 / 3;
  bool busy = false;
  bool isExportingPoster = false;
  final List<String> overlays = [];
  final Set<int> textOverlayIds = {};
  final Set<int> stickerOverlayIds = {};
  int? selectedStickerIndex;
  double stickerGestureStartScale = 1.0;
  double stickerScaleStartY = 0.0;
  bool showTextTools = false;
  TextToolSection _activeTextSection = TextToolSection.none;
  TextBackgroundTab _backgroundTab = TextBackgroundTab.overview;
  final _textSettingsKey = GlobalKey();
  _EditorOptions? _editorOptions;

  static const List<({
    String key,
    String name,
    Color base,
    Color accent,
    String frame,
    String aLabel,
    String bLabel,
    String vs,
  })> _readyTemplateOptions = [
    (
      key: 'royal_a_vs_b_battle',
      name: 'Royal Battle',
      base: Color(0xFF071B42),
      accent: Color(0xFFFFD84D),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_muqabla',
      name: 'Tagra Muqabla',
      base: Color(0xFF08152B),
      accent: Color(0xFFFF4F9A),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_muqabla_blue_fire',
      name: 'Tagra Muqabala — Blue vs Fire',
      base: Color(0xFF071A2A),
      accent: Color(0xFFFF6A28),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_amethyst_inferno',
      name: 'Tagra Muqabala — Amethyst Inferno',
      base: Color(0xFF180D2B),
      accent: Color(0xFFFF713D),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'neon_purple_showdown',
      name: 'Neon Purple VS',
      base: Color(0xFF080E19),
      accent: Color(0xFFB44CFF),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'metallic_vs_battle',
      name: 'Metallic VS Battle',
      base: Color(0xFF080808),
      accent: Color(0xFFFF3025),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'dart_royal_emerald_battle',
      name: 'Royal Emerald — Dart Drawn',
      base: Color(0xFF16002C),
      accent: Color(0xFF71FF43),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'royal_blue_pink',
      name: 'Royal Blue',
      base: Color(0xFF102C67),
      accent: Color(0xFFFF4F9A),
      frame: 'assets/stylish_frames/01_royal_gold_frame.png',
      aLabel: 'assets/label_bars/a_side/A_Side_Style_1.png',
      bLabel: 'assets/label_bars/b_side/B_Side_Style_2.png',
      vs: 'Royal Gold',
    ),
    (
      key: 'classic_crown',
      name: 'Gold Crown',
      base: Color(0xFF111827),
      accent: Color(0xFFFFD700),
      frame: 'assets/stylish_frames/03_luxury_gold_frame.png',
      aLabel: 'assets/label_bars/a_side/A_Side_Style_2.png',
      bLabel: 'assets/label_bars/b_side/B_Side_Style_1.png',
      vs: 'Luxury',
    ),
    (
      key: 'neon_battle',
      name: 'Neon Battle',
      base: Color(0xFF090B2B),
      accent: Color(0xFFE040FB),
      frame: 'assets/stylish_frames/08_blue_light_frame.png',
      aLabel: 'assets/label_bars/a_side/A_Side_Style_4.png',
      bLabel: 'assets/label_bars/b_side/B_Side_Style_4.png',
      vs: 'Electric',
    ),
    (
      key: 'red_gold_arena',
      name: 'Red & Gold',
      base: Color(0xFF7F101B),
      accent: Color(0xFFFFD700),
      frame: 'assets/stylish_frames/05_red_glow_frame.png',
      aLabel: 'assets/label_bars/a_side/A_Side_Style_3.png',
      bLabel: 'assets/label_bars/b_side/B_Side_Style_5.png',
      vs: 'Fire',
    ),
    (
      key: 'blue_gold_classic',
      name: 'Blue & Gold',
      base: Color(0xFF102C67),
      accent: Color(0xFFFFD700),
      frame: 'assets/stylish_frames/02_elegant_gold_frame.png',
      aLabel: 'assets/label_bars/a_side/A_Side_Style_5.png',
      bLabel: 'assets/label_bars/b_side/B_Side_Style_3.png',
      vs: 'Golden Glow',
    ),
    (
      key: 'tagra_royal_thunder',
      name: 'Tagra Muqabla — Royal Thunder',
      base: Color(0xFF172735),
      accent: Color(0xFFEFC575),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_emerald_fire',
      name: 'Tagra Muqabla — Emerald Fire',
      base: Color(0xFF172735),
      accent: Color(0xFFEFC575),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_sapphire_crimson',
      name: 'Sapphire vs Crimson',
      base: Color(0xFF071846),
      accent: Color(0xFFFF3B57),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_emerald_amber',
      name: 'Emerald vs Amber',
      base: Color(0xFF062D26),
      accent: Color(0xFFFFBB43),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'king_number_one',
      name: 'King Number One',
      base: Color(0xFF031128),
      accent: Color(0xFFFFD45C),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_palace',
      name: 'Tagra Muqabla — Sheesh Mahal',
      base: Color(0xFF04494a),
      accent: Color(0xFFffdb87),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_turbo',
      name: 'Tagra Muqabla — Turbo Race',
      base: Color(0xFF262933),
      accent: Color(0xFFffdc00),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
    (
      key: 'tagra_lunar',
      name: 'Tagra Muqabla — Chand Nagar',
      base: Color(0xFF251553),
      accent: Color(0xFF63ffdf),
      frame: '',
      aLabel: '',
      bLabel: '',
      vs: '',
    ),
  ];

  final List<_TagraStickerOverlay> tagraStickerOverlays = [];
  int? selectedTagraStickerIndex;
  Offset tagraGestureStartPosition = Offset.zero;
  double tagraGestureStartScale = 1.0;
  double tagraResizeStartY = 0.0;

  static final tagraStickerAssets = TagraStickerArtwork.ids;

  final List<_LetterStyleOverlay> letterOverlays = [];
  int? selectedLetterOverlayIndex;
  Offset letterGestureStartPosition = Offset.zero;
  double letterGestureStartScale = 1.0;
  double letterResizeStartY = 0.0;
  double letterResizeStartScale = 1.0;

  static const List<String> aStyleAssets = [
    "assets/a_letter_styles/A_Style_01.png",
    "assets/a_letter_styles/A_Style_02.png",
    "assets/a_letter_styles/A_Style_03.png",
    "assets/a_letter_styles/A_Style_04.png",
    "assets/a_letter_styles/A_Style_05.png",
    "assets/a_letter_styles/A_Style_06.png",
    "assets/a_letter_styles/A_Style_07.png",
    "assets/a_letter_styles/A_Style_08.png",
    "assets/a_letter_styles/A_Style_09.png",
    "assets/a_letter_styles/A_Style_10.png",
  ];
  static const List<String> bStyleAssets = [
    "assets/b_letter_styles/B_Style_01.png",
    "assets/b_letter_styles/B_Style_02.png",
    "assets/b_letter_styles/B_Style_03.png",
    "assets/b_letter_styles/B_Style_04.png",
    "assets/b_letter_styles/B_Style_05.png",
    "assets/b_letter_styles/B_Style_06.png",
    "assets/b_letter_styles/B_Style_07.png",
    "assets/b_letter_styles/B_Style_08.png",
    "assets/b_letter_styles/B_Style_09.png",
    "assets/b_letter_styles/B_Style_10.png",
  ];

  String? leftVotingSticker;
  String? rightVotingSticker;
  bool _votingStickerSideA = true;
  int? selectedTextIndex;
  final Map<int, Offset> textPositions = {};
  final Map<int, double> textScales = {};
  final Map<int, String> textFonts = {};
  final Map<int, Color> textColors = {};
  final Map<int, Color> textBgColors = {};
  final Map<int, String> textBgDesigns = {};
  final Map<int, double> textBgOpacities = {};
  final Map<int, double> textBgPaddings = {};
  final Map<int, EdgeInsets> textBgEdges = {};
  final Map<int, double> textBgRadii = {};
  final Map<int, double> textBgBorders = {};
  final Map<int, double> textBgShadows = {};
  final Set<int> textBgGradients = {};
  final Set<int> _disabledTextBackgrounds = {};
  final Map<int, Color> textGlowColors = {};
  final Map<int, String> textAlignments = {};
  final Map<int, double> textLetterSpacings = {};
  final Set<int> boldTextOverlayIds = {};
  final Set<int> italicTextOverlayIds = {};
  final Set<int> underlineTextOverlayIds = {};
  final Set<int> strikeTextOverlayIds = {};
  final Map<int, double> textOpacities = {};
  final Map<int, double> textLineHeights = {};
  final Map<int, double> textOutlineWidths = {};
  final Map<int, Color> textOutlineColors = {};
  final Map<int, double> textCurves = {};
  final Set<int> gradientTextOverlayIds = {};
  final Map<int, String> customFontPaths = {};
  final Set<String> _loadedCustomFontFamilies = {};
  bool _needsFontCleanup = false;
  final List<Map<String, Object?>> _textUndoHistory = [];
  final List<Map<String, Object?>> _textRedoHistory = [];
  final Map<int, double> textGlowStrengths = {};
  final Map<int, double> textShadowStrengths = {};
  double textGestureStartScale = 1.0;
  Offset textGestureStartPosition = Offset.zero;
  Offset textGestureStartFocalPoint = Offset.zero;
  Offset textGestureLastFocalPoint = Offset.zero;
  String? selectedStylishFrame;
  String? selectedReadyMadeTemplate;
  bool _templateANameEdited = false;
  bool _templateBNameEdited = false;
  String? selectedASideLabel;
  String aSideLabelText = 'A SIDE';
  String bSideLabelText = 'B SIDE';
  Offset aSideLabelPosition = Offset.zero;
  bool showASideLabelDelete = false;
  String? selectedBSideLabel;
  bool showBSideLabelDelete = false;
  bool showVs = true;
  bool isVsSelected = false;
  Offset vsOffset = Offset.zero;
  static const double _classicVsWidth = 88;
  double vsScale = 1.0;
  double vsStartScale = 1.0;
  String vsStyle = 'Classic';

  static const stylishFrames = <(String, String)>[
    ('Royal Gold', 'assets/stylish_frames/01_royal_gold_frame.png'),
    ('Elegant Gold', 'assets/stylish_frames/02_elegant_gold_frame.png'),
    ('Luxury Gold', 'assets/stylish_frames/03_luxury_gold_frame.png'),
    ('Modern Gold', 'assets/stylish_frames/04_modern_gold_frame.png'),
    ('Red Glow', 'assets/stylish_frames/05_red_glow_frame.png'),
    ('Green Glow', 'assets/stylish_frames/06_green_glow_frame.png'),
    ('Golden Light', 'assets/stylish_frames/07_golden_light_frame.png'),
    ('Blue Light', 'assets/stylish_frames/08_blue_light_frame.png'),
    ('Multi Color', 'assets/stylish_frames/09_multi_color_frame.png'),
    ('Diamond', 'assets/stylish_frames/10_diamond_frame.png'),
    ('Shine', 'assets/stylish_frames/11_shine_frame.png'),
    ('Golden Border', 'assets/stylish_frames/12_golden_border_frame.png'),
  ];


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    projectRestoreFuture = _restoreProject();
    final updateClient = widget.updateClient ??
        (!kIsWeb && Platform.isAndroid ? AndroidPlayUpdateClient() : null);
    if (updateClient != null) {
      _playUpdate = PlayUpdateController(updateClient);
      _startUpdateStatusMonitor();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_playUpdate!.check());
      });
    }
    Future<void> startupReady = projectRestoreFuture;
    if (_usesAndroidGallery) {
      _androidGalleryOpen = true;
      startupReady = projectRestoreFuture.then((_) => recoverGalleryPhoto());
      unawaited(startupReady);
    }
    if (widget.automaticGuide) {
      final client = widget.tutorialClient ??
          (AndroidTutorialLaunchClient.supported ? const AndroidTutorialLaunchClient() : null);
      if (client != null) unawaited(_maybeShowFirstGuide(client, startupReady));
    }
  }

  Future<void> _maybeShowFirstGuide(
    TutorialLaunchClient client, Future<void> startupReady,
  ) async {
    try {
      await startupReady;
      if (!mounted || _guideRequested || !_projectReadyForSave) return;
      // Claim the install before showing anything. Android updates, including
      // updates for users without a saved project, return false.
      final fresh = await client.claimFreshInstall();
      if (!fresh || !mounted || _guideRequested) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _guideRequested || _guideOpen || busy ||
          _isRestoringProject || _isRestartingProject || _androidGalleryOpen ||
          _cutoutEditing || isExportingPoster || _installingUpdate ||
          _editorScaffoldKey.currentState?.isEndDrawerOpen == true ||
          ModalRoute.of(context)?.isCurrent != true) return;
      unawaited(_showEditorGuide());
    } catch (_) {
      // The editor never waits for or depends on this optional native check.
    }
  }

  // Only the visible editor tree is searched, in the priority order of the
  // named targets. Gallery previews and the tutorial itself cannot match.
  BuildContext? _guideTarget(List<String> targets) {
    for (final target in targets) {
      final posterTarget = target.startsWith('photo-frame-') ||
          target.startsWith('editor-photo-viewport-') ||
          target.startsWith('photo-name-strip-');
      final root = posterTarget ? _posterCaptureKey.currentContext : _editorScaffoldKey.currentContext;
      if (root == null) continue;
      Element? match;
      void visit(Element element) {
        if (match != null) return;
        final widget = element.widget;
        if (widget.key == ValueKey(target)) {
          match = element;
          return;
        }
        // Dedicated ready-made templates may use their own photo widget key.
        if (widget is TemplatePhotoViewport &&
            (target == 'editor-photo-viewport-A' && widget.faceCenteringSide == true ||
             target == 'editor-photo-viewport-B' && widget.faceCenteringSide == false)) {
          match = element;
          return;
        }
        element.visitChildren(visit);
      }
      root.visitChildElements(visit);
      if (match != null) return match;
    }
    return null;
  }

  Future<void> _showEditorGuide() async {
    if (!mounted || _guideOpen || _isRestoringProject ||
        _isRestartingProject || isExportingPoster || _installingUpdate ||
        _cutoutEditing || _androidGalleryOpen || busy) return;
    _guideRequested = true;
    _guideOpen = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        barrierLabel: AppLanguage.tr('How to use Voting Pro'),
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, __, ___) => EditorGuide(findTarget: _guideTarget),
      );
    } finally {
      _guideOpen = false;
    }
  }

  void _applyFirstLaunchDefaultDesign() {
    final viewportWidth = MediaQuery.maybeOf(context)?.size.width ?? 360.0;
    final canvasWidth =
        (viewportWidth - 38).clamp(220.0, 1200.0).toDouble();
    final canvasHeight = canvasWidth / (4 / 3);
    final scaleFactor = (canvasWidth / 320).clamp(0.75, 2.0).toDouble();
    background = const Color(0xFF050505);
    frameColor = gold;
    frameWidth = 3;
    canvasRatio = 4 / 3;
    selectedReadyMadeTemplate = null;
    selectedStylishFrame = 'assets/stylish_frames/12_golden_border_frame.png';
    selectedASideLabel = 'assets/label_bars/a_side/A_Side_Style_1.png';
    selectedBSideLabel = 'assets/label_bars/b_side/B_Side_Style_2.png';
    aSideLabelText = 'A SIDE NAME';
    bSideLabelText = 'B SIDE NAME';
    _templateANameEdited = false;
    _templateBNameEdited = false;

    vsStyle = 'Royal Gold';
    showVs = true;
    vsOffset = _defaultVsOffset;
    vsScale = 1.0;
    vsStartScale = 1.0;
    leftVotingSticker = 'vector:bear';
    rightVotingSticker = 'vector:elephant';

    _photoBackgrounds
      ..clear()
      ..addAll({true: 'Pearl', false: 'Black'});

    letterOverlays
      ..clear()
      ..add(
        _LetterStyleOverlay(asset: aStyleAssets.first, sideA: true)
          ..position = Offset(canvasWidth * 0.07, canvasHeight * 0.54)
          ..scale = 0.5 * scaleFactor,
      )
      ..add(
        _LetterStyleOverlay(asset: bStyleAssets.first, sideA: false)
          ..position = Offset(canvasWidth * 0.77, canvasHeight * 0.54)
          ..scale = 0.5 * scaleFactor,
      );

    tagraStickerOverlays
      ..clear()
      ..add(
        _TagraStickerOverlay(asset: tagraStickerAssets[0])
          ..position = Offset(canvasWidth * 0.44, canvasHeight * 0.02)
          ..scale = 0.28 * scaleFactor,
      );
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (_isRestoringProject) {
      if (!_isApplyingRestoredProjectState) {
        _projectChangedDuringRestore = true;
      }
      return;
    }
    _scheduleProjectSave();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _playUpdate != null) {
      _startUpdateStatusMonitor();
      unawaited(_playUpdate!.check());
    } else if (state != AppLifecycleState.resumed) {
      _updateStatusTimer?.cancel();
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _autoSaveTimer?.cancel();
      unawaited(_saveProject());
    }
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _updateStatusTimer?.cancel();
    _playUpdate?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleProjectSave() {
    if (!mounted || !_projectReadyForSave || _isRestartingProject) return;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 650), () {
      unawaited(_saveProject());
    });
  }

  Future<Directory> _projectDirectory() => projectDirectory();
  String? _durableSnapshot;
  bool _saveFailed = false;

  final Map<String, (String, String)> _persistedSources = {};

  Future<String?> _persistProjectImage(File? source, String slot) async {
    if (source == null) return null;
    if (!await source.exists()) throw FileSystemException('Project image missing', source.path);
    final dir = await _projectDirectory();
    if (source.absolute.parent.path == dir.absolute.path) return source.path;
    if (RegExp(r'^voting_pro_cutout_[0-9]+\.png$').hasMatch(source.uri.pathSegments.last)) {
      final docs = await cutoutDirectory();
      if (source.absolute.parent.path == docs.absolute.path) return source.path;
    }
    final cached = _persistedSources[slot];
    if (cached != null && cached.$1 == source.absolute.path && await projectFile(cached.$2).exists()) {
      return cached.$2;
    }
    final copy = await source.copy('${dir.path}/snapshot_${slot}_${DateTime.now().microsecondsSinceEpoch}.img');
    _persistedSources[slot] = (source.absolute.path, copy.path);
    return copy.path;
  }

  Iterable<String> _imagePaths(Map<dynamic, dynamic> data) sync* {
    for (final key in ['imageA', 'imageB', 'inlineOriginalA', 'inlineOriginalB']) {
      final path = data[key];
      if (path is String && path.isNotEmpty) yield path;
    }
  }

  Map<String, dynamic>? _decodeProjectSnapshot(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final version = data['version'];
      if (version is num && (!version.isFinite || version > 1)) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  String? _projectString(dynamic value) =>
      value is String ? value : null;

  String? _projectPath(dynamic value) =>
      value is String && value.isNotEmpty ? value : null;

  double? _projectNumber(dynamic value) =>
      value is num && value.isFinite ? value.toDouble() : null;

  bool? _projectBool(dynamic value) =>
      value is bool ? value : null;

  List<dynamic> _projectList(dynamic value) =>
      value is List ? value : const <dynamic>[];

  bool _isKnownSideLabel(dynamic value, {required bool sideA}) {
    const aLabels = [
      'assets/label_bars/a_side/A_Side_Style_1.png',
      'assets/label_bars/a_side/A_Side_Style_2.png',
      'assets/label_bars/a_side/A_Side_Style_3.png',
      'assets/label_bars/a_side/A_Side_Style_4.png',
      'assets/label_bars/a_side/A_Side_Style_5.png',
    ];
    const bLabels = [
      'assets/label_bars/b_side/B_Side_Style_1.png',
      'assets/label_bars/b_side/B_Side_Style_2.png',
      'assets/label_bars/b_side/B_Side_Style_3.png',
      'assets/label_bars/b_side/B_Side_Style_4.png',
      'assets/label_bars/b_side/B_Side_Style_5.png',
    ];
    return sideA ? aLabels.contains(value) : bLabels.contains(value);
  }

  Map<String, dynamic> _sanitizeProjectData(Map<String, dynamic> source) {
    final data = Map<String, dynamic>.from(source);
    const listFields = [
      'overlays', 'textOverlayIds', 'stickerOverlayIds',
      'boldTextOverlayIds', 'italicTextOverlayIds',
      'underlineTextOverlayIds', 'strikeTextOverlayIds',
      'gradientTextOverlayIds', 'textBgGradients',
      'disabledTextBackgrounds', 'tagraStickerOverlays', 'letterOverlays',
    ];
    for (final key in listFields) {
      if (data.containsKey(key) && data[key] is! List) {
        data[key] = <dynamic>[];
      }
    }
    // Keep the original indices until every indexed property is remapped.
    final oldOverlays = _projectList(data['overlays']);
    final indexMap = <int, int>{};
    final validOverlays = <String>[];
    for (var i = 0; i < oldOverlays.length; i++) {
      final value = oldOverlays[i];
      if (value is! String) continue;
      indexMap[i] = validOverlays.length;
      validOverlays.add(value);
    }
    if (data.containsKey('overlays')) data['overlays'] = validOverlays;
    for (final key in listFields) {
      if (key == 'overlays' || key == 'tagraStickerOverlays' ||
          key == 'letterOverlays' || !data.containsKey(key)) continue;
      final ids = <int>{};
      for (final value in _projectList(data[key])) {
        if (value is! num || !value.isFinite || value != value.roundToDouble()) continue;
        final index = indexMap[value.toInt()];
        if (index != null) ids.add(index);
      }
      data[key] = ids.toList();
    }
    final textIds = _projectList(data['textOverlayIds']).whereType<int>().toSet();
    if (data['stickerOverlayIds'] is List) {
      data['stickerOverlayIds'] = _projectList(data['stickerOverlayIds'])
          .whereType<int>().where((id) => !textIds.contains(id)).toList();
    }
    const mapFields = [
      'textPositions', 'textScales', 'textFonts', 'textAlignments',
      'textLetterSpacings', 'textOpacities', 'textLineHeights',
      'textOutlineWidths', 'textOutlineColors', 'textCurves',
      'customFontPaths', 'textBgDesigns', 'textBgColors',
      'textBgOpacities', 'textBgPaddings', 'textBgEdges', 'textBgRadii',
      'textBgBorders', 'textBgShadows', 'textColors',
      'textGlowColors', 'textGlowStrengths', 'textShadowStrengths', 'photoBackgrounds',
      'photoScales', 'photoOffsets', 'templatePhotoScales',
      'templatePhotoOffsets',
    ];
    for (final key in mapFields) {
      if (data.containsKey(key) && data[key] is! Map) {
        data[key] = <String, dynamic>{};
      }
      if (key.startsWith('photo') || key.startsWith('templatePhoto')) continue;
      final map = data[key];
      if (map is! Map) continue;
      final remapped = <String, dynamic>{};
      for (final entry in map.entries) {
        final oldIndex = int.tryParse(entry.key.toString());
        final index = indexMap[oldIndex];
        if (index != null) remapped[index.toString()] = entry.value;
      }
      data[key] = remapped;
    }
    const stringFields = [
      'imageA', 'imageB', 'inlineOriginalA', 'inlineOriginalB',
      'leftVotingSticker', 'rightVotingSticker', 'selectedStylishFrame',
      'selectedReadyMadeTemplate', 'aSideLabelText', 'bSideLabelText',
      'selectedASideLabel', 'selectedBSideLabel', 'vsStyle',
    ];
    for (final key in stringFields) {
      if (data.containsKey(key) && data[key] != null && data[key] is! String) {
        data[key] = null;
      }
    }
    const boolFields = ['templateANameEdited', 'templateBNameEdited', 'showVs'];
    for (final key in boolFields) {
      if (data.containsKey(key) && data[key] != null && data[key] is! bool) {
        data[key] = null;
      }
    }
    const numberFields = [
      'background', 'frameColor', 'frameWidth', 'canvasRatio', 'vsScale',
    ];
    for (final key in numberFields) {
      if (data.containsKey(key) &&
          data[key] != null &&
          _projectNumber(data[key]) == null) {
        data[key] = null;
      }
    }

    if (data['selectedStylishFrame'] is String &&
        !stylishFrames.any((entry) => entry.$2 == data['selectedStylishFrame'])) {
      data['selectedStylishFrame'] = null;
    }
    if (data['selectedASideLabel'] is String &&
        !_isKnownSideLabel(data['selectedASideLabel'], sideA: true)) {
      data['selectedASideLabel'] = null;
    }
    if (data['selectedBSideLabel'] is String &&
        !_isKnownSideLabel(data['selectedBSideLabel'], sideA: false)) {
      data['selectedBSideLabel'] = null;
    }

    if (data.containsKey('tagraStickerOverlays')) {
      data['tagraStickerOverlays'] =
          _projectList(data['tagraStickerOverlays'])
              .whereType<Map<Object?, Object?>>()
              .where((item) =>
                  item['asset'] is String &&
                  tagraStickerAssets.contains(item['asset']) &&
                  (item['scale'] == null ||
                      _projectNumber(item['scale']) != null))
              .toList();
    }
    if (data.containsKey('letterOverlays')) {
      data['letterOverlays'] = _projectList(data['letterOverlays'])
          .whereType<Map<Object?, Object?>>()
          .where((item) =>
              item['asset'] is String &&
              (aStyleAssets.contains(item['asset']) ||
                  bStyleAssets.contains(item['asset'])) &&
              (item['sideA'] == null || item['sideA'] is bool) &&
              (item['scale'] == null ||
                  _projectNumber(item['scale']) != null))
          .toList();
    }
    return data;
  }

  Iterable<String> _fontPaths(Map<dynamic, dynamic> data) {
    final fonts = data['customFontPaths'];
    return fonts is Map ? fonts.values.whereType<String>() : const [];
  }

  Set<String> _liveFontPaths() => {
    ...customFontPaths.values,
    for (final snapshot in [..._textUndoHistory, ..._textRedoHistory])
      ..._fontPaths(snapshot),
  };

  Set<String> _browserPaths(Map<dynamic, dynamic> data) {
    final images = _imagePaths(data);
    return {
      ...images,
      for (final path in images) '$path.history',
      ..._fontPaths(data).where((path) => path.isNotEmpty),
    };
  }

  static final _ownedProjectImage = RegExp(
    r'^(?:snapshot_[A-Za-z]+_|inline_original_[ab]_|side_[ab]_)[0-9]+\.[a-z0-9]+$',
  );
  static final _ownedCutout = RegExp(r'^voting_pro_cutout_[0-9]+\.png$');
  static final _ownedFont = RegExp(r'^custom_font_[0-9]+\.(?:ttf|otf)$');

  Future<void> _cleanProjectImages(
    Set<String> obsolete, {
    bool protectLivePhotos = false,
    bool protectPendingPhotos = false,
  }) async {
    if (obsolete.isEmpty) return;
    final docs = await cutoutDirectory();
    final dir = await _projectDirectory();
    for (final path in obsolete) {
      final file = projectFile(path);
      final name = file.uri.pathSegments.last;
      final cutout = file.parent.path == docs.path &&
          _ownedCutout.hasMatch(name);
      final snapshot = file.parent.path == dir.path &&
          _ownedProjectImage.hasMatch(name);
      if (!cutout && !snapshot) continue;
      for (final owned in [file, if (cutout) MaskHistory.sidecar(file)]) {
        final regular = kIsWeb ? await owned.exists() :
            await FileSystemEntity.type(owned.path, followLinks: false) == FileSystemEntityType.file;
        if (!regular) continue;
        if (protectLivePhotos &&
            (_inFlightProjectFiles.contains(path) ||
                (protectPendingPhotos && _pendingProjectFiles.contains(path)) ||
                a?.path == path ||
                b?.path == path ||
                _inlineOriginalPhotos.values.any((file) => file.path == path))) {
          continue;
        }
        await owned.delete();
      }
    }
  }

  Future<void> _cleanupOrphanedProjectFiles(
    Map<String, dynamic> current,
    Map<String, dynamic>? backup,
  ) async {
    final retained = <String>{
      ..._imagePaths(current),
      ..._imagePaths(backup ?? <String, dynamic>{}),
    };
    final obsolete = <String>{};
    final dir = await _projectDirectory();
    final docs = await cutoutDirectory();
    Future<void> collect(Directory directory, {required bool cutouts}) async {
      if (!await directory.exists()) return;
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final file = entity.uri.pathSegments.last;
        final name = file.endsWith('.history')
            ? file.substring(0, file.length - '.history'.length)
            : file;
        final isCutout = cutouts && _ownedCutout.hasMatch(name);
        if (!isCutout && !_ownedProjectImage.hasMatch(file)) continue;
        final path = '${directory.path}/${isCutout ? name : file}';
        if (!retained.contains(path)) obsolete.add(path);
      }
    }

    await collect(dir, cutouts: docs.path == dir.path);
    if (docs.path != dir.path) await collect(docs, cutouts: true);
    await _cleanProjectImages(obsolete, protectLivePhotos: true,
        protectPendingPhotos: true);
  }

  Future<void> _cleanupUnusedFonts(Set<String> durableFonts) async {
    final dir = await _projectDirectory();
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File || !_ownedFont.hasMatch(entity.uri.pathSegments.last) ||
          durableFonts.contains(entity.path) ||
          _inFlightProjectFiles.contains(entity.path) ||
          _liveFontPaths().contains(entity.path)) {
        continue;
      }
      if (kIsWeb) await removeBrowserFiles({entity.path});
      await entity.delete();
    }
  }

  Future<void> _collectUnusedProjectFiles(
    Map<String, dynamic> current,
    Map<String, dynamic>? backup,
  ) async {
    try {
      await _cleanupOrphanedProjectFiles(current, backup);
      await _cleanupUnusedFonts({
        ..._fontPaths(current),
        if (backup != null) ..._fontPaths(backup),
      });
      if (kIsWeb) {
        await pruneBrowserProjectFiles({
          ..._browserPaths(current),
          if (backup != null) ..._browserPaths(backup),
        });
      }
    } catch (_) {
      // A storage cleanup failure must not interrupt project recovery.
    }
  }

  List<double> _offsetJson(Offset value) => <double>[value.dx, value.dy];

  Offset _offsetFromJson(dynamic value, [Offset fallback = Offset.zero]) {
    if (value is List && value.length >= 2 &&
        value[0] is num && value[1] is num) {
      final dx = _projectNumber(value[0]);
      final dy = _projectNumber(value[1]);
      if (dx != null && dy != null) {
        return Offset(
          dx.clamp(-100000.0, 100000.0).toDouble(),
          dy.clamp(-100000.0, 100000.0).toDouble(),
        );
      }
    }
    return fallback;
  }

  Map<String, dynamic> _offsetMapJson(Map<int, Offset> map) => {
    for (final entry in map.entries)
      entry.key.toString(): _offsetJson(entry.value),
  };

  Map<String, dynamic> _doubleMapJson(Map<int, double> map) => {
    for (final entry in map.entries)
      entry.key.toString(): entry.value,
  };

  Map<String, dynamic> _stringMapJson(Map<int, String> map) => {
    for (final entry in map.entries)
      entry.key.toString(): entry.value,
  };

  Map<String, dynamic> _colorMapJson(Map<int, Color> map) => {
    for (final entry in map.entries)
      entry.key.toString(): entry.value.value,
  };

  Future<void> _saveProject() {
    if (!_projectReadyForSave || _isRestartingProject) {
      return Future<void>.value();
    }
    final save = _saveQueue.then((_) => _saveProjectSnapshot());
    _saveQueue = save.catchError((Object _) {});
    return save;
  }

  Future<void> _loadSavedCustomFonts(Map<String, dynamic> data) async {
    final storedFonts = data['textFonts'];
    final storedPaths = data['customFontPaths'];
    if (storedFonts is! Map || storedPaths is! Map) return;
    for (final entry in storedPaths.entries) {
      final family = storedFonts[entry.key];
      if (family is! String || !family.startsWith('VotingCustomFont') ||
          entry.value is! String || _loadedCustomFontFamilies.contains(family)) continue;
      try {
        final path = entry.value as String;
        final dir = await _projectDirectory();
        if (!path.startsWith('${dir.path}/custom_font_')) continue;
        final file = projectFile(path);
        if (!await file.exists() || await file.length() > 5 * 1024 * 1024) continue;
        await ui.loadFontFromList(await file.readAsBytes(), fontFamily: family);
        _loadedCustomFontFamilies.add(family);
      } catch (_) {}
    }
  }

  Future<void> _saveProjectSnapshot() async {
    if (_isRestoringProject || _isRestartingProject) return;
    try {
      final sources = <String,File?>{
        'imageA': a, 'imageB': b,
        'inlineOriginalA': _inlineOriginalPhotos[true],
        'inlineOriginalB': _inlineOriginalPhotos[false],
      };
      final data = <String, dynamic>{
        'version': 1,
        'background': background.value,
        'frameColor': frameColor.value,
        'frameWidth': frameWidth,
        'canvasRatio': canvasRatio,
        'overlays': overlays.toList(),
        'textOverlayIds': textOverlayIds.toList(),
        'stickerOverlayIds': stickerOverlayIds.toList(),
        'textPositions': _offsetMapJson(textPositions),
        'textScales': _doubleMapJson(textScales),
        'textFonts': _stringMapJson(textFonts),
        'textAlignments': _stringMapJson(textAlignments),
        'textLetterSpacings': _doubleMapJson(textLetterSpacings),
        'boldTextOverlayIds': boldTextOverlayIds.toList(),
        'italicTextOverlayIds': italicTextOverlayIds.toList(),
        'underlineTextOverlayIds': underlineTextOverlayIds.toList(),
        'strikeTextOverlayIds': strikeTextOverlayIds.toList(),
        'textOpacities': _doubleMapJson(textOpacities),
        'textLineHeights': _doubleMapJson(textLineHeights),
        'textOutlineWidths': _doubleMapJson(textOutlineWidths),
        'textOutlineColors': _colorMapJson(textOutlineColors),
        'textCurves': _doubleMapJson(textCurves),
        'gradientTextOverlayIds': gradientTextOverlayIds.toList(),
        'customFontPaths': _stringMapJson(customFontPaths),
        'textColors': _colorMapJson(textColors),
        'textBgColors': _colorMapJson(textBgColors),
        'textBgDesigns': _stringMapJson(textBgDesigns),
        'textBgOpacities': _doubleMapJson(textBgOpacities),
        'textBgPaddings': _doubleMapJson(textBgPaddings),
        'textBgEdges': {
          for (final entry in textBgEdges.entries)
            entry.key.toString(): [
              entry.value.left, entry.value.top,
              entry.value.right, entry.value.bottom,
            ],
        },
        'textBgRadii': _doubleMapJson(textBgRadii),
        'textBgBorders': _doubleMapJson(textBgBorders),
        'textBgShadows': _doubleMapJson(textBgShadows),
        'textBgGradients': textBgGradients.toList(),
        'disabledTextBackgrounds': _disabledTextBackgrounds.toList(),
        'textGlowColors': _colorMapJson(textGlowColors),
        'textShadowStrengths': _doubleMapJson(textShadowStrengths),
        'textGlowStrengths': _doubleMapJson(textGlowStrengths),
        'tagraStickerOverlays': [
          for (final item in tagraStickerOverlays)
            {'asset': item.asset, 'position': _offsetJson(item.position), 'scale': item.scale},
        ],
        'letterOverlays': [
          for (final item in letterOverlays)
            {'asset': item.asset, 'sideA': item.sideA, 'position': _offsetJson(item.position), 'scale': item.scale},
        ],
        'leftVotingSticker': leftVotingSticker,
        'rightVotingSticker': rightVotingSticker,
        'selectedStylishFrame': selectedStylishFrame,
        'selectedReadyMadeTemplate': selectedReadyMadeTemplate,
        'templateANameEdited': _templateANameEdited,
        'templateBNameEdited': _templateBNameEdited,
        'aSideLabelText': aSideLabelText,
        'bSideLabelText': bSideLabelText,
        'aSideLabelPosition': _offsetJson(aSideLabelPosition),
        'selectedASideLabel': selectedASideLabel,
        'selectedBSideLabel': selectedBSideLabel,
        'showVs': showVs,
        'vsOffset': _offsetJson(vsOffset),
        'vsScale': vsScale,
        'vsStyle': vsStyle,
        'photoBackgrounds': {
          'a': _photoBackgrounds[true],
          'b': _photoBackgrounds[false],
        },
        'photoScales': {'a': _photoScales[true] ?? 1.0, 'b': _photoScales[false] ?? 1.0},
        'photoOffsets': {'a': _offsetJson(_photoOffsets[true] ?? Offset.zero), 'b': _offsetJson(_photoOffsets[false] ?? Offset.zero)},
        'templatePhotoScales': {
          'a': _templatePhotoScales[true] ?? 1.0,
          'b': _templatePhotoScales[false] ?? 1.0,
        },
        'templatePhotoOffsets': {
          'a': _offsetJson(_templatePhotoOffsets[true] ?? Offset.zero),
          'b': _offsetJson(_templatePhotoOffsets[false] ?? Offset.zero),
        },
      };
      final current = <String>{};
      for (final entry in sources.entries) {
        final path = await _persistProjectImage(entry.value, entry.key);
        data[entry.key] = path;
        if (path != null) current.add(path);
      }
      final prefs = await SharedPreferences.getInstance();
      final previous = _durableSnapshot;
      final previousBackupRaw = prefs.getString(_projectBackupSaveKey);
      final previousBackup = _decodeProjectSnapshot(previousBackupRaw);
      final snapshot = jsonEncode(data);
      if (snapshot != previous || _saveFailed) {
        if (snapshot != previous && previous != null) {
          if (!await prefs.setString(_projectBackupSaveKey, previous)) {
            throw StateError('Backup snapshot write failed');
          }
        }
        final nextBackup = snapshot != previous
            ? _decodeProjectSnapshot(previous) ?? previousBackup
            : previousBackup;
        final browserPaths = <String>{...current};
        final savedFonts = data['customFontPaths'] as Map<String, dynamic>;
        browserPaths.addAll(savedFonts.values.whereType<String>());
        if (kIsWeb) {
          for (final path in current) {
            final history = MaskHistory.sidecar(projectFile(path));
            if (await history.exists()) browserPaths.add(history.path);
          }
          if (nextBackup != null) {
            for (final path in _browserPaths(nextBackup)) {
              if (await projectFile(path).exists()) browserPaths.add(path);
            }
          }
          await persistBrowserFiles(browserPaths);
        }
        if (!await prefs.setString(_projectSaveKey, snapshot)) {
          throw StateError('Snapshot write failed');
        }
        _durableSnapshot = snapshot;
        try {
          final activeImages = [
            a, b, ..._inlineOriginalPhotos.values,
          ].whereType<File>().map((file) => file.path);
          final retainedImages = <String>{
            ...current,
            ..._imagePaths(nextBackup ?? <String, dynamic>{}),
            ...activeImages,
            ..._inFlightProjectFiles,
          };
          final obsolete = <String>{
            ..._imagePaths(previousBackup ?? <String, dynamic>{}),
          }..removeAll(retainedImages);
          obsolete.addAll(_pendingProjectFiles.difference(retainedImages));
          await _cleanProjectImages(obsolete, protectLivePhotos: true);
          _pendingProjectFiles
            ..removeAll(obsolete)
            ..removeAll(current);
          if (kIsWeb) {
            final obsoleteBrowser = _browserPaths(
              previousBackup ?? <String, dynamic>{},
            ).difference(browserPaths)
              ..removeAll(_liveFontPaths());
            await removeBrowserFiles(obsoleteBrowser);
          }
          if (_needsFontCleanup) {
            await _cleanupUnusedFonts({
              ..._fontPaths(data),
              if (nextBackup != null) ..._fontPaths(nextBackup),
            });
          }
        } catch (_) {
          // The new snapshot and its one-generation backup are already durable.
        }
      }
      _saveFailed = false;
    } catch (_) {
      if (mounted && !_saveFailed) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLanguage.tr('Changes could not be saved on this device.')),
          action: SnackBarAction(label: AppLanguage.tr('Retry'), onPressed: () {
            _saveFailed = false;
            unawaited(_saveProject());
          }),
        ));
      }
      _saveFailed = true;
    }
  }

  Future<void> _restoreProject() async {
    var recoveredPrevious = false;
    var repairedFields = false;
    var shouldRewrite = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      _signature.restore(prefs);
      final primaryRaw = prefs.getString(_projectSaveKey);
      final backupRaw = prefs.getString(_projectBackupSaveKey);
      final backupData = _decodeProjectSnapshot(backupRaw);
      if ((primaryRaw == null || primaryRaw.isEmpty) &&
          (backupRaw == null || backupRaw.isEmpty)) {
        _applyFirstLaunchDefaultDesign();
        unawaited(_collectUnusedProjectFiles(const {}, null));
        _projectReadyForSave = true;
        _projectChangedDuringRestore = true;
        return;
      }

      var decoded = _decodeProjectSnapshot(primaryRaw);
      if (decoded == null) {
        decoded = backupData;
        if (decoded == null) {
          if (mounted) {
            msg('Saved project could not be restored. Your saved data has been kept.');
          }
          return;
        }
        recoveredPrevious = true;
      }
      final data = _sanitizeProjectData(decoded);
      repairedFields = jsonEncode(data) != jsonEncode(decoded);
      shouldRewrite = recoveredPrevious || repairedFields;
      // The backup is readable, but the primary has not been committed yet.
      _durableSnapshot = recoveredPrevious ? null : primaryRaw;
      if (kIsWeb) {
        await restoreBrowserFiles({
          ..._browserPaths(data),
          if (backupData != null) ..._browserPaths(backupData),
        });
      }
      // Recover a missing photo from the previous snapshot without replacing
      // the current text, template, or the other side's valid portrait.
      if (backupData != null) {
        for (final sideA in [true, false]) {
          final suffix = sideA ? 'A' : 'B';
          final sideKey = sideA ? 'a' : 'b';
          final imageKey = 'image$suffix';
          final originalKey = 'inlineOriginal$suffix';
          final currentPath = _projectPath(data[imageKey]);
          final backupPath = _projectPath(backupData[imageKey]);
          if (currentPath == null || projectFile(currentPath).existsSync() ||
              backupPath == null || !projectFile(backupPath).existsSync()) continue;
          data[imageKey] = backupPath;
          final original = _projectPath(backupData[originalKey]);
          data[originalKey] = original != null && projectFile(original).existsSync()
              ? original : null;
          for (final key in ['photoBackgrounds', 'photoScales', 'photoOffsets',
              'templatePhotoScales', 'templatePhotoOffsets']) {
            final current = data[key];
            final previous = backupData[key];
            final values = current is Map
                ? Map<String, dynamic>.from(current)
                : <String, dynamic>{};
            if (previous is Map && previous.containsKey(sideKey)) {
              values[sideKey] = previous[sideKey];
            } else {
              values.remove(sideKey);
            }
            data[key] = values;
          }
          repairedFields = true;
          shouldRewrite = true;
        }
      }
      _needsFontCleanup = _fontPaths(data).isNotEmpty ||
          (backupData != null && _fontPaths(backupData).isNotEmpty);
      final cleanup = _collectUnusedProjectFiles(data, backupData);
      if (_imagePaths(data).isNotEmpty ||
          (backupData != null && _imagePaths(backupData).isNotEmpty) ||
          _needsFontCleanup) {
        await cleanup;
      } else {
        unawaited(cleanup);
      }
      final imageAPath = _projectPath(data['imageA']);
      final imageBPath = _projectPath(data['imageB']);
      final imageA = imageAPath == null ? null : projectFile(imageAPath);
      final imageB = imageBPath == null ? null : projectFile(imageBPath);

      await _loadSavedCustomFonts(data);
      if (!mounted) return;
      final preservePhotoA = _photoSidesChangedDuringRestore.contains(true);
      final preservePhotoB = _photoSidesChangedDuringRestore.contains(false);
      _isApplyingRestoredProjectState = true;
      setState(() {
        if (!preservePhotoA) {
          a = imageA != null && imageA.existsSync() ? imageA : null;
        }
        if (!preservePhotoB) {
          b = imageB != null && imageB.existsSync() ? imageB : null;
        }
        _inlineOriginalPhotos.clear();
        for (final side in [true, false]) {
          if (_photoSidesChangedDuringRestore.contains(side)) continue;
          final path = data[side ? 'inlineOriginalA' : 'inlineOriginalB'];
          if (path is String && path.isNotEmpty && projectFile(path).existsSync() && (side ? a : b) != null) {
            _inlineOriginalPhotos[side] = projectFile(path);
          }
        }
        background = Color((_projectNumber(data['background'])?.toInt() ?? const Color(0xFF000000).value).clamp(0, 0xffffffff).toInt());
        frameColor = Color((_projectNumber(data['frameColor'])?.toInt() ?? gold.value).clamp(0, 0xffffffff).toInt());
        frameWidth = (_projectNumber(data['frameWidth']) ?? 3).clamp(0.0, 24.0).toDouble();
        canvasRatio = (_projectNumber(data['canvasRatio']) ?? 4 / 3).clamp(0.5, 3.0).toDouble();
        overlays
          ..clear()
          ..addAll((_projectList(data['overlays'])).whereType<String>());
        textOverlayIds
          ..clear()
          ..addAll((_projectList(data['textOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        stickerOverlayIds
          ..clear()
          ..addAll((_projectList(data['stickerOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        textPositions.clear();
        final positions = data['textPositions'];
        if (positions is Map) {
          for (final entry in positions.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null) textPositions[index] = _offsetFromJson(entry.value);
          }
        }
        textScales.clear();
        final scales = data['textScales'];
        if (scales is Map) {
          for (final entry in scales.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) textScales[index] = (entry.value as num).toDouble();
          }
        }
        textFonts.clear();
        final fonts = data['textFonts'];
        if (fonts is Map) {
          for (final entry in fonts.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && entry.value is String) textFonts[index] = entry.value as String;
          }
        }
        textAlignments.clear();
        final savedAlignments = data['textAlignments'];
        if (savedAlignments is Map) {
          for (final entry in savedAlignments.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && (entry.value == 'left' || entry.value == 'center' || entry.value == 'right')) {
              textAlignments[index] = entry.value as String;
            }
          }
        }
        textLetterSpacings.clear();
        final savedSpacings = data['textLetterSpacings'];
        if (savedSpacings is Map) {
          for (final entry in savedSpacings.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textLetterSpacings[index] = (entry.value as num).toDouble().clamp(-1.0, 8.0).toDouble();
            }
          }
        }
        boldTextOverlayIds
          ..clear()
          ..addAll((_projectList(data['boldTextOverlayIds'])).whereType<num>().map((v) => v.toInt()));

        italicTextOverlayIds
          ..clear()
          ..addAll((_projectList(data['italicTextOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        underlineTextOverlayIds
          ..clear()
          ..addAll((_projectList(data['underlineTextOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        strikeTextOverlayIds
          ..clear()
          ..addAll((_projectList(data['strikeTextOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        textOpacities.clear();
        final storedOpacities = data['textOpacities'];
        if (storedOpacities is Map) {
          for (final entry in storedOpacities.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textOpacities[index] = (entry.value as num).toDouble().clamp(0.1, 1.0).toDouble();
            }
          }
        }
        textLineHeights.clear();
        final storedLineHeights = data['textLineHeights'];
        if (storedLineHeights is Map) {
          for (final entry in storedLineHeights.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textLineHeights[index] = (entry.value as num).toDouble().clamp(0.8, 2.5).toDouble();
            }
          }
        }

        textOutlineWidths.clear();
        final savedStrokeWidths = data['textOutlineWidths'];
        if (savedStrokeWidths is Map) {
          for (final entry in savedStrokeWidths.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textOutlineWidths[index] = (entry.value as num).toDouble().clamp(0.0, 8.0).toDouble();
            }
          }
        }
        textOutlineColors.clear();
        final savedStrokeColors = data['textOutlineColors'];
        if (savedStrokeColors is Map) {
          for (final entry in savedStrokeColors.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textOutlineColors[index] = Color((entry.value as num).toInt().clamp(0, 0xffffffff).toInt());
            }
          }
        }
        textCurves.clear();
        final savedCurves = data['textCurves'];
        if (savedCurves is Map) {
          for (final entry in savedCurves.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textCurves[index] = (entry.value as num).toDouble().clamp(-1.0, 1.0).toDouble();
            }
          }
        }
        gradientTextOverlayIds
          ..clear()
          ..addAll((_projectList(data['gradientTextOverlayIds'])).whereType<num>().map((v) => v.toInt()));
        customFontPaths.clear();
        final savedCustomFonts = data['customFontPaths'];
        if (savedCustomFonts is Map) {
          for (final entry in savedCustomFonts.entries) {
            final index = int.tryParse(entry.key.toString());
            final family = textFonts[index];
            if (index != null && entry.value is String &&
                family != null && _loadedCustomFontFamilies.contains(family)) {
              customFontPaths[index] = entry.value as String;
            }
          }
        }
        textBgDesigns.clear();
        final savedDesigns = data['textBgDesigns'];
        if (savedDesigns is Map) {
          for (final entry in savedDesigns.entries) {
            final index = int.tryParse(entry.key.toString());
            final name = entry.value;
            if (index != null && name is String &&
                (name == 'solid' || premiumTextBackgrounds.containsKey(name))) {
              textBgDesigns[index] = name;
            }
          }
        }
        void readBgColors() {
          textBgColors.clear();
          final saved = data['textBgColors'];
          if (saved is Map) {
            for (final e in saved.entries) {
              final i = int.tryParse(e.key.toString());
              if (i != null && _projectNumber(e.value) != null) textBgColors[i] = Color((e.value as num).toInt().clamp(0, 0xffffffff).toInt());
            }
          }
        }
        void readBgValues(String key, Map<int, double> dest, double max) {
          dest.clear();
          final saved = data[key];
          if (saved is Map) {
            for (final e in saved.entries) {
              final i = int.tryParse(e.key.toString());
              if (i != null && _projectNumber(e.value) != null) {
                dest[i] = (e.value as num).toDouble().clamp(0.0, max).toDouble();
              }
            }
          }
        }
        readBgColors();
        readBgValues('textBgOpacities', textBgOpacities, 1);
        readBgValues('textBgPaddings', textBgPaddings, 24);
        textBgEdges.clear();
        final savedEdges = data['textBgEdges'];
        if (savedEdges is Map) {
          for (final entry in savedEdges.entries) {
            final index = int.tryParse(entry.key.toString());
            final values = entry.value;
            if (index == null || values is! List || values.length != 4) continue;
            double edge(int i) => _backgroundEdgeLimit(_projectNumber(values[i]) ?? 0);
            textBgEdges[index] = EdgeInsets.fromLTRB(edge(0), edge(1), edge(2), edge(3));
          }
        }
        readBgValues('textBgRadii', textBgRadii, 36);
        readBgValues('textBgBorders', textBgBorders, 6);
        readBgValues('textShadowStrengths', textShadowStrengths, 1);
        readBgValues('textBgShadows', textBgShadows, 24);
        _disabledTextBackgrounds
          ..clear()
          ..addAll((_projectList(data['disabledTextBackgrounds']))
              .whereType<int>());
        textBgGradients..clear()..addAll(
          (_projectList(data['textBgGradients'])).whereType<num>().map((e) => e.toInt()));
        textColors.clear();
        final colors = data['textColors'];
        if (colors is Map) {
          for (final entry in colors.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textColors[index] = Color((entry.value as num).toInt().clamp(0, 0xffffffff).toInt());
            }
          }
        }

        textGlowColors.clear();
        final savedGlowColors = data['textGlowColors'];
        if (savedGlowColors is Map) {
          for (final entry in savedGlowColors.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textGlowColors[index] = Color((entry.value as num).toInt().clamp(0, 0xffffffff).toInt());
            }
          }
        }

        textGlowStrengths.clear();
        final savedGlowStrengths = data['textGlowStrengths'];
        if (savedGlowStrengths is Map) {
          for (final entry in savedGlowStrengths.entries) {
            final index = int.tryParse(entry.key.toString());
            if (index != null && _projectNumber(entry.value) != null) {
              textGlowStrengths[index] =
                  (entry.value as num).toDouble().clamp(0.0, 200.0).toDouble();
            }
          }
        }
        tagraStickerOverlays
          ..clear()
          ..addAll((_projectList(data['tagraStickerOverlays'])).whereType<Map<Object?, Object?>>().map((item) {
            final overlay = _TagraStickerOverlay(asset: item['asset'] as String);
            overlay.position = _offsetFromJson(item['position']);
            overlay.scale = (_projectNumber(item['scale']) ?? 1.0).clamp(0.1, 8.0).toDouble();
            return overlay;
          }));
        letterOverlays
          ..clear()
          ..addAll((_projectList(data['letterOverlays'])).whereType<Map<Object?, Object?>>().map((item) {
            final overlay = _LetterStyleOverlay(asset: item['asset'] as String, sideA: item['sideA'] as bool? ?? true);
            overlay.position = _offsetFromJson(item['position'], const Offset(30, 30));
            overlay.scale = (_projectNumber(item['scale']) ?? 1.0).clamp(0.1, 8.0).toDouble();
            return overlay;
          }));
        leftVotingSticker = VotingStickerCatalog.migrate(
          _projectString(data['leftVotingSticker']),
        );
        rightVotingSticker = VotingStickerCatalog.migrate(
          _projectString(data['rightVotingSticker']),
        );
        selectedStylishFrame = _projectString(data['selectedStylishFrame']);
        selectedReadyMadeTemplate = _projectString(data['selectedReadyMadeTemplate']);
        _templateANameEdited = _projectBool(data['templateANameEdited']) ?? false;
        _templateBNameEdited = _projectBool(data['templateBNameEdited']) ?? false;
        aSideLabelText = _projectString(data['aSideLabelText']) ?? 'A SIDE';
        bSideLabelText = _projectString(data['bSideLabelText']) ?? 'B SIDE';
        aSideLabelPosition = _offsetFromJson(data['aSideLabelPosition']);
        selectedASideLabel = _projectString(data['selectedASideLabel']);
        selectedBSideLabel = _projectString(data['selectedBSideLabel']);
        showVs = _projectBool(data['showVs']) ?? true;
        vsOffset = _offsetFromJson(data['vsOffset']);
        vsScale = (_projectNumber(data['vsScale']) ?? 1.0).clamp(0.25, 5.0).toDouble();
        vsStyle = _projectString(data['vsStyle']) ?? 'Classic';
        final photoBackgrounds = data['photoBackgrounds'];
        if (photoBackgrounds is Map) {
          for (final sideA in [true, false]) {
            if (_photoSidesChangedDuringRestore.contains(sideA)) {
              _photoBackgrounds.remove(sideA);
              continue;
            }
            final preset = photoBackgrounds[sideA ? 'a' : 'b'];
            if (preset is String && (_photoPalettes.containsKey(preset) || PhotoScene.byId.containsKey(preset))) {
              _photoBackgrounds[sideA] = preset;
            }
          }
        }
        final photoScales = data['photoScales'];
        if (photoScales is Map) {
          if (!preservePhotoA) {
            _photoScales[true] = (_projectNumber(photoScales['a']) ?? 1.0).clamp(0.5, 5.0).toDouble();
          }
          if (!preservePhotoB) {
            _photoScales[false] = (_projectNumber(photoScales['b']) ?? 1.0).clamp(0.5, 5.0).toDouble();
          }
        }
        final photoOffsets = data['photoOffsets'];
        if (photoOffsets is Map) {
          if (!preservePhotoA) _photoOffsets[true] = _offsetFromJson(photoOffsets['a']);
          if (!preservePhotoB) _photoOffsets[false] = _offsetFromJson(photoOffsets['b']);
        }

        final templatePhotoScales = data['templatePhotoScales'];
        if (templatePhotoScales is Map) {
          if (!preservePhotoA) {
            _templatePhotoScales[true] =
                (_projectNumber(templatePhotoScales['a']) ?? 1.0).clamp(0.5, 8.0).toDouble();
          }
          if (!preservePhotoB) {
            _templatePhotoScales[false] =
                (_projectNumber(templatePhotoScales['b']) ?? 1.0).clamp(0.5, 8.0).toDouble();
          }
        }
        final templatePhotoOffsets = data['templatePhotoOffsets'];
        if (templatePhotoOffsets is Map) {
          if (!preservePhotoA) {
            _templatePhotoOffsets[true] =
                _offsetFromJson(templatePhotoOffsets['a']);
          }
          if (!preservePhotoB) {
            _templatePhotoOffsets[false] =
                _offsetFromJson(templatePhotoOffsets['b']);
          }
        }

        if (selectedReadyMadeTemplate == KingNumberOneTemplate.id) {
          canvasRatio = KingNumberOneTemplate.aspectRatio;
          // Migrate only the old, unedited default letters.
          if (!_templateANameEdited && aSideLabelText == 'E') {
            aSideLabelText = 'A';
          }
          if (!_templateBNameEdited &&
              (bSideLabelText == 'M' || bSideLabelText == 'P')) {
            bSideLabelText = 'B';
          }
        }
        // Old saved projects may refer to templates no longer installed.
        // Return to the classic canvas without clearing either saved photo,
        // text, or any data for templates that still exist.
        if (selectedReadyMadeTemplate != null &&
            !_readyTemplateOptions.any(
              (template) => template.key == selectedReadyMadeTemplate)) {
          selectedReadyMadeTemplate = null;
          _templateANameEdited = false;
          _templateBNameEdited = false;
          canvasRatio = 4 / 3;
          background = dark;
          frameColor = gold;
          frameWidth = 3;
        }

        showTextTools = false;
      });
      _isApplyingRestoredProjectState = false;
      _projectReadyForSave = true;
      if (recoveredPrevious) {
        msg('Recovered the previous saved project. Some recent changes may be missing.');
      } else if (repairedFields) {
        msg('Some damaged project settings were reset. Your poster content was preserved.');
      }
    } catch (_) {
      if (mounted) {
        msg('Saved project could not be fully restored. Your saved data has been kept.');
      }
    } finally {
      _isApplyingRestoredProjectState = false;
      final needsSave = shouldRewrite || _projectChangedDuringRestore;
      _projectChangedDuringRestore = false;
      _isRestoringProject = false;
      if (mounted) {
        super.setState(() {});
        if (needsSave) unawaited(_saveProject());
      }
    }
  }

  Future<void> restartProject() async {
    if (_isRestartingProject || _isRestoringProject || busy ||
        _androidGalleryOpen || _cutoutEditing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr('نیا پروجیکٹ شروع کریں؟')),
        content: Text(AppLanguage.tr('موجودہ محفوظ پروجیکٹ صاف ہو جائے گا۔ کیا آپ جاری رکھنا چاہتے ہیں؟')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppLanguage.tr('Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppLanguage.tr('Restart'))),
        ],
      ),
    );
    if (confirmed != true || !mounted || _isRestartingProject ||
        _isRestoringProject || busy || _androidGalleryOpen || _cutoutEditing) return;
    final oldImages = <String>{
      ...[a, b, ..._inlineOriginalPhotos.values].whereType<File>().map((f) => f.path),
    };
    final oldBrowserPaths = <String>{};
    super.setState(() => _isRestartingProject = true);
    _autoSaveTimer?.cancel();
    try {
      // Wait for autosaves and in-flight project file writes before cleanup.
      await _saveQueue;
      if (_inFlightProjectOperations.isNotEmpty) {
        await Future.wait(_inFlightProjectOperations.toList());
      }
      await _saveQueue;
      final prefs = await SharedPreferences.getInstance();
      if (_durableSnapshot case final String snapshot) {
        final old = _decodeProjectSnapshot(snapshot);
        if (old != null) {
          oldImages.addAll(_imagePaths(old));
          if (kIsWeb) oldBrowserPaths.addAll(_browserPaths(old));
        }
      }
      final backup = _decodeProjectSnapshot(prefs.getString(_projectBackupSaveKey));
      if (backup != null) {
        oldImages.addAll(_imagePaths(backup));
        if (kIsWeb) oldBrowserPaths.addAll(_browserPaths(backup));
      }
      if (prefs.containsKey(_projectBackupSaveKey) &&
          !await prefs.remove(_projectBackupSaveKey)) {
        throw StateError('Could not remove the backup project');
      }
      if (!await prefs.remove(_projectSaveKey)) {
        throw StateError('Could not remove the saved project');
      }
    } catch (_) {
      if (!mounted) return;
      super.setState(() => _isRestartingProject = false);
      _scheduleProjectSave();
      msg('Could not restart. Your current poster is still open.');
      return;
    }

    try {
      await _cleanProjectImages(oldImages);
      if (kIsWeb) await removeBrowserFiles(oldBrowserPaths);
      final dir = await _projectDirectory();
      if (await dir.exists()) await dir.delete(recursive: true);
      _pendingProjectFiles.clear();
      _inFlightProjectFiles.clear();
    } catch (_) {
      // The saved project was cleared. Leftover files cannot restore it.
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const Editor()),
      (_) => false,
    );
  }

  Future<void> _changeAppLanguage(String language) async {
    if (!AppLanguage.languages.containsKey(language)) return;
    if (AppLanguage.current != language && mounted) {
      setState(() => AppLanguage.current = language);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppLanguage.preferenceKey, language);
    } catch (_) {
      // The selected language remains active for the current session.
    }
  }

  static const String _votingProPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.awasigogera.votingpro';

  Future<void> _shareVotingProApp() async {
    try {
      await Share.share(
        'Voting Pro — Poster Maker\n'
        'Download Voting Pro from Google Play:\n'
        '$_votingProPlayStoreUrl',
        subject: 'Voting Pro',
      );
    } catch (_) {
      msg('Could not share the app');
    }
  }

  // Update notifications do not modify poster state or trigger autosave.
  Future<void> _openPlayUpdateStore() async {
    final updates = _playUpdate;
    if (updates == null || !mounted) return;
    if (busy || _cutoutEditing || _isRestoringProject || _isRestartingProject ||
        _androidGalleryOpen || isExportingPoster ||
        _inFlightProjectOperations.isNotEmpty) {
      msg('Finish the current edit before updating.');
      return;
    }
    if (!_projectReadyForSave) {
      msg('Autosave is off. Export your poster before leaving.');
      return;
    }
    super.setState(() => _installingUpdate = true);
    try {
      _autoSaveTimer?.cancel();
      await _saveProject();
      await _saveQueue;
      if (!mounted) return;
      if (_saveFailed) {
        msg('Save your project before updating.');
        return;
      }
      await updates.client.openStore();
    } catch (_) {
      if (mounted) msg('Could not open Google Play.');
    } finally {
      if (mounted) super.setState(() => _installingUpdate = false);
    }
  }

  Future<void> _showUpdateCheckError() async {
    if (!mounted) return;
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr('Update App')),
        content: Text(AppLanguage.tr(
          'Could not check for updates. Try again later or open Google Play.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLanguage.tr('Close')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLanguage.tr('Google Play')),
          ),
        ],
      ),
    );
    if (open == true && mounted) await _openPlayUpdateStore();
  }

  Future<void> _installDownloadedUpdate() async {
    final updates = _playUpdate;
    if (updates == null || _installingUpdate || !mounted) return;
    // Do not restart while a gallery/file/export/brush operation is underway.
    if (busy || _cutoutEditing || _isRestoringProject || _isRestartingProject ||
        _androidGalleryOpen || isExportingPoster ||
        _inFlightProjectOperations.isNotEmpty) {
      msg('Finish the current edit before updating.');
      return;
    }
    if (!_projectReadyForSave) {
      msg('Autosave is off. Export your poster before leaving.');
      return;
    }
    super.setState(() => _installingUpdate = true);
    try {
      _autoSaveTimer?.cancel();
      await _saveProject();
      await _saveQueue;
      if (!mounted) return;
      if (_saveFailed) {
        msg('Save your project before updating.');
        return;
      }
      if (!await updates.complete() && mounted) {
        msg('Could not install the update. Please try again.');
      }
    } finally {
      if (mounted) super.setState(() => _installingUpdate = false);
    }
  }

  Future<void> _requestPlayUpdate({bool checkFirst = false}) async {
    final updates = _playUpdate;
    if (updates == null || _updateCommandRunning || updates.acting) return;
    _updateCommandRunning = true;
    updates.setMinimized(false);
    try {
      final info = checkFirst ||
              updates.info.status == PlayUpdateStatus.failed ||
              updates.info.status == PlayUpdateStatus.canceled
          ? await updates.check()
          : updates.info;
      if (!mounted) return;
      switch (info.status) {
        case PlayUpdateStatus.current:
          msg('Voting Pro is up to date.');
          break;
        case PlayUpdateStatus.downloaded:
          await _installDownloadedUpdate();
          break;
        case PlayUpdateStatus.available:
          final started = await updates.start();
          if (!mounted) return;
          if (started.status == PlayUpdateStatus.storeOnly) {
            await _openPlayUpdateStore();
          } else if (started.status == PlayUpdateStatus.failed ||
              started.status == PlayUpdateStatus.unknown) {
            await _showUpdateCheckError();
          } else if (started.status == PlayUpdateStatus.current) {
            msg('Voting Pro is up to date.');
          }
          break;
        case PlayUpdateStatus.storeOnly:
          await _openPlayUpdateStore();
          break;
        case PlayUpdateStatus.unknown:
        case PlayUpdateStatus.failed:
        case PlayUpdateStatus.canceled:
          await _showUpdateCheckError();
          break;
        case PlayUpdateStatus.pending:
        case PlayUpdateStatus.downloading:
        case PlayUpdateStatus.installing:
          // The expanded banner already shows the current Play status.
          break;
      }
    } finally {
      _updateCommandRunning = false;
    }
  }

  Future<void> _showPrivacyPolicy() async {
    final html = await DefaultAssetBundle.of(context)
        .loadString('docs/privacy-policy.html');
    if (!mounted) return;
    // The bundled page and the Play listing use the same policy source.
    final paragraphs = RegExp(r'<(h1|h2|p)>(.*?)</\1>', dotAll: true)
        .allMatches(html)
        .map((match) => match.group(2)!.replaceAll(RegExp(r'<[^>]*>'), ''))
        .join('\n\n');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr('Privacy Policy')),
        content: SingleChildScrollView(
          child: SelectableText(paragraphs, textDirection: TextDirection.ltr),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLanguage.tr('Close')),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsDrawer() {
    return Directionality(
      textDirection: AppLanguage.direction,
      child: Drawer(
        backgroundColor: const Color(0xFF101827),
        width: (MediaQuery.sizeOf(context).width * 0.82)
            .clamp(260.0, 340.0).toDouble(),
        child: SafeArea(
          child: ListView(
            key: const ValueKey('settings-safe-content'),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
            children: [
              Row(
                children: [
                  const Icon(Icons.workspace_premium, color: gold, size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Voting Pro',
                      style: TextStyle(color: gold, fontSize: 20,
                          fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    tooltip: AppLanguage.tr('Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 21),
                  ),
                ],
              ),
              const Divider(color: Color(0xFF303B50), height: 26),
              Text(AppLanguage.tr('App Language'),
                style: const TextStyle(color: gold,
                  fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              for (final entry in AppLanguage.languages.entries) ...[
                _languageOption(entry.key, entry.value),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 20),
              const Divider(color: Color(0xFF303B50)),
              const SizedBox(height: 10),
              Material(
                color: const Color(0xFF26374D),
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  leading: const Icon(Icons.share_rounded, color: mint),
                  title: Text(AppLanguage.tr('Share App'),
                    textDirection: AppLanguage.direction,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                    color: Colors.white70),
                  onTap: () {
                    Navigator.of(context).pop();
                    _shareVotingProApp();
                  },
                ),
              ),
              if (_playUpdate != null)
                ListTile(
                  leading: const Icon(Icons.system_update, color: gold),
                  title: Text(AppLanguage.tr('Update App')),
                  trailing: const Icon(Icons.chevron_right_rounded,
                    color: Colors.white70),
                  onTap: () {
                    Navigator.of(context).pop();
                    unawaited(_requestPlayUpdate(checkFirst: true));
                  },
                ),
              ListTile(
                key: const ValueKey('settings-guide'),
                leading: const Icon(Icons.school_outlined, color: gold),
                title: Text(AppLanguage.tr('How to use Voting Pro')),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                onTap: () {
                  _guideRequested = true;
                  Navigator.of(context).pop();
                  unawaited(_showEditorGuide());
                },
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined, color: mint),
                title: Text(AppLanguage.tr('Privacy Policy')),
                onTap: _showPrivacyPolicy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _languageOption(String code, String label) {
    final selected = AppLanguage.current == code;
    return Material(
      color: selected ? const Color(0xFF30334A) : const Color(0xFF1B2638),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: Icon(Icons.language_rounded,
          color: selected ? gold : Colors.white70),
        title: Text(label, textDirection: code == 'ur'
            ? TextDirection.rtl : TextDirection.ltr),
        trailing: selected
            ? const Icon(Icons.check_circle_rounded, color: mint)
            : const Icon(Icons.circle_outlined, color: Colors.white38),
        onTap: () async {
          Navigator.of(context).pop();
          await _changeAppLanguage(code);
        },
      ),
    );
  }

  // Panel visibility is transient and does not need a project snapshot.
  void _closeEditorOptions() {
    if (_editorOptions != null) super.setState(() => _editorOptions = null);
  }

  void _toggleEditorOptions(_EditorOptions options) => super.setState(() {
    _photoPanel = null;
    _editorOptions = _editorOptions == options ? null : options;
  });

  void vsStylesTool() => _toggleEditorOptions(_EditorOptions.vs);

  void stylishFramesTool() =>
      _toggleEditorOptions(_EditorOptions.stylishFrames);

  Widget _assetOptions({
    required List<(String, String)> options,
    required bool Function(String) isSelected,
    required ValueChanged<String> onSelect,
    double itemHeight = 72,
    Widget Function(String)? artworkBuilder,
  }) {
    return GridView.builder(
      primary: false,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180,
        mainAxisExtent: itemHeight,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final (name, asset) = options[index];
        final selected = isSelected(asset);
        return Semantics(
          selected: selected,
          button: true,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(4),
              side: BorderSide(color: selected ? gold : Colors.white24),
            ),
            onPressed: () => onSelect(asset),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: artworkBuilder?.call(asset) ??
                      (SideLabelArtwork.supports(asset)
                          ? SideLabelArtwork(asset)
                          : FrameArtwork(asset,
                              fit: BoxFit.contain, thumbnail: true)),
                ),
                if (name.isNotEmpty)
                  Text(
                    AppLanguage.tr(name),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _votingStickerOptions() {
    final current = _votingStickerSideA ? leftVotingSticker : rightVotingSticker;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 3, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('voting-sticker-side-A'),
                  onPressed: () => setState(() => _votingStickerSideA = true),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: _votingStickerSideA
                        ? const Color(0x5547D9E7)
                        : null,
                    side: BorderSide(
                      color: _votingStickerSideA ? gold : Colors.white24,
                    ),
                  ),
                  child: const Text('A'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('voting-sticker-side-B'),
                  onPressed: () => setState(() => _votingStickerSideA = false),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: !_votingStickerSideA
                        ? const Color(0x5547D9E7)
                        : null,
                    side: BorderSide(
                      color: !_votingStickerSideA ? gold : Colors.white24,
                    ),
                  ),
                  child: const Text('B'),
                ),
              ),
              IconButton(
                key: const ValueKey('remove-voting-sticker'),
                tooltip: AppLanguage.tr('Remove sticker from selected side'),
                onPressed: current == null
                    ? null
                    : () => setState(() {
                          if (_votingStickerSideA) {
                            leftVotingSticker = null;
                          } else {
                            rightVotingSticker = null;
                          }
                        }),
                icon: const Icon(Icons.delete_outline, size: 22),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            key: const ValueKey('premium-voting-stickers-grid'),
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 180,
              mainAxisExtent: 86,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: VotingStickerCatalog.designs.length,
            itemBuilder: (context, index) {
              final design = VotingStickerCatalog.designs[index];
              final selected = design.id == current;
              return OutlinedButton(
                key: ValueKey('voting-sticker-choice-' + design.id),
                style: OutlinedButton.styleFrom(
                  backgroundColor: selected
                      ? const Color(0x443A3117)
                      : const Color(0xFF142036),
                  side: BorderSide(
                    color: selected ? gold : Colors.white24,
                    width: selected ? 2 : 1,
                  ),
                  padding: const EdgeInsets.all(4),
                ),
                onPressed: () => setState(() {
                  if (_votingStickerSideA) {
                    leftVotingSticker = design.id;
                  } else {
                    rightVotingSticker = design.id;
                  }
                }),
                child: Column(
                  children: [
                    Expanded(
                      child: PremiumVotingSticker(id: design.id),
                    ),
                    Text(
                      design.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _editVotingSticker(bool sideA) {
    setState(() {
      _votingStickerSideA = sideA;
      _editorOptions = _EditorOptions.votingStickers;
    });
  }

  String _assetOptionName(String asset, [String prefix = '']) => asset
      .split('/')
      .last
      .replaceFirst(prefix, '')
      .replaceAll('.png', '')
      .replaceAll('_', ' ');

  void msg(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLanguage.tr(s), textDirection: AppLanguage.direction)));
  }

  Future<void> pick(bool sideA) async {
    await _pickPhoto(sideA);
  }

  Future<void> _pickPhoto(
    bool sideA, {
    bool Function()? isCurrent,
    bool keepRemoverOpen = false,
  }) async {
    if (!mounted || _isRestartingProject || _cutoutEditing ||
        !(isCurrent?.call() ?? true)) {
      return;
    }
    // A delayed gallery result must not overwrite a newer choice for this side.
    final recoverable = _usesAndroidGallery;
    if (recoverable && _androidGalleryOpen) return;
    final revision = (_photoPickRevisions[sideA] ?? 0) + 1;
    _photoPickRevisions[sideA] = revision;
    bool canApply() =>
        mounted &&
        !_isRestartingProject &&
        _photoPickRevisions[sideA] == revision &&
        !_cutoutEditing &&
        (isCurrent?.call() ?? true);
    SharedPreferences? prefs;
    if (recoverable) _androidGalleryOpen = true;
    try {
      if (recoverable) {
        prefs = await SharedPreferences.getInstance();
        if (!canApply()) return;
        if (!await prefs.setString(_galleryTargetKey, sideA ? 'a' : 'b')) {
          throw StateError('Could not save gallery target');
        }
      }
      final x = await picker.pickImage(source: ImageSource.gallery);
      if (x == null || !canApply()) return;
      await _usePickedPhoto(x, sideA, canApply, keepRemoverOpen: keepRemoverOpen);
      if (recoverable && mounted) await _saveProject();
    } catch (_) {
      if (canApply()) msg('Could not select the photo.');
    } finally {
      if (recoverable) {
        try {
          await prefs?.remove(_galleryTargetKey);
        } catch (_) {
          // The platform picker consumes each completed result once.
        } finally {
          _androidGalleryOpen = false;
        }
      }
    }
  }

  @visibleForTesting
  Future<void> recoverGalleryPhoto() async {
    SharedPreferences? prefs;
    String? side;
    try {
      prefs = await SharedPreferences.getInstance();
      side = prefs.getString(_galleryTargetKey);
      final response = await picker.retrieveLostData();
      final recovered = response.files;
      if (!mounted || (side != 'a' && side != 'b')) return;
      if (response.exception != null) throw response.exception!;
      if (recovered == null || recovered.isEmpty) return;
      await _usePickedPhoto(
        recovered.first,
        side == 'a',
        () => mounted && !_isRestartingProject,
      );
      await _saveProject();
    } catch (_) {
      // Drain platform recovery on startup, but report an import failure
      // only when this project actually has a pending photo selection.
      // A recovery error without a target cannot affect either portrait.
      if (side == 'a' || side == 'b') {
        msg('Could not select the photo.');
      }
    } finally {
      try {
        await prefs?.remove(_galleryTargetKey);
      } catch (_) {
        // The platform picker consumes each completed result once.
      } finally {
        _androidGalleryOpen = false;
      }
    }
  }

  Future<void> _usePickedPhoto(
    XFile x,
    bool sideA,
    bool Function() canApply, {
    bool keepRemoverOpen = false,
  }) async {
    final operationDone = Completer<void>();
    _inFlightProjectOperations.add(operationDone.future);
    File? createdFile;
    String? targetPath;
    var applied = false;
    try {
      final projectDir = await _projectDirectory();
      final extension = x.name.contains('.')
          ? x.name.split('.').last.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')
          : 'jpg';
      final uniqueName =
          '${sideA ? 'side_a' : 'side_b'}_${DateTime.now().microsecondsSinceEpoch}.${extension.isEmpty ? 'jpg' : extension}';
      targetPath = '${projectDir.path}/$uniqueName';
      _inFlightProjectFiles.add(targetPath);
      final newImageFile = kIsWeb
          ? await projectFile(targetPath).writeAsBytes(await x.readAsBytes())
          : await File(x.path).copy(targetPath);
      createdFile = newImageFile;
      if (!canApply()) return;
      if (!kIsWeb) await FileImage(newImageFile).evict();
      if (!canApply()) return;

      final previousPhoto = sideA ? a : b;
      if (previousPhoto != null) {
        _pendingProjectFiles.add(previousPhoto.path);
        unawaited(projectImageProvider(previousPhoto).evict());
      }
      _pendingProjectFiles.add(newImageFile.path);
      if (_isRestoringProject) {
        _photoSidesChangedDuringRestore.add(sideA);
      }
      setState(() {
        if (sideA) {
          a = newImageFile;
        } else {
          b = newImageFile;
        }

        // A replacement photo starts with its own default crop/zoom.
        // Keep the opposite side's photo and transform untouched.
        _photoBackgrounds.remove(sideA);
        final original = _inlineOriginalPhotos.remove(sideA);
        if (original != null) _pendingProjectFiles.add(original.path);
        _photoSourceRevisions.update(sideA, (revision) => revision + 1,
            ifAbsent: () => 1);
        _photoPanel = null;
        showTextTools = false;
        _editorOptions = null;
        _photoScales[sideA] = 1.0;
        _photoOffsets[sideA] = Offset.zero;
        _photoStartScales[sideA] = 1.0;
        _templatePhotoScales[sideA] = 1.0;
        _templatePhotoOffsets[sideA] = Offset.zero;
        // Explicitly choosing a photo overrides the sticky text lock.
        if (keepRemoverOpen) {
          _setMainRemoverSide(sideA);
        } else {
          _clearCanvasSelection();
          if (selectedReadyMadeTemplate == null) {
            _selectCanvasObject(photoSideA: sideA);
          } else {
            _selectCanvasObject(templatePhotoSideA: sideA);
          }
        }
      });
      applied = true;
      // Display the original photo immediately. Only a fresh gallery import
      // gets one best-effort centering attempt; never block import or autosave.
      if (!keepRemoverOpen && _faceCenteringSupported) {
        _scheduleAutoFaceCentering(sideA, newImageFile);
      }
    } finally {
      if (targetPath != null) _inFlightProjectFiles.remove(targetPath);
      try {
        if (!applied && targetPath != null) {
          _pendingProjectFiles.remove(targetPath);
          final unfinished = createdFile ?? projectFile(targetPath);
          if (await unfinished.exists()) await unfinished.delete();
        }
      } finally {
        operationDone.complete();
        _inFlightProjectOperations.remove(operationDone.future);
      }
    }
  }

  Future<Uint8List?> capturePosterWithoutControls() async {
    if (!mounted || isExportingPoster) return null;
    if (_brushKey.currentState?.editing == true) {
      throw const _PhotoEditInProgress();
    }
    // Hide handles for export without permanently discarding the selection.
    // Users can resume manipulating the same text after saving or sharing.
    final previousText = selectedTextIndex;
    final previousSticker = selectedStickerIndex;
    final previousTagra = selectedTagraStickerIndex;
    final previousLetter = selectedLetterOverlayIndex;
    final previousVs = isVsSelected;
    final previousPhoto = _selectedPhotoSideA;
    final previousPhotoPanel = _photoPanel;
    final previousMainRemover = _mainRemoverSide;
    final previousTemplatePhoto = _selectedTemplatePhotoSideA;
    final previousADelete = showASideLabelDelete;
    final previousBDelete = showBSideLabelDelete;
    setState(() {
      isExportingPoster = true;
      _clearCanvasSelection();
      _selectedPhotoSideA = previousPhoto;
      _photoPanel = previousPhotoPanel;
      _mainRemoverSide = previousMainRemover;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return null;
      final size = _posterCaptureKey.currentContext?.size;
      if (size == null || !size.isFinite || size.isEmpty) return null;
      // Use the design's aspect ratio instead of the device's pixel density.
      final pixelRatio = math.min(
          1080 / math.min(size.width, size.width / canvasRatio),
          3840 / size.longestSide);
      return await shot.capture(pixelRatio: pixelRatio);
    } finally {
      if (mounted) {
        setState(() {
          isExportingPoster = false;
          selectedTextIndex = previousText != null &&
                  previousText >= 0 &&
                  previousText < overlays.length &&
                  textOverlayIds.contains(previousText)
              ? previousText : null;
          selectedStickerIndex = previousSticker != null &&
                  previousSticker >= 0 &&
                  previousSticker < overlays.length &&
                  stickerOverlayIds.contains(previousSticker)
              ? previousSticker : null;
          selectedTagraStickerIndex = previousTagra != null &&
                  previousTagra >= 0 &&
                  previousTagra < tagraStickerOverlays.length
              ? previousTagra : null;
          selectedLetterOverlayIndex = previousLetter != null &&
                  previousLetter >= 0 &&
                  previousLetter < letterOverlays.length
              ? previousLetter : null;
          isVsSelected = previousVs;
          _selectedPhotoSideA = previousPhoto;
          _selectedTemplatePhotoSideA = previousTemplatePhoto;
          showASideLabelDelete = previousADelete;
          showBSideLabelDelete = previousBDelete;
        });
      }
    }
  }

  // Clear selection state only; keep poster objects and their content intact.
  // This prevents selection borders and edit/delete/resize handles from being
  // included in the saved image.
  void _clearCanvasSelection() {
    _textSelectionRevision++;
    if (!isExportingPoster && _mainRemoverSide != null) _mainRemoverSession++;
    _mainRemoverSide = null;
    _photoPanel = null;
    selectedTextIndex = null;
    selectedStickerIndex = null;
    selectedTagraStickerIndex = null;
    selectedLetterOverlayIndex = null;
    isVsSelected = false;
    _selectedPhotoSideA = null;
    _selectedTemplatePhotoSideA = null;
    showASideLabelDelete = false;
    showBSideLabelDelete = false;
  }

  Future<void> save() async {
    if (busy) return;
    setState(() {
      busy = true;
    });
    try {
      final bytes = await capturePosterWithoutControls();
      if (bytes == null) {
        msg('پوسٹر تیار نہیں ہو سکا۔');
        return;
      }
      if (kIsWeb) {
        downloadPoster(bytes, 'voting_pro_${DateTime.now().millisecondsSinceEpoch}.png');
        await _signature.saved();
        return;
      }
      await Gal.putImageBytes(
        bytes,
        name: 'voting_pro_${DateTime.now().millisecondsSinceEpoch}',
      );
      await _signature.saved();
      if (mounted) msg('پوسٹر گیلری میں محفوظ ہو گیا۔');
    } on _PhotoEditInProgress {
      msg('Finish the photo edit before exporting.');
    } on GalException catch (error) {
      msg(error.type == GalExceptionType.accessDenied
          ? 'محفوظ نہیں ہو سکا۔ گیلری کی اجازت چیک کریں۔'
          : 'Could not save the poster.');
    } catch (_) {
      msg('Could not save the poster.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> share() async {
    if (busy) return;
    setState(() {
      busy = true;
    });
    try {
      final bytes = await capturePosterWithoutControls();
      if (bytes == null) {
        msg('پوسٹر تیار نہیں ہو سکا۔');
        return;
      }
      if (kIsWeb) {
        await Share.shareXFiles([XFile.fromData(bytes, mimeType: 'image/png', name: 'voting_pro.png')],
          fileNameOverrides: ['voting_pro.png']);
        return;
      }
      final dir = await getTemporaryDirectory();
      // Share receivers may read the image after the share sheet closes.
      // Remove only expired files from previous shares, never the current PNG.
      try {
        await PosterShareCache.removeExpired(dir);
      } on FileSystemException {
        // Cache cleanup must not interrupt sharing.
      }
      final file = File(
        '${dir.path}/voting_pro_poster_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: 'Made with Voting Pro — Poster Maker\n'
            'Download the app from Google Play:\n'
            '$_votingProPlayStoreUrl',
      );
    } on _PhotoEditInProgress {
      msg('Finish the photo edit before exporting.');
    } catch (_) {
      msg('Could not share the poster.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }


  Widget _readyTemplateName(String text, {required bool sideA, required double availableWidth}) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          textDirection: _textInputDirection(text),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: _hasArabicScript(text) ? 'NotoNastaliqUrdu' : 'RobotoLocal',
            fontSize: availableWidth * 0.26,
            height: 1.0,
            fontWeight: FontWeight.w900,
            color: sideA ? const Color(0xFFFFD51B) : const Color(0xFFFFF5FC),
            shadows: sideA
                ? const [
                    Shadow(color: Color(0xFF10102A), blurRadius: 2, offset: Offset(2, 3)),
                    Shadow(color: Color(0xFFFF9800), blurRadius: 8),
                  ]
                : const [
                    Shadow(color: Color(0xFF260014), blurRadius: 2, offset: Offset(2, 3)),
                    Shadow(color: Color(0xFFE60062), blurRadius: 8),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _templatePhotoBackground(
    bool sideA, {
    required Widget fallback,
  }) {
    final preset = _photoBackgrounds[sideA];
    final scene = preset == null ? null : PhotoScene.byId[preset];
    final palette = preset == null ? null : _photoPalettes[preset];
    final artwork = scene != null
        ? PhotoSceneArt(scene, sideA: sideA)
        : palette != null
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: palette),
                ),
              )
            : fallback;
    return KeyedSubtree(
      key: ValueKey('template-photo-background-${sideA ? "A" : "B"}'),
      child: artwork,
    );
  }

  void _selectTemplatePhoto(bool sideA) {
    if (_selectedTemplatePhotoSideA == sideA) return;
    setState(() => _selectCanvasObject(templatePhotoSideA: sideA));
  }

  void _transformTemplatePhoto(bool sideA, double scale, Offset offset) {
    setState(() {
      _templatePhotoScales[sideA] = scale;
      _templatePhotoOffsets[sideA] = offset;
    });
  }

  Widget _buildReadyMadeTemplateArtwork({bool preview = false}) {
    if (selectedReadyMadeTemplate == KingNumberOneTemplate.id) {
      return KingNumberOneTemplate(
        photoA: a,
        photoB: b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        preview: preview,
        isExporting: isExportingPoster,
        scales: _templatePhotoScales,
        offsets: _templatePhotoOffsets,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: CustomPaint(painter: KingRadiancePainter(sideA)),
        ),
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onPickPhoto: pick,
        onEditName: editSideLabelText,
        onPhotoSelected: _selectTemplatePhoto,
        onPhotoTransform: _transformTemplatePhoto,
      );
    }
    final arena = TagraArena.fromId(selectedReadyMadeTemplate);
    if (arena != null) {
      return TagraArenaPoster(
        key: ValueKey(arena),
        arena: arena,
        urdu: AppLanguage.isUrdu,
        photoA: preview ? null : a,
        photoB: preview ? null : b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        exporting: isExportingPoster || preview,
        scales: _templatePhotoScales,
        offsets: _templatePhotoOffsets,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: const ColoredBox(color: Color(0xff172735)),
        ),
        onPick: pick,
        onName: editSideLabelText,
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onSelect: _selectTemplatePhoto,
        onTransform: _transformTemplatePhoto,
      );
    }
    if (selectedReadyMadeTemplate == 'royal_a_vs_b_battle') {
      return _buildRoyalBattleArtwork(preview: preview);
    }
    final tagraStyle =
        TagraMuqabalaStyle.fromTemplateId(selectedReadyMadeTemplate);
    if (tagraStyle != null) {
      return TagraMuqabalaDartTemplate(
        style: tagraStyle,
        photoA: a,
        photoB: b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        preview: preview,
        isExporting: isExportingPoster,
        initialScaleA: _templatePhotoScales[true] ?? 1.0,
        initialScaleB: _templatePhotoScales[false] ?? 1.0,
        initialOffsetA: _templatePhotoOffsets[true] ?? Offset.zero,
        initialOffsetB: _templatePhotoOffsets[false] ?? Offset.zero,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: const ColoredBox(color: Color(0xff171c27)),
        ),
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onPickPhoto: pick,
        onEditName: editSideLabelText,
        onPhotoSelected: _selectTemplatePhoto,
        onPhotoTransform: _transformTemplatePhoto,
      );
    }
    if (selectedReadyMadeTemplate == 'dart_royal_emerald_battle') {
      return DartVersusBattleTemplate(
        photoA: a,
        photoB: b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        preview: preview,
        isExporting: isExportingPoster,
        initialScaleA: _templatePhotoScales[true] ?? 1.0,
        initialScaleB: _templatePhotoScales[false] ?? 1.0,
        initialOffsetA: _templatePhotoOffsets[true] ?? Offset.zero,
        initialOffsetB: _templatePhotoOffsets[false] ?? Offset.zero,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: const ColoredBox(color: Colors.black),
        ),
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onPickPhoto: pick,
        onEditName: editSideLabelText,
        onPhotoSelected: _selectTemplatePhoto,
        onPhotoTransform: _transformTemplatePhoto,
      );
    }
    if (selectedReadyMadeTemplate == 'metallic_vs_battle') {
      return MetallicVsBattleTemplate(
        photoA: a,
        photoB: b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        preview: preview,
        isExporting: isExportingPoster,
        initialScaleA: _templatePhotoScales[true] ?? 1.0,
        initialScaleB: _templatePhotoScales[false] ?? 1.0,
        initialOffsetA: _templatePhotoOffsets[true] ?? Offset.zero,
        initialOffsetB: _templatePhotoOffsets[false] ?? Offset.zero,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: const ColoredBox(color: Color(0xff080808)),
        ),
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onPickPhoto: pick,
        onEditName: editSideLabelText,
        onPhotoSelected: _selectTemplatePhoto,
        onPhotoTransform: _transformTemplatePhoto,
      );
    }
    if (selectedReadyMadeTemplate == 'neon_purple_showdown') {
      return NeonPurpleVsTemplate(
        photoA: a,
        photoB: b,
        nameA: aSideLabelText,
        nameB: bSideLabelText,
        preview: preview,
        isExporting: isExportingPoster,
        initialScaleA: _templatePhotoScales[true] ?? 1.0,
        initialScaleB: _templatePhotoScales[false] ?? 1.0,
        initialOffsetA: _templatePhotoOffsets[true] ?? Offset.zero,
        initialOffsetB: _templatePhotoOffsets[false] ?? Offset.zero,
        photoBackgroundBuilder: (sideA) => _templatePhotoBackground(
          sideA,
          fallback: const ColoredBox(color: Color(0xff171923)),
        ),
        photoImageBuilder: preview ? null : _cutoutImageBuilder,
        selectedSideA: _selectedTemplatePhotoSideA,
        onPickPhoto: pick,
        onEditName: editSideLabelText,
        onPhotoSelected: _selectTemplatePhoto,
        onPhotoTransform: _transformTemplatePhoto,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        Widget photoLayer(bool sideA) {
          final File? photo = preview ? null : (sideA ? a : b);
          return TemplatePhotoViewport(
            key: ValueKey('editor-photo-viewport-${sideA ? "A" : "B"}'),
            faceCenteringSide: sideA,
            file: photo,
            imageBuilder: preview ? null : _cutoutImageBuilder(sideA),
            background: _templatePhotoBackground(
              sideA,
              fallback: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: sideA
                        ? const [Color(0xFF0B3A7A), Color(0xFF09162C)]
                        : const [Color(0xFF7E123D), Color(0xFF170C19)],
                  ),
                ),
              ),
            ),
            scale: _templatePhotoScales[sideA] ?? 1.0,
            offset: _templatePhotoOffsets[sideA] ?? Offset.zero,
            // Clear rectangle measured from the original PNG alpha channel.
            photoInsets: EdgeInsets.fromLTRB(
              w * (sideA ? 48 : 72) / 1447,
              h * (sideA ? 123 : 120) / 1087,
              w * (sideA ? 75 : 60) / 1447,
              h * (sideA ? 94 : 82) / 1087,
            ),
            minScale: 0.5,
            maxScale: 8,
            interactive: !preview && !isExportingPoster,
            selected: _selectedTemplatePhotoSideA == sideA,
            semanticLabel: AppLanguage.tr(sideA ? 'Photo A' : 'Photo B'),
            onPick: () => pick(sideA),
            onSelected: () => _selectTemplatePhoto(sideA),
            onTransform: (scale, offset) =>
                _transformTemplatePhoto(sideA, scale, offset),
            imageKey: photo == null
                ? null
                : ValueKey<String>('template-photo-${sideA ? "A" : "B"}-${photo.path}'),
            placeholder: !preview && !isExportingPoster
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            color: Colors.white.withOpacity(0.82), size: w * 0.045),
                        const SizedBox(height: 4),
                        Text(
                          AppLanguage.tr(sideA ? 'Photo A' : 'Photo B'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.82),
                            fontSize: w * 0.025,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.expand(),
          );
        }

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF080E19)),
              Positioned(
                left: w * 0.010,
                top: h * 0.215,
                width: w * 0.345,
                height: h * 0.545,
                child: photoLayer(true),
              ),
              Positioned(
                left: w * 0.650,
                top: h * 0.215,
                width: w * 0.345,
                height: h * 0.545,
                child: photoLayer(false),
              ),
              IgnorePointer(
                child: TemplateArtwork(
                  'assets/templates/Tagra_Muqabla_Template.lines',
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                ),
              ),

              if (!preview && _templateANameEdited)
                Positioned.fill(
                  child: IgnorePointer(
                    child: TemplateArtwork(
                      'assets/templates/Tagra_Muqabla_A_NamePlate.png',
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              if (!preview && _templateBNameEdited)
                Positioned.fill(
                  child: IgnorePointer(
                    child: TemplateArtwork(
                      'assets/templates/Tagra_Muqabla_B_NamePlate.png',
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                    ),
                  ),
                ),

              if (!preview)
                Positioned(
                  left: w * 0.055,
                  top: h * 0.765,
                  width: w * 0.315,
                  height: h * 0.145,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => editSideLabelText(true),
                    child: _templateANameEdited
                        ? _readyTemplateName(aSideLabelText, sideA: true, availableWidth: w * 0.315)
                        : const SizedBox.expand(),
                  ),
                ),
              if (!preview)
                Positioned(
                  left: w * 0.630,
                  top: h * 0.765,
                  width: w * 0.315,
                  height: h * 0.145,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => editSideLabelText(false),
                    child: _templateBNameEdited
                        ? _readyTemplateName(bSideLabelText, sideA: false, availableWidth: w * 0.315)
                        : const SizedBox.expand(),
                  ),
                ),

            ],
          ),
        );
      },
    );
  }


  Widget _royalTemplateName(String value) {
    final urdu = _hasArabicScript(value);
    // Fit in the inner gold rails. Nastaliq has a tall ascent, so centre
    // the visible strokes rather than the full font line box.
    return ClipRect(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: FractionalTranslation(
            translation: Offset(0, urdu ? -0.17 : 0),
            child: Text(
              value.trim(),
              maxLines: 1,
              softWrap: false,
              textDirection: _textInputDirection(value),
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: urdu ? 'NotoNastaliqUrdu' : 'RobotoLocal',
                fontSize: 100,
                height: urdu ? 1.75 : 1.28,
                leadingDistribution: TextLeadingDistribution.even,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFFFD51B),
                shadows: const [
                  Shadow(color: Color(0xFF17100A), blurRadius: 3, offset: Offset(2, 3)),
                  Shadow(color: Color(0xFFFF9800), blurRadius: 7),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoyalBattleArtwork({bool preview = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        Widget photoLayer(bool sideA) {
          final File? photo = preview ? null : (sideA ? a : b);
          return TemplatePhotoViewport(
            key: ValueKey('editor-photo-viewport-${sideA ? "A" : "B"}'),
            faceCenteringSide: sideA,
            file: photo,
            imageBuilder: preview ? null : _cutoutImageBuilder(sideA),
            background: _templatePhotoBackground(
              sideA,
              fallback: const ColoredBox(color: Color(0xFF050505)),
            ),
            scale: _templatePhotoScales[sideA] ?? 1.0,
            offset: _templatePhotoOffsets[sideA] ?? Offset.zero,
            // Keep portraits clear of the opaque crown and frame.
            photoInsets: EdgeInsets.fromLTRB(
              w * (sideA ? 29 : 35) / 1448,
              h * 143 / 1086,
              w * (sideA ? 40 : 31) / 1448,
              h * (sideA ? 74 : 75) / 1086,
            ),
            minScale: 0.5,
            maxScale: 8,
            interactive: !preview && !isExportingPoster,
            selected: _selectedTemplatePhotoSideA == sideA,
            semanticLabel: AppLanguage.tr(sideA ? 'Photo A' : 'Photo B'),
            onPick: () => pick(sideA),
            onSelected: () => _selectTemplatePhoto(sideA),
            onTransform: (scale, offset) =>
                _transformTemplatePhoto(sideA, scale, offset),
            imageKey: photo == null
                ? null
                : ValueKey<String>('template-photo-${sideA ? "A" : "B"}-${photo.path}'),
            placeholder: !preview && !isExportingPoster
                ? Center(
                    child: Icon(Icons.add_photo_alternate_outlined,
                        color: Colors.white70, size: w * 0.045),
                  )
                : const SizedBox.expand(),
          );
        }

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF050505)),
              // Exact transparent photo-window bounds measured from the 1448x1086 PNG.
              Positioned(
                left: w * (66 / 1448), top: h * (74 / 1086),
                width: w * (548 / 1448), height: h * (774 / 1086),
                child: photoLayer(true),
              ),
              Positioned(
                left: w * (838 / 1448), top: h * (75 / 1086),
                width: w * (545 / 1448), height: h * (772 / 1086),
                child: photoLayer(false),
              ),
              IgnorePointer(
                child: TemplateArtwork(
                  'assets/templates/Royal_A_vs_B_Battle_Template.lines',
                  fit: BoxFit.fill, gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                ),
              ),
              // Removes only the printed instruction text inside the two original name strips.
              IgnorePointer(
                child: TemplateArtwork(
                  'assets/templates/Royal_Battle_NameStrip_CleanOverlay.lines',
                  fit: BoxFit.fill, gaplessPlayback: true,
                ),
              ),
              if (!preview)
                Positioned(
                  left: w * 130 / 1448, top: h * 894 / 1086,
                  width: w * 420 / 1448, height: h * 112 / 1086,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => editSideLabelText(true),
                    child: _templateANameEdited
                        ? _royalTemplateName(aSideLabelText)
                        : const SizedBox.expand(),
                  ),
                ),
              if (!preview)
                Positioned(
                  left: w * 896 / 1448, top: h * 894 / 1086,
                  width: w * 420 / 1448, height: h * 112 / 1086,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => editSideLabelText(false),
                    child: _templateBNameEdited
                        ? _royalTemplateName(bSideLabelText)
                        : const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }



  void readyMadeTemplatesTool() => _toggleEditorOptions(_EditorOptions.templates);

  void _selectReadyMadeTemplate(String templateKey) {
    final template = _readyTemplateOptions.firstWhere(
      (item) => item.key == templateKey,
    );

    final arena = TagraArena.fromId(templateKey);
    final dartTagra = TagraMuqabalaStyle.fromTemplateId(templateKey) != null;
    final keepA = _templateANameEdited ||
        (selectedReadyMadeTemplate == null &&
            !['', 'A SIDE', 'A SIDE NAME'].contains(aSideLabelText));
    final keepB = _templateBNameEdited ||
        (selectedReadyMadeTemplate == null &&
            !['', 'B SIDE', 'B SIDE NAME'].contains(bSideLabelText));
    setState(() {
      _editorOptions = null;
      _photoPanel = null;
      _templateANameEdited = keepA;
      _templateBNameEdited = keepB;
      // Preserve the independent crops when choosing a different template.
      // TemplatePhotoViewport clamps the visible offsets to the new bounds.
      _selectedTemplatePhotoSideA = null;
      _clearCanvasSelection();
      showASideLabelDelete = false;
      showBSideLabelDelete = false;
      isVsSelected = false;
      showTextTools = false;

      if (templateKey == 'royal_a_vs_b_battle' ||
          templateKey == 'tagra_muqabla' ||
          dartTagra ||
          templateKey == 'neon_purple_showdown' ||
          templateKey == 'metallic_vs_battle' ||
          templateKey == 'dart_royal_emerald_battle' ||
          templateKey == KingNumberOneTemplate.id || arena != null) {
        selectedReadyMadeTemplate = templateKey;
        canvasRatio = templateKey == KingNumberOneTemplate.id
            ? KingNumberOneTemplate.aspectRatio
            : templateKey == 'tagra_muqabla' ? 1447 / 1087 : 4 / 3;
        background = dark;
        frameWidth = 0;
        selectedStylishFrame = null;
        selectedASideLabel = null;
        selectedBSideLabel = null;
        if (templateKey == KingNumberOneTemplate.id) {
          if (!keepA) aSideLabelText = 'A';
          if (!keepB) bSideLabelText = 'B';
        } else if (arena == null) {
          final neon = templateKey == 'neon_purple_showdown';
          final dartBattle = templateKey == 'dart_royal_emerald_battle';
          if (!keepA) {
            aSideLabelText = dartBattle
                ? 'ٹیم اے'
                : (dartTagra ? 'A SIDE NAME' : (neon ? 'رائے اویس' : 'اسد'));
          }
          if (!keepB) {
            bSideLabelText = dartBattle
                ? 'ٹیم بی'
                : (dartTagra ? 'B SIDE NAME' : (neon ? 'شہزاد بھٹی برانڈ' : 'رقیہ'));
          }
        } else {
          if (!keepA) aSideLabelText = '';
          if (!keepB) bSideLabelText = '';
        }
        selectedTextIndex = null;
        selectedStickerIndex = null;
        selectedTagraStickerIndex = null;
        selectedLetterOverlayIndex = null;
      } else {
        selectedReadyMadeTemplate = null;
        canvasRatio = 4 / 3;
        background = template.base;
        frameColor = template.accent;
        frameWidth = 4;
        selectedStylishFrame = template.frame;
        selectedASideLabel = template.aLabel;
        selectedBSideLabel = template.bLabel;
        vsStyle = template.vs;
        showVs = true;
        vsOffset = Offset.zero;
        vsScale = 1.0;
        vsStartScale = 1.0;
      }
    });

  }

  Widget _buildReadyTemplateThumbnail(
    BuildContext context,
    ({String key, String name, Color base, Color accent, String frame,
      String aLabel, String bLabel, String vs}) template,
  ) {
    final cacheWidth = (136 * MediaQuery.devicePixelRatioOf(context)).ceil();
    final arena = TagraArena.fromId(template.key);
    if (arena != null) {
      return TagraArenaPoster(
        arena: arena,
        urdu: AppLanguage.isUrdu,
        artworkCacheWidth: cacheWidth,
      );
    }
    if (template.key == KingNumberOneTemplate.id) {
      return const KingNumberOneTemplate(preview: true, isExporting: true);
    }
    final isRoyal = template.key == 'royal_a_vs_b_battle';
    final isTagra = template.key == 'tagra_muqabla';
    final isNeonPurple = template.key == 'neon_purple_showdown';
    final isMetallic = template.key == 'metallic_vs_battle';
    if (template.key == 'dart_royal_emerald_battle') {
      return const DartVersusBattleTemplate(
        nameA: '', nameB: '', preview: true, isExporting: true,
        onPickPhoto: _ignoreTemplatePhotoPick,
        onEditName: _ignoreTemplatePhotoPick,
      );
    }

    final tagraStyle = TagraMuqabalaStyle.fromTemplateId(template.key);
    if (tagraStyle != null) {
      return TagraMuqabalaDartTemplate(
        style: tagraStyle,
        nameA: '',
        nameB: '',
        preview: true,
        isExporting: true,
        onPickPhoto: _ignoreTemplatePhotoPick,
        onEditName: _ignoreTemplatePhotoPick,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [template.base, template.accent.withOpacity(0.72)],
              ),
            ),
          ),
          if (isMetallic)
            TemplateArtwork('assets/templates/Metallic_VS_Battle_Template.lines',
              fit: BoxFit.contain, cacheWidth: cacheWidth, filterQuality: FilterQuality.medium)
          else if (isNeonPurple)
            TemplateArtwork('assets/templates/Neon_Purple_VS_Template.lines',
              fit: BoxFit.contain, cacheWidth: cacheWidth, filterQuality: FilterQuality.medium)
          else if (isRoyal)
            TemplateArtwork(
              'assets/templates/Royal_A_vs_B_Battle_Template.lines',
              fit: BoxFit.fill,
              cacheWidth: cacheWidth,
              filterQuality: FilterQuality.medium,
            )
          else if (isTagra)
            TemplateArtwork(
              'assets/templates/Tagra_Muqabla_Template.lines',
              fit: BoxFit.fill,
              cacheWidth: cacheWidth,
              filterQuality: FilterQuality.medium,
            )
          else ...[
            Positioned(
              left: 5, top: 12, width: 38, height: 42,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.34),
                  border: Border.all(color: template.accent, width: 1.2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(Icons.person, color: Colors.white70, size: 24),
              ),
            ),
            Positioned(
              right: 5, top: 12, width: 38, height: 42,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.34),
                  border: Border.all(color: template.accent, width: 1.2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(Icons.person, color: Colors.white70, size: 24),
              ),
            ),
            Center(
              child: Text(
                'VS',
                style: TextStyle(
                  color: template.accent,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  shadows: const [Shadow(color: Colors.black, blurRadius: 5)],
                ),
              ),
            ),
            Positioned(
              left: 2, right: 2, bottom: 7, height: 22,
              child: Row(
                children: [
                  Expanded(child: SideLabelArtwork(template.aLabel)),
                  const SizedBox(width: 4),
                  Expanded(child: SideLabelArtwork(template.bLabel)),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: FrameArtwork(
                  template.frame,
                  fit: BoxFit.fill,
                  thumbnail: true,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReadyMadeTemplatePicker() => GridView.builder(
        primary: false,
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 136,
          mainAxisExtent: 116,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: _readyTemplateOptions.length,
        itemBuilder: (context, index) {
          final template = _readyTemplateOptions[index];
          final arena = TagraArena.fromId(template.key);
          final title = arena != null && AppLanguage.isUrdu
              ? 'تگڑا مقابلہ — ${arena.urdu}' : AppLanguage.tr(template.name);
          final isSelected =
              (selectedReadyMadeTemplate ?? '') == template.key ||
                  (selectedReadyMadeTemplate == null &&
                      template.key == 'blue_gold_classic' &&
                      selectedStylishFrame == template.frame);
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _selectReadyMadeTemplate(template.key),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFFFD84D)
                            : Colors.white38,
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? const [
                              BoxShadow(
                                  color: Color(0xAAFFD84D), blurRadius: 10)
                            ]
                          : null,
                    ),
                    child: _buildReadyTemplateThumbnail(context, template),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  maxLines: arena == null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFFFFD84D) : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
        },
      );

  void backgrounds() => _toggleEditorOptions(_EditorOptions.backgrounds);

  void frameTool() => _toggleEditorOptions(_EditorOptions.frame);

  void canvasTool() => _toggleEditorOptions(_EditorOptions.canvas);

  void aSideLabelTool() => _toggleEditorOptions(_EditorOptions.aLabel);

  void bSideLabelTool() => _toggleEditorOptions(_EditorOptions.bLabel);

  void emojiTool() => _toggleEditorOptions(_EditorOptions.emoji);

  Widget _optionScroll(Widget child) => SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: child,
      );

  Widget _colorOptions(
          List<Color> colors, Color selected, ValueChanged<Color> onChange) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < colors.length; i++)
          Semantics(
            label: '${i + 1}',
            selected: selected == colors[i],
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: () => onChange(colors[i]),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                  border: Border.all(
                    color: selected == colors[i] ? gold : Colors.white54,
                    width: selected == colors[i] ? 3 : 1,
                  ),
                ),
                child: selected == colors[i]
                    ? const Icon(Icons.check_circle, color: Colors.black87)
                    : null,
              ),
            ),
          ),
      ]);

  Widget _labelOptions(bool sideA) => _assetOptions(
        options: sideA
            ? const [
                (
                  'A Side Style 1',
                  'assets/label_bars/a_side/A_Side_Style_1.png'
                ),
                (
                  'A Side Style 2',
                  'assets/label_bars/a_side/A_Side_Style_2.png'
                ),
                (
                  'A Side Style 3',
                  'assets/label_bars/a_side/A_Side_Style_3.png'
                ),
                (
                  'A Side Style 4',
                  'assets/label_bars/a_side/A_Side_Style_4.png'
                ),
                (
                  'A Side Style 5',
                  'assets/label_bars/a_side/A_Side_Style_5.png'
                ),
              ]
            : const [
                (
                  'B Side Style 1',
                  'assets/label_bars/b_side/B_Side_Style_1.png'
                ),
                (
                  'B Side Style 2',
                  'assets/label_bars/b_side/B_Side_Style_2.png'
                ),
                (
                  'B Side Style 3',
                  'assets/label_bars/b_side/B_Side_Style_3.png'
                ),
                (
                  'B Side Style 4',
                  'assets/label_bars/b_side/B_Side_Style_4.png'
                ),
                (
                  'B Side Style 5',
                  'assets/label_bars/b_side/B_Side_Style_5.png'
                ),
              ],
        isSelected: (asset) =>
            asset == (sideA ? selectedASideLabel : selectedBSideLabel),
        onSelect: (asset) => setState(() {
          if (sideA) {
            selectedASideLabel = asset;
            aSideLabelPosition = Offset.zero;
            showASideLabelDelete = false;
          } else {
            selectedBSideLabel = asset;
            showBSideLabelDelete = false;
          }
        }),
      );

  Widget _emojiOptions({required bool includeControls}) => _optionScroll(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (includeControls)
            Wrap(spacing: 8, children: [
              ActionChip(
                  label: Text(AppLanguage.tr('Zoom +')),
                  onPressed: () => zoomSelectedSticker(1.2)),
              ActionChip(
                  label: Text(AppLanguage.tr('Zoom −')),
                  onPressed: () => zoomSelectedSticker(0.8)),
              ActionChip(
                  label: Text(AppLanguage.tr('Delete')),
                  onPressed: deleteSelectedSticker),
            ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final emoji in const [
              '⭐',
              '🔥',
              '👑',
              '❤️',
              '🏆',
              '⚡',
              '🎉',
              '💥',
              '👍',
              '🌟',
              '😊',
              '💯'
            ])
              IconButton(
                icon: Text(emoji, style: const TextStyle(fontSize: 25)),
                tooltip: emoji,
                onPressed: () {
                  _rememberTextEdit();
                  setState(() {
                    _clearCanvasSelection();
                    overlays.add(emoji);
                    final index = overlays.length - 1;
                    stickerOverlayIds.add(index);
                    _selectCanvasObject(stickerIndex: index);
                  });
                },
              ),
          ]),
        ]),
      );

  Widget _canvasOptions() => _optionScroll(
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilterChip(
            label: Text(AppLanguage.tr('Show layout guides')),
            selected: _showPosterGuides,
            onSelected: (selected) =>
                setState(() => _showPosterGuides = selected),
          ),
          for (final (label, ratio) in const <(String, double)>[
            ('Poster 4:5', 4 / 5),
            ('Portrait 3:4', 3 / 4),
            ('Portrait 2:3', 2 / 3),
            ('Story 9:16', 9 / 16),
            ('Square 1:1', 1),
            ('Landscape 4:3', 4 / 3),
            ('Landscape 3:2', 3 / 2),
            ('Landscape 16:9', 16 / 9),
            ('Landscape 5:4', 5 / 4),
            ('Banner 2:1', 2),
          ])
            ChoiceChip(
              label: Text(AppLanguage.tr(label)),
              selected: canvasRatio == ratio,
              onSelected: (_) => setState(() => canvasRatio = ratio),
            ),
        ]),
      );

  Widget _buildEditorOptions(_EditorOptions options) {
    if (options == _EditorOptions.vs) {
      return VsStylesPanel(
        selected: showVs ? VsStyleDefinition.fromName(vsStyle) : null,
        onSelect: (style) => setState(() {
          vsStyle = style.name;
          showVs = true;
        }),
        onClose: _closeEditorOptions,
      );
    }
    final (title, content) = switch (options) {
      _EditorOptions.vs => throw StateError('VS uses its own grid'),
      _EditorOptions.stylishFrames => (
          'Stylish Frames',
          _assetOptions(
            options: stylishFrames,
            isSelected: (asset) => selectedStylishFrame == asset,
            onSelect: (asset) => setState(() => selectedStylishFrame = asset),
            itemHeight: 104,
          )
        ),
      _EditorOptions.backgrounds => (
          'Background',
          _optionScroll(_colorOptions(
            const [
              Color(0xff064b27),
              Color(0xff102c67),
              Color(0xff7f101b),
              Color(0xff241044),
              Color(0xff111827),
              Color(0xff744210)
            ],
            background,
            (color) => setState(() => background = color),
          ))
        ),
      _EditorOptions.frame => (
          'Frame',
          _optionScroll(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppLanguage.tr('Frame Color')),
              _colorOptions(
                const [
                  Colors.amber,
                  Colors.white,
                  Colors.pinkAccent,
                  Colors.cyanAccent,
                  Colors.redAccent,
                  Colors.greenAccent
                ],
                frameColor,
                (color) => setState(() => frameColor = color),
              ),
              const SizedBox(height: 8),
              Text(AppLanguage.tr('Frame Thickness')),
              Slider(
                  value: frameWidth.clamp(1.0, 10.0),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  onChanged: (value) => setState(() => frameWidth = value)),
            ]),
          )
        ),
      _EditorOptions.aLabel => ('A Side Label', _labelOptions(true)),
      _EditorOptions.bLabel => ('B Side Label', _labelOptions(false)),
      _EditorOptions.emoji => ('Emoji', _emojiOptions(includeControls: false)),
      _EditorOptions.stickers => (
          'Stickers',
          _emojiOptions(includeControls: true)
        ),
      _EditorOptions.canvas => ('Canvas', _canvasOptions()),
      _EditorOptions.templates => (
          'Ready-made Templates',
          _buildReadyMadeTemplatePicker()
        ),
      _EditorOptions.aStyle || _EditorOptions.bStyle => (
          options == _EditorOptions.aStyle ? 'A Style' : 'B Style',
          _assetOptions(
            options: [
              for (final asset in options == _EditorOptions.aStyle
                  ? aStyleAssets
                  : bStyleAssets)
                (_assetOptionName(asset), asset),
            ],
            artworkBuilder: LetterArtwork.new,
            isSelected: (asset) => letterOverlays.any(
              (item) =>
                  item.sideA == (options == _EditorOptions.aStyle) &&
                  item.asset == asset,
            ),
            onSelect: (asset) =>
                addLetterStyleOverlay(asset, options == _EditorOptions.aStyle),
          ),
        ),
      _EditorOptions.votingStickers => (
          'Voting Sticker',
          _votingStickerOptions(),
        ),
      _EditorOptions.tagraStickers => (
          'تگڑا مقابلہ اسٹیکرز',
          _assetOptions(
            options: [
              for (final asset in tagraStickerAssets)
                (_assetOptionName(asset, 'Tagra_Muqabla_'), asset),
            ],
            isSelected: (asset) =>
                tagraStickerOverlays.any((item) => item.asset == asset),
            onSelect: addTagraStickerOverlay,
            artworkBuilder: TagraStickerArtwork.new,
          )
        ),
      _EditorOptions.textPreset => (
          'Typography Presets',
          _textOptionsContent(_textPresetOptions),
        ),
      _EditorOptions.textFont => (
          'Font',
          _textOptionsContent(_textFontOptions),
        ),
      _EditorOptions.premiumTextBackground => (
          'Premium Text Backgrounds',
          _textOptionsContent(_premiumBackgroundOptions),
        ),
      _EditorOptions.textColor => (
          'Text Color Studio',
          _textOptionsContent(_textColorOptions),
        ),
    };
    return EditorOptionsPanel(
      title: title,
      onClose: _closeEditorOptions,
      child: content,
    );
  }

  Widget _textOptionsContent(Widget Function(int) build) {
    final index = selectedTextIndex;
    if (index == null ||
        !textOverlayIds.contains(index) ||
        index < 0 ||
        index >= overlays.length) {
      return const SizedBox.shrink();
    }
    return build(index);
  }

  bool _hasArabicScript(String value) => RegExp(r'[\u0600-\u06FF]').hasMatch(value);

  TextDirection _textInputDirection(String value) {
    // Use the first letter to establish direction in bilingual paragraphs.
    final firstLetter = RegExp(r'\p{L}', unicode: true).firstMatch(value);
    if (firstLetter != null) {
      final rtl = RegExp(r'^[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');
      return rtl.hasMatch(firstLetter[0]!)
          ? TextDirection.rtl
          : TextDirection.ltr;
    }
    if (value.trim().isNotEmpty) return TextDirection.ltr;
    return AppLanguage.direction;
  }

  TextAlign _overlayTextAlign(int index) {
    switch (textAlignments[index]) {
      case 'left':
        return TextAlign.left;
      case 'right':
        return TextAlign.right;
      default:
        return TextAlign.center;
    }
  }

  void cycleSelectedTextAlignment() {
    final index = selectedTextIndex;
    if (index == null || !textOverlayIds.contains(index)) {
      msg('پہلے ٹیکسٹ منتخب کریں');
      return;
    }
    _rememberTextEdit();
    setState(() {
      textAlignments[index] = switch (textAlignments[index]) {
        'left' => 'center',
        'center' => 'right',
        _ => 'left',
      };
    });
  }

  void toggleSelectedTextBold() {
    final index = selectedTextIndex;
    if (index == null || !textOverlayIds.contains(index)) {
      msg('پہلے ٹیکسٹ منتخب کریں');
      return;
    }
    _rememberTextEdit();
    setState(() {
      if (!boldTextOverlayIds.add(index)) boldTextOverlayIds.remove(index);
    });
  }

  void adjustSelectedTextSpacing(double delta) {
    final index = selectedTextIndex;
    if (index == null || !textOverlayIds.contains(index)) {
      msg('پہلے ٹیکسٹ منتخب کریں');
      return;
    }
    _rememberTextEdit();
    setState(() {
      textLetterSpacings[index] =
          ((textLetterSpacings[index] ?? 0.0) + delta).clamp(-1.0, 8.0).toDouble();
    });
  }

  int? get _selectedTextForEditing {
    final index = selectedTextIndex;
    if (index == null || index < 0 || index >= overlays.length ||
        !textOverlayIds.contains(index)) {
      return null;
    }
    return index;
  }

  int? get _activeTextIndex {
    final index = _selectedTextForEditing;
    if (index == null) msg('پہلے ٹیکسٹ منتخب کریں');
    return index;
  }

  int _textSelectionRevision = 0;

  void toggleTextItalic() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      if (!italicTextOverlayIds.add(index)) italicTextOverlayIds.remove(index);
    });
  }

  void toggleTextUnderline() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      if (!underlineTextOverlayIds.add(index)) underlineTextOverlayIds.remove(index);
    });
  }

  void toggleTextStrikethrough() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      if (!strikeTextOverlayIds.add(index)) strikeTextOverlayIds.remove(index);
    });
  }

  void adjustTextOpacity(double delta) {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      textOpacities[index] =
          ((textOpacities[index] ?? 1.0) + delta).clamp(0.1, 1.0).toDouble();
    });
  }

  void adjustTextLineHeight(double delta) {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      textLineHeights[index] =
          ((textLineHeights[index] ?? 1.2) + delta).clamp(0.8, 2.5).toDouble();
    });
  }


  void editTextBackground() => _openBackgroundDock(TextBackgroundTab.advanced);

  void _openBackgroundDock(TextBackgroundTab tab) {
    setState(() {
      _textSelectionRevision++;
      _editorOptions = null;
      _activeTextSection = TextToolSection.background;
      _backgroundTab = tab;
    });
  }

  void _closeBackgroundDock() {
    setState(() {
      _textSelectionRevision++;
      _editorOptions = null;
      _activeTextSection = TextToolSection.none;
      _backgroundTab = TextBackgroundTab.overview;
    });
  }

  bool _textBackgroundVisible(int? index) =>
      textBgColors.containsKey(index) &&
      !_disabledTextBackgrounds.contains(index) &&
      textBgOpacities[index] != 0;

  void _enableTextBackground(int index) {
    if (!textBgColors.containsKey(index) && !textBgDesigns.containsKey(index)) {
      textBgDesigns[index] = 'solid';
    }
    textBgColors.putIfAbsent(index, () => const Color(0xFF0C1430));
    _disabledTextBackgrounds.remove(index);
    textBgOpacities.putIfAbsent(index, () => .85);
  }

  void _toggleTextBackground(int index) {
    if (_textBackgroundVisible(index)) {
      _disabledTextBackgrounds.add(index);
    } else {
      _enableTextBackground(index);
      if (textBgOpacities[index] == 0) textBgOpacities[index] = .85;
    }
  }

  void _recolorTextBackground(int index, Color color) {
    _enableTextBackground(index);
    textBgColors[index] = color;
    if (textBgOpacities[index] == 0) textBgOpacities[index] = .85;
  }

  static double _backgroundEdgeLimit(double value) =>
      value.clamp(-100.0, 160.0).toDouble();

  void _adjustTextBackgroundEdge(int index, Alignment side, double amount) {
    if (selectedTextIndex != index || !_textBackgroundVisible(index) ||
        textBgDesigns[index] == null || isExportingPoster) return;
    final edges = textBgEdges[index] ?? EdgeInsets.zero;
    setState(() {
      textBgEdges[index] = EdgeInsets.fromLTRB(
        _backgroundEdgeLimit(edges.left + (side.x < 0 ? amount : 0)),
        _backgroundEdgeLimit(edges.top + (side.y < 0 ? amount : 0)),
        _backgroundEdgeLimit(edges.right + (side.x > 0 ? amount : 0)),
        _backgroundEdgeLimit(edges.bottom + (side.y > 0 ? amount : 0)),
      );
    });
  }

  Widget _textBackgroundEdgeHandle(
    int index, String name, String label, Alignment side, double textScale,
  ) {
    final horizontal = side.x != 0;
    void adjust(double amount) => _adjustTextBackgroundEdge(index, side, amount);
    void accessibleAdjust(double amount) {
      _rememberTextEdit();
      adjust(amount);
    }
    void start(DragStartDetails details) => _rememberTextEdit();
    void update(DragUpdateDetails details) {
      final delta = (details.primaryDelta ?? 0) * (horizontal ? side.x : side.y);
      adjust(delta / textScale);
    }
    return Semantics(
      label: AppLanguage.tr(label),
      onIncrease: () => accessibleAdjust(4),
      onDecrease: () => accessibleAdjust(-4),
      child: GestureDetector(
        key: ValueKey('text-background-edge-$name'),
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: horizontal ? start : null,
        onHorizontalDragUpdate: horizontal ? update : null,
        onVerticalDragStart: horizontal ? null : start,
        onVerticalDragUpdate: horizontal ? null : update,
        child: SizedBox.square(
          dimension: 34,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF007C93),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: SizedBox.square(
                dimension: 24,
                child: Icon(
                  horizontal ? Icons.swap_horiz : Icons.swap_vert,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundDock() {
    final index = _selectedTextForEditing;
    final revision = _textSelectionRevision;
    final tab = _backgroundTab;
    bool isCurrent() => mounted &&
        index != null &&
        _selectedTextForEditing == index &&
        _textSelectionRevision == revision &&
        _activeTextSection == TextToolSection.background &&
        _backgroundTab == tab &&
        _editorOptions == null &&
        !isExportingPoster;
    final enabled = _textBackgroundVisible(index);
    void change(ValueChanged<int> action, {bool remember = true}) {
      if (index == null || !isCurrent()) return;
      if (remember) _rememberTextEdit();
      setState(() => action(index));
    }

    void setValue(Map<int, double> values, double value) {
      change((target) {
        _enableTextBackground(target);
        values[target] = value;
      }, remember: false);
    }

    return TextBackgroundDock(
      tab: _backgroundTab,
      hasSelection: index != null,
      enabled: enabled,
      color: textBgColors[index] ?? const Color(0xFF0C1430),
      design: textBgDesigns[index],
      glyphMode: textBgColors.containsKey(index) &&
          !textBgDesigns.containsKey(index),
      opacity: textBgOpacities[index] ?? .85,
      thickness: textBgPaddings[index] ?? 0,
      corners: textBgRadii[index] ?? 8,
      border: textBgBorders[index] ?? 0,
      shadow: textBgShadows[index] ?? 0,
      gradient: textBgGradients.contains(index),
      onClose: _closeBackgroundDock,
      onToggle: () => change(_toggleTextBackground),
      onColor: (value) => change((target) => _recolorTextBackground(target, value)),
      onGlyphBackground: () => change((target) {
        _enableTextBackground(target);
        textBgDesigns.remove(target);
        if (textBgOpacities[target] == 0) textBgOpacities[target] = .85;
      }),
      onPreset: (name) {
        if (index != null && isCurrent()) _applyTextBackgroundPreset(index, name);
      },
      onSliderStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onOpacity: (value) => setValue(textBgOpacities, value),
      onThickness: (value) => setValue(textBgPaddings, value),
      onCorners: (value) => setValue(textBgRadii, value),
      onBorder: (value) => setValue(textBgBorders, value),
      onShadow: (value) => setValue(textBgShadows, value),
      onGradient: (value) => change((target) {
        _enableTextBackground(target);
        if (value) {
          textBgGradients.add(target);
        } else {
          textBgGradients.remove(target);
        }
      }),
      onWhiteText: () => change((target) => textColors[target] = Colors.white),
      onChooseFont: () {
        if (isCurrent()) chooseTextFont();
      },
      onUndo: undoTextEdit,
      onRedo: redoTextEdit,
    );
  }

  void resetSelectedTextStyle() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      textFonts.remove(index);
      textColors.remove(index);
      textBgColors.remove(index);
      textBgDesigns.remove(index);
      textBgOpacities.remove(index);
      textBgPaddings.remove(index);
      textBgEdges.remove(index);
      textBgRadii.remove(index);
      textBgBorders.remove(index);
      textBgShadows.remove(index);
      textBgGradients.remove(index);
      _disabledTextBackgrounds.remove(index);
      textGlowColors.remove(index);
      textGlowStrengths.remove(index);
      textShadowStrengths.remove(index);
      textAlignments.remove(index);
      textLetterSpacings.remove(index);
      textOpacities.remove(index);
      textLineHeights.remove(index);
      textOutlineWidths.remove(index);
      textOutlineColors.remove(index);
      textCurves.remove(index);
      gradientTextOverlayIds.remove(index);
      customFontPaths.remove(index);
      boldTextOverlayIds.remove(index);
      italicTextOverlayIds.remove(index);
      underlineTextOverlayIds.remove(index);
      strikeTextOverlayIds.remove(index);
      textScales[index] = 1.0;
    });
  }

  Offset _defaultOverlayPosition(int index) =>
      Offset(10 + (index % 4) * 35.0, 12 + (index % 3) * 38.0);

  void duplicateSelectedText() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      final next = overlays.length;
      overlays.add(overlays[index]);
      textOverlayIds.add(next);
      textPositions[next] = (textPositions[index] ??
          _defaultOverlayPosition(index)) +
          const Offset(24, 24);
      textScales[next] = textScales[index] ?? 1.0;
      if (textFonts.containsKey(index)) textFonts[next] = textFonts[index]!;
      if (textColors.containsKey(index)) textColors[next] = textColors[index]!;
      if (textBgColors.containsKey(index)) textBgColors[next] = textBgColors[index]!;
      if (textBgDesigns[index] case final design?) textBgDesigns[next] = design;
      if (textBgOpacities.containsKey(index)) textBgOpacities[next] = textBgOpacities[index]!;
      if (textBgPaddings.containsKey(index)) textBgPaddings[next] = textBgPaddings[index]!;
      if (textBgEdges[index] case final edges?) textBgEdges[next] = edges;
      if (textBgRadii.containsKey(index)) textBgRadii[next] = textBgRadii[index]!;
      if (textBgBorders.containsKey(index)) textBgBorders[next] = textBgBorders[index]!;
      if (textBgShadows.containsKey(index)) textBgShadows[next] = textBgShadows[index]!;
      if (textBgGradients.contains(index)) textBgGradients.add(next);
      if (_disabledTextBackgrounds.contains(index)) {
        _disabledTextBackgrounds.add(next);
      }
      if (textGlowColors.containsKey(index)) textGlowColors[next] = textGlowColors[index]!;
      if (textShadowStrengths.containsKey(index)) {
        textShadowStrengths[next] = textShadowStrengths[index]!;
      }
      if (textGlowStrengths.containsKey(index)) textGlowStrengths[next] = textGlowStrengths[index]!;
      if (textAlignments.containsKey(index)) textAlignments[next] = textAlignments[index]!;
      if (textLetterSpacings.containsKey(index)) textLetterSpacings[next] = textLetterSpacings[index]!;
      if (textOpacities.containsKey(index)) textOpacities[next] = textOpacities[index]!;
      if (textLineHeights.containsKey(index)) textLineHeights[next] = textLineHeights[index]!;
      if (textOutlineWidths.containsKey(index)) textOutlineWidths[next] = textOutlineWidths[index]!;
      if (textOutlineColors.containsKey(index)) textOutlineColors[next] = textOutlineColors[index]!;
      if (textCurves.containsKey(index)) textCurves[next] = textCurves[index]!;
      if (gradientTextOverlayIds.contains(index)) gradientTextOverlayIds.add(next);
      if (customFontPaths.containsKey(index)) customFontPaths[next] = customFontPaths[index]!;
      if (boldTextOverlayIds.contains(index)) boldTextOverlayIds.add(next);
      if (italicTextOverlayIds.contains(index)) italicTextOverlayIds.add(next);
      if (underlineTextOverlayIds.contains(index)) underlineTextOverlayIds.add(next);
      if (strikeTextOverlayIds.contains(index)) strikeTextOverlayIds.add(next);
      _selectCanvasObject(textIndex: next);
    });
  }

  void chooseTextPreset() => _openTextOption(_EditorOptions.textPreset);

  void _openTextOption(_EditorOptions option) {
    if (_activeTextIndex != null) _toggleEditorOptions(option);
  }

  Widget _textPresetOptions(int index) => _optionScroll(
        Wrap(
          runSpacing: 8,
          spacing: 8,
          children: [
            for (final preset in const [
              'Headline',
              'Caption',
              'Neon',
              'Elegant'
            ])
              ActionChip(
                label: Text(AppLanguage.tr(preset)),
                onPressed: () {
                  _rememberTextEdit();
                  setState(() {
                    if (preset == 'Headline') {
                      boldTextOverlayIds.add(index);
                      textScales[index] = 1.5;
                      textLetterSpacings[index] = 1.2;
                      textGlowStrengths[index] = 0;
                    } else if (preset == 'Caption') {
                      boldTextOverlayIds.remove(index);
                      textScales[index] = 0.75;
                      textLetterSpacings[index] = 0;
                      textGlowStrengths[index] = 0;
                    } else if (preset == 'Neon') {
                      boldTextOverlayIds.add(index);
                      textColors[index] = const Color(0xFF00E5FF);
                      textGlowColors[index] = const Color(0xFF00E5FF);
                      textGlowStrengths[index] = 110;
                    } else {
                      boldTextOverlayIds.remove(index);
                      italicTextOverlayIds.add(index);
                      textColors[index] = const Color(0xFFFFD700);
                      textGlowStrengths[index] = 0;
                      if (!_hasArabicScript(overlays[index])) {
                        customFontPaths.remove(index);
                        textFonts[index] = 'PlayfairDisplayLocal';
                      }
                    }
                  });
                },
              ),
          ],
        ),
      );

  Map<String, Object?> _captureTextSnapshot() => <String, Object?>{
    'selectedTextIndex': selectedTextIndex,
    'overlays': List<String>.from(overlays),
    'textOverlayIds': Set<int>.from(textOverlayIds),
    'stickerOverlayIds': Set<int>.from(stickerOverlayIds),
    'textPositions': Map<int, Offset>.from(textPositions),
    'textScales': Map<int, double>.from(textScales),
    'textShadowStrengths': Map<int, double>.from(textShadowStrengths),
    'textGlowStrengths': Map<int, double>.from(textGlowStrengths),
    'textLetterSpacings': Map<int, double>.from(textLetterSpacings),
    'textOpacities': Map<int, double>.from(textOpacities),
    'textLineHeights': Map<int, double>.from(textLineHeights),
    'textOutlineWidths': Map<int, double>.from(textOutlineWidths),
    'textCurves': Map<int, double>.from(textCurves),
    'textFonts': Map<int, String>.from(textFonts),
    'textAlignments': Map<int, String>.from(textAlignments),
    'customFontPaths': Map<int, String>.from(customFontPaths),
    'textColors': Map<int, Color>.from(textColors),
    'textBgColors': Map<int, Color>.from(textBgColors),
    'textBgDesigns': Map<int, String>.from(textBgDesigns),
    'textBgOpacities': Map<int, double>.from(textBgOpacities),
    'textBgPaddings': Map<int, double>.from(textBgPaddings),
    'textBgEdges': Map<int, EdgeInsets>.from(textBgEdges),
    'textBgRadii': Map<int, double>.from(textBgRadii),
    'textBgBorders': Map<int, double>.from(textBgBorders),
    'textBgShadows': Map<int, double>.from(textBgShadows),
    'textBgGradients': Set<int>.from(textBgGradients),
    'disabledTextBackgrounds': Set<int>.from(_disabledTextBackgrounds),
    'textGlowColors': Map<int, Color>.from(textGlowColors),
    'textOutlineColors': Map<int, Color>.from(textOutlineColors),
    'boldTextOverlayIds': Set<int>.from(boldTextOverlayIds),
    'italicTextOverlayIds': Set<int>.from(italicTextOverlayIds),
    'underlineTextOverlayIds': Set<int>.from(underlineTextOverlayIds),
    'strikeTextOverlayIds': Set<int>.from(strikeTextOverlayIds),
    'gradientTextOverlayIds': Set<int>.from(gradientTextOverlayIds),
  };

  void _restoreTextSnapshot(Map<String, Object?> snapshot) {
    final restoredTextIndex = snapshot['selectedTextIndex'] as int?;
    overlays..clear()..addAll(snapshot['overlays'] as List<String>);
    textOverlayIds..clear()..addAll(snapshot['textOverlayIds'] as Set<int>);
    stickerOverlayIds..clear()..addAll(snapshot['stickerOverlayIds'] as Set<int>);
    textPositions..clear()..addAll(snapshot['textPositions'] as Map<int, Offset>);
    textScales..clear()..addAll(snapshot['textScales'] as Map<int, double>);
    textShadowStrengths
      ..clear()
      ..addAll(snapshot['textShadowStrengths'] as Map<int, double>);
    textGlowStrengths..clear()..addAll(snapshot['textGlowStrengths'] as Map<int, double>);
    textLetterSpacings..clear()..addAll(snapshot['textLetterSpacings'] as Map<int, double>);
    textOpacities..clear()..addAll(snapshot['textOpacities'] as Map<int, double>);
    textLineHeights..clear()..addAll(snapshot['textLineHeights'] as Map<int, double>);
    textOutlineWidths..clear()..addAll(snapshot['textOutlineWidths'] as Map<int, double>);
    textCurves..clear()..addAll(snapshot['textCurves'] as Map<int, double>);
    textFonts..clear()..addAll(snapshot['textFonts'] as Map<int, String>);
    textAlignments..clear()..addAll(snapshot['textAlignments'] as Map<int, String>);
    customFontPaths..clear()..addAll(snapshot['customFontPaths'] as Map<int, String>);
    textColors..clear()..addAll(snapshot['textColors'] as Map<int, Color>);
    textBgColors..clear()..addAll(snapshot['textBgColors'] as Map<int, Color>);
    textBgDesigns..clear()..addAll(snapshot['textBgDesigns'] as Map<int, String>);
    textBgOpacities..clear()..addAll(snapshot['textBgOpacities'] as Map<int, double>);
    textBgPaddings..clear()..addAll(snapshot['textBgPaddings'] as Map<int, double>);
    textBgEdges..clear()..addAll(snapshot['textBgEdges'] as Map<int, EdgeInsets>);
    textBgRadii..clear()..addAll(snapshot['textBgRadii'] as Map<int, double>);
    textBgBorders..clear()..addAll(snapshot['textBgBorders'] as Map<int, double>);
    textBgShadows..clear()..addAll(snapshot['textBgShadows'] as Map<int, double>);
    textBgGradients..clear()..addAll(snapshot['textBgGradients'] as Set<int>);
    _disabledTextBackgrounds
      ..clear()
      ..addAll(snapshot['disabledTextBackgrounds'] as Set<int>);
    textGlowColors..clear()..addAll(snapshot['textGlowColors'] as Map<int, Color>);
    textOutlineColors..clear()..addAll(snapshot['textOutlineColors'] as Map<int, Color>);
    boldTextOverlayIds..clear()..addAll(snapshot['boldTextOverlayIds'] as Set<int>);
    italicTextOverlayIds..clear()..addAll(snapshot['italicTextOverlayIds'] as Set<int>);
    underlineTextOverlayIds..clear()..addAll(snapshot['underlineTextOverlayIds'] as Set<int>);
    strikeTextOverlayIds..clear()..addAll(snapshot['strikeTextOverlayIds'] as Set<int>);
    gradientTextOverlayIds..clear()..addAll(snapshot['gradientTextOverlayIds'] as Set<int>);
    _clearCanvasSelection();
    if (restoredTextIndex != null &&
        restoredTextIndex >= 0 &&
        restoredTextIndex < overlays.length &&
        textOverlayIds.contains(restoredTextIndex)) {
      selectedTextIndex = restoredTextIndex;
    }
  }

  void _rememberTextEdit() {
    _textUndoHistory.add(_captureTextSnapshot());
    if (_textUndoHistory.length > 25) _textUndoHistory.removeAt(0);
    _textRedoHistory.clear();
  }

  void undoTextEdit() {
    if (_textUndoHistory.isEmpty) { msg('Undo history خالی ہے'); return; }
    final previous = _textUndoHistory.removeLast();
    _textRedoHistory.add(_captureTextSnapshot());
    setState(() => _restoreTextSnapshot(previous));
  }

  void redoTextEdit() {
    if (_textRedoHistory.isEmpty) { msg('Redo history خالی ہے'); return; }
    final next = _textRedoHistory.removeLast();
    _textUndoHistory.add(_captureTextSnapshot());
    setState(() => _restoreTextSnapshot(next));
  }

  void adjustSelectedTextCurve(double delta) {
    final index = _activeTextIndex;
    if (index == null) return;
    if (overlays[index].contains('\n')) {
      msg('Choose a single line for curved text (Urdu / English).');
      return;
    }
    _rememberTextEdit();
    setState(() => textCurves[index] =
      ((textCurves[index] ?? 0.0) + delta).clamp(-1.0, 1.0).toDouble());
  }

  void toggleSelectedTextGradient() {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() {
      if (!gradientTextOverlayIds.add(index)) gradientTextOverlayIds.remove(index);
    });
  }

  void adjustSelectedTextOutline(double delta) {
    final index = _activeTextIndex;
    if (index == null) return;
    _rememberTextEdit();
    setState(() => textOutlineWidths[index] =
      ((textOutlineWidths[index] ?? 0.0) + delta).clamp(0.0, 8.0).toDouble());
  }

  void cycleTextOutlineColor() {
    final index = _activeTextIndex;
    if (index == null) return;
    const colors = [Colors.black, Colors.white, Color(0xFFFFD700),
      Color(0xFF00E5FF), Color(0xFFFF1744)];
    _rememberTextEdit();
    setState(() {
      final current = textOutlineColors[index] ?? colors.first;
      final i = colors.indexOf(current);
      textOutlineColors[index] = colors[(i + 1) % colors.length];
    });
  }

  // Choose the target in the import flow instead of showing
  // "Select text first" when selection was cleared (e.g. after Save).
  Future<int?> _chooseFontImportTarget() async {
    final active = selectedTextIndex;
    if (active != null && active >= 0 && active < overlays.length &&
        textOverlayIds.contains(active)) {
      return active;
    }
    final candidates = textOverlayIds.toList()
      ..removeWhere((i) => i < 0 || i >= overlays.length)
      ..sort();
    if (candidates.isEmpty) {
      final create = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppLanguage.tr('Import Font')),
          content: Text(AppLanguage.tr('Add text to the poster first. Create new text?')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppLanguage.tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppLanguage.tr('Add Text')),
            ),
          ],
        ),
      );
      if (create != true || !mounted) return null;
      await addText();
      if (!mounted) return null;
      final newIndex = selectedTextIndex;
      return newIndex != null && textOverlayIds.contains(newIndex)
          ? newIndex : null;
    }

    final picked = await _pickTextLayer('Choose Text for Font', allowAdd: true);
    if (!mounted || picked == null) return null;
    if (picked == -1) {
      await addText();
      if (!mounted) return null;
      final newIndex = selectedTextIndex;
      return newIndex != null && textOverlayIds.contains(newIndex)
          ? newIndex : null;
    }
    if (!textOverlayIds.contains(picked) || picked >= overlays.length) {
      return null;
    }
    setState(() => _selectCanvasObject(textIndex: picked));
    return picked;
  }

  Future<int?> _pickTextLayer(String title, {bool allowAdd = false}) async {
    final candidates = textOverlayIds
        .where((index) => index >= 0 && index < overlays.length)
        .toList()
      ..sort();
    final revision = _textSelectionRevision;
    final selected = _selectedTextForEditing;
    final picked = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr(title)),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (order, index) in candidates.indexed)
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  selected: index == selected,
                  trailing: index == selected ? const Icon(Icons.check) : null,
                  title: Text(
                    overlays[index],
                    textDirection: _textInputDirection(overlays[index]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('${AppLanguage.tr('Text')} ${order + 1}'),
                  onTap: () => Navigator.pop(dialogContext, index),
                ),
              if (allowAdd)
                ListTile(
                  leading: const Icon(Icons.add),
                  title: Text(AppLanguage.tr('Add New Text')),
                  onTap: () => Navigator.pop(dialogContext, -1),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLanguage.tr('Cancel')),
          ),
        ],
      ),
    );
    return mounted && revision == _textSelectionRevision ? picked : null;
  }

  Future<void> _selectTextLayer() async {
    if (textOverlayIds.isEmpty) {
      await addText();
      return;
    }
    final index = await _pickTextLayer('Text Layers', allowAdd: true);
    if (index == null || !mounted) return;
    if (index == -1) {
      await addText();
    } else {
      setState(() => _selectCanvasObject(textIndex: index));
    }
  }

  Future<void> importSelectedTextFont() async {
    final index = await _chooseFontImportTarget();
    if (index == null || !mounted) return;
    final revision = _textSelectionRevision;
    bool isCurrent() =>
        mounted &&
        !_isRestartingProject &&
        _selectedTextForEditing == index &&
        _textSelectionRevision == revision;
    File? staged;
    Completer<void>? operationDone;
    var committed = false;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf'],
        withData: true,
      );
      if (result == null || !isCurrent()) return;
      final chosen = result.files.single;
      final bytes = chosen.bytes;
      if (bytes == null || bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        msg('صرف 5MB تک TTF/OTF font منتخب کریں');
        return;
      }
      if (bytes.length < 4) { msg('غلط فونٹ فائل'); return; }
      final signature = bytes.sublist(0, 4);
      final isTrueType = signature[0] == 0 && signature[1] == 1 &&
          signature[2] == 0 && signature[3] == 0;
      final isOpenType = String.fromCharCodes(signature) == 'OTTO';
      if (!isTrueType && !isOpenType) {
        msg('یہ درست TTF/OTF font فائل نہیں ہے');
        return;
      }
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final family = 'VotingCustomFont$stamp';
      final dir = await _projectDirectory();
      final extension = isOpenType ? 'otf' : 'ttf';
      final path = '${dir.path}/custom_font_$stamp.$extension';
      if (!isCurrent()) return;
      operationDone = Completer<void>();
      _inFlightProjectOperations.add(operationDone.future);
      await ui.loadFontFromList(bytes, fontFamily: family);
      if (!isCurrent()) return;
      final file = projectFile(path);
      staged = file;
      _inFlightProjectFiles.add(path);
      await file.writeAsBytes(bytes, flush: true);
      if (!isCurrent()) return;
      _rememberTextEdit();
      setState(() {
        _loadedCustomFontFamilies.add(family);
        _needsFontCleanup = true;
        customFontPaths[index] = path;
        textFonts[index] = family;
      });
      committed = true;
      msg('Custom font منتخب ٹیکسٹ پر لاگو ہوگیا');
    } catch (_) {
      if (isCurrent()) msg('Font import failed.');
    } finally {
      try {
        final file = staged;
        if (file != null) _inFlightProjectFiles.remove(file.path);
        if (file != null && !committed) {
          try {
            await file.delete();
          } on FileSystemException {
            // A failed write may leave no file to remove.
          }
        }
      } finally {
        final operation = operationDone;
        if (operation != null) {
          operation.complete();
          _inFlightProjectOperations.remove(operation.future);
        }
      }
    }
  }

  Future<String?> _showPosterTextDialog({String? original}) {
    var input = original ?? '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          final direction = _textInputDirection(input);
          final alignment = direction == TextDirection.rtl
              ? TextAlign.right
              : TextAlign.left;
          final decoration = InputDecoration(
            hintText: AppLanguage.tr('اردو یا English میں ٹیکسٹ لکھیں'),
            border: const OutlineInputBorder(),
          );
          final canSave = input.trim().isNotEmpty &&
              (original == null || input.trim() != original.trim());
          void saveText() {
            if (canSave) Navigator.pop(dialogContext, input.trim());
          }
          void changeText(String text) => update(() => input = text);

          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter, control: true):
                  saveText,
              const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                  saveText,
            },
            child: AlertDialog(
              scrollable: true,
              title: Text(AppLanguage.tr(
                original == null ? 'متن شامل کریں' : 'Edit Text',
              )),
              content: TextFormField(
                initialValue: original,
                onChanged: changeText,
                autofocus: true,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 5,
                textDirection: direction,
                textAlign: alignment,
                decoration: decoration,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(AppLanguage.tr('Cancel')),
                ),
                FilledButton(
                  onPressed: canSave ? saveText : null,
                  child: Text(AppLanguage.tr(original == null ? 'Add' : 'Save')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> addText() async {
    final value = await _showPosterTextDialog();
    if (value != null && mounted) _insertPosterText(value);
  }

  Future<void> _addVotingDetails() async {
    final details = await showDialog<String>(
      context: context,
      builder: (_) => const VotingDetailsDialog(),
    );
    if (details != null && mounted) {
      _insertPosterText(details, withBackground: true);
    }
  }

  void _insertPosterText(String value, {bool withBackground = false}) {
    _rememberTextEdit();
    setState(() {
      overlays.add(value);
      final index = overlays.length - 1;
      textOverlayIds.add(index);
      textFonts[index] = RegExp(r'[\u0600-\u06FF]').hasMatch(value)
          ? 'NotoNastaliqUrdu'
          : 'RobotoLocal';
      if (withBackground) {
        _enableTextBackground(index);
        textBgOpacities[index] = 1.0;
        textColors[index] = Colors.white;
      }
      _selectCanvasObject(textIndex: index);
    });
  }




  Future<void> editSelectedText() async {
    if (textOverlayIds.isEmpty) {
      await addText();
      return;
    }
    final index = _selectedTextForEditing ?? await _pickTextLayer('Edit Text');
    if (!mounted || index == null) return;
    if (_selectedTextForEditing != index) {
      setState(() => _selectCanvasObject(textIndex: index));
    }
    final revision = _textSelectionRevision;
    final value = await _showPosterTextDialog(original: overlays[index]);
    if (value != null) _replaceSelectedText(index, revision, value);
  }

  Future<void> _changeSelectedTextCase() async {
    final index = _activeTextIndex;
    if (index == null) return;
    final revision = _textSelectionRevision;
    final original = overlays[index];
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(AppLanguage.tr('Text case')),
        children: [
          for (final (label, result) in [
            ('UPPERCASE', original.toUpperCase()),
            ('lowercase', original.toLowerCase()),
          ])
            ListTile(
              enabled: result != original,
              title: Text(AppLanguage.tr(label)),
              onTap: () => Navigator.pop(dialogContext, result),
            ),
        ],
      ),
    );
    if (value != null) _replaceSelectedText(index, revision, value);
  }

  void _replaceSelectedText(int index, int revision, String value) {
    if (!mounted ||
        _textSelectionRevision != revision ||
        _selectedTextForEditing != index ||
        overlays[index] == value) {
      return;
    }
    _rememberTextEdit();
    setState(() => overlays[index] = value);
  }

  List<Shadow> _textGlowShadows(int index) {
    final intensity =
        (textGlowStrengths[index] ?? 0.0).clamp(0.0, 200.0).toDouble();

    if (intensity <= 0) return const <Shadow>[];

    final color =
        textGlowColors[index] ?? const Color(0xFFFF1744);
    final level = intensity / 200.0;
    final power = intensity / 100.0;

    return <Shadow>[
      Shadow(
        color: color.withOpacity((0.35 + 0.35 * level).clamp(0.0, 1.0)),
        blurRadius: 3.0 + 8.0 * power,
      ),
      Shadow(
        color: color.withOpacity((0.30 + 0.50 * level).clamp(0.0, 1.0)),
        blurRadius: 6.0 + 18.0 * power,
      ),
      Shadow(
        color: color.withOpacity((0.25 + 0.60 * level).clamp(0.0, 1.0)),
        blurRadius: 10.0 + 30.0 * power,
      ),
    ];
  }

  void chooseTextColor() => _openTextOption(_EditorOptions.textColor);

  static List<Color> _buildTextColorPalette() {
    final premium = <Color>[
      const Color(0xFFFFD700),
      const Color(0xFFFFC857),
      const Color(0xFFB8860B),
      const Color(0xFFFFE5A3),
      const Color(0xFFE5C07B),
      const Color(0xFFB76E79),
      const Color(0xFFE8A0A8),
      const Color(0xFFAD6A6A),
      const Color(0xFFC0C0C0),
      const Color(0xFFE8E8E8),
      const Color(0xFF8A8A8A),
      const Color(0xFFFFFFFF),
      const Color(0xFF39FF14),
      const Color(0xFFFF00FF),
      const Color(0xFF00FFFF),
      const Color(0xFFFF3131),
      const Color(0xFF7DF9FF),
      const Color(0xFFFF6EC7),
      const Color(0xFFB026FF),
      const Color(0xFFFE4EDA),
      const Color(0xFF00FF9C),
      const Color(0xFFFF7A00),
      const Color(0xFF001F3F),
      const Color(0xFF4B0082),
      const Color(0xFF004D40),
      const Color(0xFF800020),
      const Color(0xFF4169E1),
      const Color(0xFFDC143C),
      const Color(0xFF228B22),
      const Color(0xFFFFDAB9),
      const Color(0xFFFFB6C1),
      const Color(0xFFB0E0E6),
      const Color(0xFFD8BFD8),
      const Color(0xFFF5F5DC),
    ];

    final palette = <Color>[...premium];
    for (var h = 0; h < 360; h += 12) {
      for (final sat in <double>[0.45, 0.70, 0.90, 1.0]) {
        for (final val in <double>[0.55, 0.75, 0.95]) {
          palette.add(HSVColor.fromAHSV(1, h.toDouble(), sat, val).toColor());
        }
      }
    }
    for (var i = 0; i <= 10; i++) {
      final v = i / 10;
      palette.add(HSVColor.fromAHSV(1, 0, 0, v).toColor());
    }

    return palette;
  }

  static final _textColorPalette = _buildTextColorPalette();

  Future<void> _openCustomTextColor(int index) async {
    final revision = _textSelectionRevision;
    final initial = textColors[index] ?? Colors.white;
    final hsv = HSVColor.fromColor(initial);
    var hue = hsv.hue;
    var saturation = hsv.saturation;
    var value = hsv.value;

    final selected = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) {
          final color =
              HSVColor.fromAHSV(hsv.alpha, hue, saturation, value).toColor();
          return AlertDialog(
            backgroundColor: const Color(0xFF101827),
            title: Text(
              AppLanguage.tr('Custom Color'),
              style: TextStyle(color: Colors.white),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('${AppLanguage.tr('Hue')}: ${hue.round()}°',
                      style: const TextStyle(color: Colors.white)),
                  Slider(
                    value: hue,
                    min: 0,
                    max: 360,
                    activeColor: color,
                    onChanged: (v) => dialogSetState(() => hue = v),
                  ),
                  Text('${AppLanguage.tr('Saturation')}: ${(saturation * 100).round()}%',
                      style: const TextStyle(color: Colors.white)),
                  Slider(
                    value: saturation,
                    min: 0,
                    max: 1,
                    activeColor: color,
                    onChanged: (v) => dialogSetState(() => saturation = v),
                  ),
                  Text('${AppLanguage.tr('Brightness')}: ${(value * 100).round()}%',
                      style: const TextStyle(color: Colors.white)),
                  Slider(
                    value: value,
                    min: 0,
                    max: 1,
                    activeColor: color,
                    onChanged: (v) => dialogSetState(() => value = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(AppLanguage.tr('Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, color),
                child: Text(AppLanguage.tr('Done')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted ||
        selected == null ||
        _textSelectionRevision != revision ||
        _selectedTextForEditing != index ||
        selected == initial) {
      return;
    }
    _rememberTextEdit();
    setState(() => textColors[index] = selected);
  }

  Widget _textColorOptions(int index) {
    final selectedColor = textColors[index] ?? Colors.white;

    void select(Color color) {
      _rememberTextEdit();
      setState(() => textColors[index] = color);
    }

    return CustomScrollView(
      primary: false,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    overlays[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selectedColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: AppLanguage.tr('Custom'),
                  icon: const Icon(Icons.colorize),
                  onPressed: () => _openCustomTextColor(index),
                ),
                IconButton(
                  tooltip: AppLanguage.tr('Reset to white'),
                  icon: const Icon(Icons.refresh),
                  onPressed: () => select(Colors.white),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 56,
              mainAxisExtent: 48,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
            ),
            itemCount: _textColorPalette.length,
            itemBuilder: (context, index) {
              final color = _textColorPalette[index];
              final selected = color == selectedColor;
              final hex =
                  color.toARGB32().toRadixString(16).substring(2).toUpperCase();
              return Semantics(
                selected: selected,
                button: true,
                child: Tooltip(
                  message: '#$hex',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => select(color),
                    child: Ink(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? Colors.white : Colors.white24,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: selected
                          ? Icon(Icons.check,
                              color: color.computeLuminance() > 0.45
                                  ? Colors.black
                                  : Colors.white)
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void chooseTextFont() => _openTextOption(_EditorOptions.textFont);

  void _applyTextBackgroundPreset(int index, String? name) {
    if (_selectedTextForEditing != index) return;
    _rememberTextEdit();
    setState(() {
      _disabledTextBackgrounds.remove(index);
      if (name == null) {
        textBgDesigns.remove(index);
        textBgColors.remove(index);
        textBgOpacities.remove(index);
        textBgPaddings.remove(index);
        textBgEdges.remove(index);
        textBgRadii.remove(index);
        textBgBorders.remove(index);
        textBgShadows.remove(index);
        textBgGradients.remove(index);
        return;
      }
      final preset = premiumTextBackgrounds[name]!;
      textBgDesigns[index] = name;
      textBgColors[index] = Color(preset.$1);
      textBgOpacities[index] = .95;
      textBgPaddings[index] = 6;
      textBgRadii[index] = preset.$4;
      textBgBorders[index] = 1.5;
      textBgShadows[index] = 3;
      textBgGradients.add(index);
    });
  }

  Widget _premiumBackgroundOptions(int index) {
    void apply(String? name) => _applyTextBackgroundPreset(index, name);

    return _optionScroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: Text(AppLanguage.tr('None / Reset')),
                onPressed: () => apply(null),
              ),
              ActionChip(
                label: Text(AppLanguage.tr('Adjust background')),
                onPressed: editTextBackground,
              ),
              ActionChip(
                label: Text(AppLanguage.tr('Use white text')),
                onPressed: () {
                  _rememberTextEdit();
                  setState(() => textColors[index] = Colors.white);
                },
              ),
              ActionChip(
                label: Text(AppLanguage.tr('Choose a matching font')),
                onPressed: chooseTextFont,
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in premiumTextBackgrounds.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Semantics(
                      button: true,
                      selected: textBgDesigns[index] == entry.key,
                      child: InkWell(
                        onTap: () => apply(entry.key),
                        child: TextBackgroundPlate(
                          color: Color(entry.value.$1),
                          design: entry.key,
                          gradient: true,
                          radius: entry.value.$4,
                          borderWidth: textBgDesigns[index] == entry.key
                              ? 3
                              : 1.5,
                          child: SizedBox(
                            width: 115,
                            child: Column(
                              children: [
                                const Text(
                                  'تگڑا مقابلہ',
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontFamily: 'NotoNastaliqUrdu',
                                    fontSize: 17,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  entry.key,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _textFontOptions(int index) {
    final isUrdu = RegExp(r'[\u0600-\u06FF]').hasMatch(overlays[index]);
    final fonts = isUrdu
        ? <(String, String)>[
            ('NotoNastaliqUrdu', 'اردو نستعلیق'),
            ('NotoNaskhArabic', 'Noto Naskh Arabic'),
            ('Gulzar', 'Gulzar'),
            ('Lateef', 'Lateef'),
          ]
        : <(String, String)>[
            ('RobotoLocal', 'Modern'),
            ('OswaldLocal', 'Bold'),
            ('PlayfairDisplayLocal', 'Elegant'),
            ('PacificoLocal', 'Handwriting'),
          ];

    return _optionScroll(
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (family, name) in fonts)
              ChoiceChip(
                label: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLanguage.tr(name)),
                    if (isUrdu) ...[
                      Text(
                        'تگڑا مقابلہ',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: family, fontSize: 22),
                      ),
                      Text(
                        'ووٹنگ پوسٹر کے لیے خوب صورت اردو ۱۲۳',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: family, fontSize: 14),
                      ),
                    ],
                    Text(
                      'Voting Pro 123',
                      style: TextStyle(
                        fontFamily: family,
                        fontFamilyFallback: const ['RobotoLocal'],
                      ),
                    ),
                  ],
                ),
                selected:
                    textFonts[index] == family &&
                    !customFontPaths.containsKey(index),
                onSelected: (_) {
                  _rememberTextEdit();
                  setState(() {
                    customFontPaths.remove(index);
                    textFonts[index] = family;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  void zoomSelectedText(double factor) {
    final index = selectedTextIndex;
    if (index == null || index < 0 || index >= overlays.length || !textOverlayIds.contains(index)) return;
    _rememberTextEdit();
    setState(() {
      textScales[index] = ((textScales[index] ?? 1.0) * factor)
          .clamp(0.4, 4.0).toDouble();
    });
  }

  void zoomSelectedSticker(double factor) {
    final index = selectedStickerIndex;
    if (index == null || index < 0 || index >= overlays.length || stickerOverlayIds.contains(index) == false) return;
    // Text and emoji share the same indexed overlay history.
    _rememberTextEdit();
    setState(() {
      textScales[index] = ((textScales[index] ?? 1.0) * factor).clamp(0.4, 4.0).toDouble();
    });
  }

  void deleteSelectedText({int? targetIndex}) {
    final index = targetIndex ?? selectedTextIndex;
    if (index == null ||
        index < 0 ||
        index >= overlays.length ||
        !textOverlayIds.contains(index)) {
      if (targetIndex == null) msg('Select text to delete');
      return;
    }

    _rememberTextEdit();
    setState(() {
      _textSelectionRevision++;
      overlays.removeAt(index);

      final oldPositions = Map<int, Offset>.from(textPositions);
      final oldScales = Map<int, double>.from(textScales);
      final oldFonts = Map<int, String>.from(textFonts);
      final oldColors = Map<int, Color>.from(textColors);
      final oldBgColors = Map<int, Color>.from(textBgColors);
      final oldBgDesigns = Map<int, String>.from(textBgDesigns);
      final oldBgOpacities = Map<int, double>.from(textBgOpacities);
      final oldBgPaddings = Map<int, double>.from(textBgPaddings);
      final oldBgEdges = Map<int, EdgeInsets>.from(textBgEdges);
      final oldBgRadii = Map<int, double>.from(textBgRadii);
      final oldBgBorders = Map<int, double>.from(textBgBorders);
      final oldBgShadows = Map<int, double>.from(textBgShadows);
      final oldBgGradients = Set<int>.from(textBgGradients);
      final oldDisabledBackgrounds = Set<int>.from(_disabledTextBackgrounds);
      final oldGlowColors = Map<int, Color>.from(textGlowColors);
      final oldShadowStrengths = Map<int, double>.from(textShadowStrengths);
      final oldGlowStrengths = Map<int, double>.from(textGlowStrengths);
      final oldAlignments = Map<int, String>.from(textAlignments);
      final oldSpacings = Map<int, double>.from(textLetterSpacings);
      final oldBoldIds = Set<int>.from(boldTextOverlayIds);
      final oldItalicIds = Set<int>.from(italicTextOverlayIds);
      final oldUnderlineIds = Set<int>.from(underlineTextOverlayIds);
      final oldStrikeIds = Set<int>.from(strikeTextOverlayIds);
      final oldOpacities = Map<int, double>.from(textOpacities);
      final oldLineHeights = Map<int, double>.from(textLineHeights);
      final oldOutlineWidths = Map<int, double>.from(textOutlineWidths);
      final oldOutlineColors = Map<int, Color>.from(textOutlineColors);
      final oldCurves = Map<int, double>.from(textCurves);
      final oldGradients = Set<int>.from(gradientTextOverlayIds);
      final oldCustomPaths = Map<int, String>.from(customFontPaths);

      textPositions.clear();
      textScales.clear();
      textFonts.clear();
      textColors.clear();
      textBgColors.clear();
      textBgDesigns.clear();
      textBgOpacities.clear();
      textBgPaddings.clear();
      textBgEdges.clear();
      textBgRadii.clear();
      textBgBorders.clear();
      textBgShadows.clear();
      textBgGradients.clear();
      _disabledTextBackgrounds.clear();
      textGlowColors.clear();
      textGlowStrengths.clear();
      textShadowStrengths.clear();
      textAlignments.clear();
      textLetterSpacings.clear();
      boldTextOverlayIds.clear();
      italicTextOverlayIds.clear();
      underlineTextOverlayIds.clear();
      strikeTextOverlayIds.clear();
      textOpacities.clear();
      textLineHeights.clear();
      textOutlineWidths.clear();
      textOutlineColors.clear();
      textCurves.clear();
      gradientTextOverlayIds.clear();
      customFontPaths.clear();

      final oldTextIds = Set<int>.from(textOverlayIds);
      final oldStickerIds = Set<int>.from(stickerOverlayIds);
      textOverlayIds.clear();
      stickerOverlayIds.clear();

      for (var i = 0; i < overlays.length; i++) {
        final sourceIndex = i < index ? i : i + 1;

        if (oldPositions[sourceIndex] case final position?) {
          textPositions[i] = position;
        } else if (i != sourceIndex) {
          // Keep the old implicit position when a surviving layer is reindexed.
          textPositions[i] = _defaultOverlayPosition(sourceIndex);
        }
        if (oldScales.containsKey(sourceIndex)) {
          textScales[i] = oldScales[sourceIndex]!;
        }
        if (oldFonts.containsKey(sourceIndex)) textFonts[i] = oldFonts[sourceIndex]!;
        if (oldColors.containsKey(sourceIndex)) textColors[i] = oldColors[sourceIndex]!;
        if (oldBgColors.containsKey(sourceIndex)) textBgColors[i] = oldBgColors[sourceIndex]!;
        if (oldBgDesigns[sourceIndex] case final design?) textBgDesigns[i] = design;
        if (oldBgOpacities.containsKey(sourceIndex)) textBgOpacities[i] = oldBgOpacities[sourceIndex]!;
        if (oldBgPaddings.containsKey(sourceIndex)) textBgPaddings[i] = oldBgPaddings[sourceIndex]!;
        if (oldBgEdges[sourceIndex] case final edges?) textBgEdges[i] = edges;
        if (oldBgRadii.containsKey(sourceIndex)) textBgRadii[i] = oldBgRadii[sourceIndex]!;
        if (oldBgBorders.containsKey(sourceIndex)) textBgBorders[i] = oldBgBorders[sourceIndex]!;
        if (oldBgShadows.containsKey(sourceIndex)) textBgShadows[i] = oldBgShadows[sourceIndex]!;
        if (oldBgGradients.contains(sourceIndex)) textBgGradients.add(i);
        if (oldDisabledBackgrounds.contains(sourceIndex)) {
          _disabledTextBackgrounds.add(i);
        }
        if (oldGlowColors.containsKey(sourceIndex)) {
          textGlowColors[i] = oldGlowColors[sourceIndex]!;
        }
        if (oldShadowStrengths.containsKey(sourceIndex)) {
          textShadowStrengths[i] = oldShadowStrengths[sourceIndex]!;
        }
        if (oldGlowStrengths.containsKey(sourceIndex)) {
          textGlowStrengths[i] = oldGlowStrengths[sourceIndex]!;
        }
        if (oldAlignments.containsKey(sourceIndex)) textAlignments[i] = oldAlignments[sourceIndex]!;
        if (oldSpacings.containsKey(sourceIndex)) textLetterSpacings[i] = oldSpacings[sourceIndex]!;
        if (oldBoldIds.contains(sourceIndex)) boldTextOverlayIds.add(i);
        if (oldItalicIds.contains(sourceIndex)) italicTextOverlayIds.add(i);
        if (oldUnderlineIds.contains(sourceIndex)) underlineTextOverlayIds.add(i);
        if (oldStrikeIds.contains(sourceIndex)) strikeTextOverlayIds.add(i);
        if (oldOpacities.containsKey(sourceIndex)) textOpacities[i] = oldOpacities[sourceIndex]!;
        if (oldLineHeights.containsKey(sourceIndex)) textLineHeights[i] = oldLineHeights[sourceIndex]!;
        if (oldOutlineWidths.containsKey(sourceIndex)) textOutlineWidths[i] = oldOutlineWidths[sourceIndex]!;
        if (oldOutlineColors.containsKey(sourceIndex)) textOutlineColors[i] = oldOutlineColors[sourceIndex]!;
        if (oldCurves.containsKey(sourceIndex)) textCurves[i] = oldCurves[sourceIndex]!;
        if (oldGradients.contains(sourceIndex)) gradientTextOverlayIds.add(i);
        if (oldCustomPaths.containsKey(sourceIndex)) customFontPaths[i] = oldCustomPaths[sourceIndex]!;
        if (oldTextIds.contains(sourceIndex)) {
          textOverlayIds.add(i);
        }
        if (oldStickerIds.contains(sourceIndex)) {
          stickerOverlayIds.add(i);
        }
      }

      if (selectedStickerIndex != null) {
        if (selectedStickerIndex == index) {
          selectedStickerIndex = null;
        } else if (selectedStickerIndex! > index) {
          selectedStickerIndex = selectedStickerIndex! - 1;
        }
      }
      if (selectedTextIndex != null) {
        if (selectedTextIndex == index) {
          selectedTextIndex = null;
        } else if (selectedTextIndex! > index) {
          selectedTextIndex = selectedTextIndex! - 1;
        }
      }
    });
  }


  void deleteSelectedSticker() {
    final index = selectedStickerIndex;
    if (index == null ||
        index < 0 ||
        index >= overlays.length ||
        !stickerOverlayIds.contains(index)) {
      return;
    }

    _rememberTextEdit();
    setState(() {
      _textSelectionRevision++;
      overlays.removeAt(index);

      final oldPositions = Map<int, Offset>.from(textPositions);
      final oldScales = Map<int, double>.from(textScales);
      final oldFonts = Map<int, String>.from(textFonts);
      final oldColors = Map<int, Color>.from(textColors);
      final oldBgColors = Map<int, Color>.from(textBgColors);
      final oldBgDesigns = Map<int, String>.from(textBgDesigns);
      final oldBgOpacities = Map<int, double>.from(textBgOpacities);
      final oldBgPaddings = Map<int, double>.from(textBgPaddings);
      final oldBgEdges = Map<int, EdgeInsets>.from(textBgEdges);
      final oldBgRadii = Map<int, double>.from(textBgRadii);
      final oldBgBorders = Map<int, double>.from(textBgBorders);
      final oldBgShadows = Map<int, double>.from(textBgShadows);
      final oldBgGradients = Set<int>.from(textBgGradients);
      final oldDisabledBackgrounds = Set<int>.from(_disabledTextBackgrounds);
      final oldGlowColors = Map<int, Color>.from(textGlowColors);
      final oldShadowStrengths = Map<int, double>.from(textShadowStrengths);
      final oldGlowStrengths = Map<int, double>.from(textGlowStrengths);
      final oldAlignments = Map<int, String>.from(textAlignments);
      final oldSpacings = Map<int, double>.from(textLetterSpacings);
      final oldBoldIds = Set<int>.from(boldTextOverlayIds);
      final oldItalicIds = Set<int>.from(italicTextOverlayIds);
      final oldUnderlineIds = Set<int>.from(underlineTextOverlayIds);
      final oldStrikeIds = Set<int>.from(strikeTextOverlayIds);
      final oldOpacities = Map<int, double>.from(textOpacities);
      final oldLineHeights = Map<int, double>.from(textLineHeights);
      final oldOutlineWidths = Map<int, double>.from(textOutlineWidths);
      final oldOutlineColors = Map<int, Color>.from(textOutlineColors);
      final oldCurves = Map<int, double>.from(textCurves);
      final oldGradients = Set<int>.from(gradientTextOverlayIds);
      final oldCustomPaths = Map<int, String>.from(customFontPaths);
      final oldTextIds = Set<int>.from(textOverlayIds);
      final oldStickerIds = Set<int>.from(stickerOverlayIds);

      textPositions.clear();
      textScales.clear();
      textFonts.clear();
      textColors.clear();
      textBgColors.clear();
      textBgDesigns.clear();
      textBgOpacities.clear();
      textBgPaddings.clear();
      textBgEdges.clear();
      textBgRadii.clear();
      textBgBorders.clear();
      textBgShadows.clear();
      textBgGradients.clear();
      _disabledTextBackgrounds.clear();
      textGlowColors.clear();
      textGlowStrengths.clear();
      textShadowStrengths.clear();
      textAlignments.clear();
      textLetterSpacings.clear();
      boldTextOverlayIds.clear();
      italicTextOverlayIds.clear();
      underlineTextOverlayIds.clear();
      strikeTextOverlayIds.clear();
      textOpacities.clear();
      textLineHeights.clear();
      textOutlineWidths.clear();
      textOutlineColors.clear();
      textCurves.clear();
      gradientTextOverlayIds.clear();
      customFontPaths.clear();
      textOverlayIds.clear();
      stickerOverlayIds.clear();

      for (var i = 0; i < overlays.length; i++) {
        final sourceIndex = i < index ? i : i + 1;
        if (oldPositions[sourceIndex] case final position?) {
          textPositions[i] = position;
        } else if (i != sourceIndex) {
          // Keep the old implicit position when a surviving layer is reindexed.
          textPositions[i] = _defaultOverlayPosition(sourceIndex);
        }
        if (oldScales.containsKey(sourceIndex)) {
          textScales[i] = oldScales[sourceIndex]!;
        }
        if (oldFonts.containsKey(sourceIndex)) textFonts[i] = oldFonts[sourceIndex]!;
        if (oldColors.containsKey(sourceIndex)) textColors[i] = oldColors[sourceIndex]!;
        if (oldBgColors.containsKey(sourceIndex)) textBgColors[i] = oldBgColors[sourceIndex]!;
        if (oldBgDesigns[sourceIndex] case final design?) textBgDesigns[i] = design;
        if (oldBgOpacities.containsKey(sourceIndex)) textBgOpacities[i] = oldBgOpacities[sourceIndex]!;
        if (oldBgPaddings.containsKey(sourceIndex)) textBgPaddings[i] = oldBgPaddings[sourceIndex]!;
        if (oldBgEdges[sourceIndex] case final edges?) textBgEdges[i] = edges;
        if (oldBgRadii.containsKey(sourceIndex)) textBgRadii[i] = oldBgRadii[sourceIndex]!;
        if (oldBgBorders.containsKey(sourceIndex)) textBgBorders[i] = oldBgBorders[sourceIndex]!;
        if (oldBgShadows.containsKey(sourceIndex)) textBgShadows[i] = oldBgShadows[sourceIndex]!;
        if (oldBgGradients.contains(sourceIndex)) textBgGradients.add(i);
        if (oldDisabledBackgrounds.contains(sourceIndex)) {
          _disabledTextBackgrounds.add(i);
        }
        if (oldGlowColors.containsKey(sourceIndex)) {
          textGlowColors[i] = oldGlowColors[sourceIndex]!;
        }
        if (oldShadowStrengths.containsKey(sourceIndex)) {
          textShadowStrengths[i] = oldShadowStrengths[sourceIndex]!;
        }
        if (oldGlowStrengths.containsKey(sourceIndex)) {
          textGlowStrengths[i] = oldGlowStrengths[sourceIndex]!;
        }
        if (oldAlignments.containsKey(sourceIndex)) textAlignments[i] = oldAlignments[sourceIndex]!;
        if (oldSpacings.containsKey(sourceIndex)) textLetterSpacings[i] = oldSpacings[sourceIndex]!;
        if (oldBoldIds.contains(sourceIndex)) boldTextOverlayIds.add(i);
        if (oldItalicIds.contains(sourceIndex)) italicTextOverlayIds.add(i);
        if (oldUnderlineIds.contains(sourceIndex)) underlineTextOverlayIds.add(i);
        if (oldStrikeIds.contains(sourceIndex)) strikeTextOverlayIds.add(i);
        if (oldOpacities.containsKey(sourceIndex)) textOpacities[i] = oldOpacities[sourceIndex]!;
        if (oldLineHeights.containsKey(sourceIndex)) textLineHeights[i] = oldLineHeights[sourceIndex]!;
        if (oldOutlineWidths.containsKey(sourceIndex)) textOutlineWidths[i] = oldOutlineWidths[sourceIndex]!;
        if (oldOutlineColors.containsKey(sourceIndex)) textOutlineColors[i] = oldOutlineColors[sourceIndex]!;
        if (oldCurves.containsKey(sourceIndex)) textCurves[i] = oldCurves[sourceIndex]!;
        if (oldGradients.contains(sourceIndex)) gradientTextOverlayIds.add(i);
        if (oldCustomPaths.containsKey(sourceIndex)) customFontPaths[i] = oldCustomPaths[sourceIndex]!;
        if (oldTextIds.contains(sourceIndex)) textOverlayIds.add(i);
        if (oldStickerIds.contains(sourceIndex)) stickerOverlayIds.add(i);
      }

      if (selectedStickerIndex != null) {
        if (selectedStickerIndex == index) {
          selectedStickerIndex = null;
        } else if (selectedStickerIndex! > index) {
          selectedStickerIndex = selectedStickerIndex! - 1;
        }
      }
      if (selectedTextIndex != null) {
        if (selectedTextIndex == index) {
          selectedTextIndex = null;
        } else if (selectedTextIndex! > index) {
          selectedTextIndex = selectedTextIndex! - 1;
        }
      }
    });
  }

  void openBackgroundRemover() {
    if (busy || _cutoutEditing) return;
    setState(() {
      if (_mainRemoverSide != null) {
        _closeMainRemover();
        return;
      }
      final side = _selectedPhotoSideA ?? _selectedTemplatePhotoSideA ??
          (a != null || b == null);
      _clearCanvasSelection();
      showTextTools = false;
      _activeTextSection = TextToolSection.none;
      _editorOptions = null;
      _photoPanel = null;
      _setMainRemoverSide(side);
    });
  }

  void _setMainRemoverSide(bool sideA) {
    if (_mainRemoverSide != sideA) _mainRemoverSession++;
    _mainRemoverSide = sideA;
    _selectedPhotoSideA = selectedReadyMadeTemplate == null ? sideA : null;
    _selectedTemplatePhotoSideA = selectedReadyMadeTemplate != null ? sideA : null;
  }

  void _closeMainRemover() {
    _mainRemoverSession++;
    _mainRemoverSide = null;
    _clearCanvasSelection();
  }

  Future<void> _uploadMainRemoverPhoto(bool sideA) {
    final session = _mainRemoverSession;
    final template = selectedReadyMadeTemplate;
    return _pickPhoto(
      sideA,
      keepRemoverOpen: true,
      isCurrent: () =>
          session == _mainRemoverSession &&
          _mainRemoverSide == sideA &&
          selectedReadyMadeTemplate == template,
    );
  }

  void openTextTools() {
    setState(() {
      showTextTools = !showTextTools;
      if (!showTextTools) _clearCanvasSelection();
      _editorOptions = null;
      _activeTextSection = TextToolSection.none;
    });
  }

  void _selectTextSection(TextToolSection section) {
    setState(() {
      _activeTextSection =
          _activeTextSection == section ? TextToolSection.none : section;
    });
    if (_activeTextSection == TextToolSection.none) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final panelContext = _textSettingsKey.currentContext;
      if (!mounted ||
          !showTextTools ||
          _activeTextSection != section ||
          panelContext == null) {
        return;
      }
      final panel = panelContext.findRenderObject() as RenderBox?;
      final position = Scrollable.maybeOf(panelContext)?.position;
      final viewport = RenderAbstractViewport.maybeOf(panel);
      if (panel == null ||
          !panel.hasSize ||
          position == null ||
          viewport == null ||
          !position.hasContentDimensions) {
        return;
      }

      // Reveal the first controls while leaving as much poster visible as possible.
      final top = viewport.getOffsetToReveal(panel, 0).offset;
      final visibleControls = panel.size.height
          .clamp(0.0, position.viewportDimension.clamp(0.0, 150.0));
      final destination = (top + visibleControls - position.viewportDimension)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (destination > position.pixels) {
        unawaited(position.animateTo(
          destination,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ));
      }
    });
  }

  void openStickerTools() => _toggleEditorOptions(_EditorOptions.stickers);

  void openTagraStickerGallery() {
    if (_editorOptions == _EditorOptions.tagraStickers) {
      _closeEditorOptions();
      return;
    }
    setState(() {
      final previousTagraIndex = selectedTagraStickerIndex;
      _clearCanvasSelection();
      _editorOptions = _EditorOptions.tagraStickers;

      // Keep the current Tagra sticker active while browsing alternative designs.
      // If none is selected, target the most recently added sticker instead.
      if (tagraStickerOverlays.isEmpty) {
        _selectCanvasObject();
      } else {
        final targetIndex = previousTagraIndex != null &&
                previousTagraIndex >= 0 &&
                previousTagraIndex < tagraStickerOverlays.length
            ? previousTagraIndex
            : tagraStickerOverlays.length - 1;
        _selectCanvasObject(tagraIndex: targetIndex);
      }
    });
  }

  void addTagraStickerOverlay(String asset) {
    setState(() {
      // Replace only the active sticker so the opposite side's sticker remains.
      final selectedIndex = selectedTagraStickerIndex;
      final replacement = _TagraStickerOverlay(asset: asset);

      if (selectedIndex != null &&
          selectedIndex >= 0 &&
          selectedIndex < tagraStickerOverlays.length) {
        final previous = tagraStickerOverlays[selectedIndex];
        replacement
          ..position = previous.position
          ..scale = previous.scale;
        tagraStickerOverlays[selectedIndex] = replacement;
        _clearCanvasSelection();
        _selectCanvasObject(tagraIndex: selectedIndex);
      } else {
        tagraStickerOverlays.add(replacement);
        _clearCanvasSelection();
        _selectCanvasObject(tagraIndex: tagraStickerOverlays.length - 1);
      }
    });
  }

  void deleteSelectedTagraSticker() {
    final index = selectedTagraStickerIndex;
    if (index == null ||
        index < 0 ||
        index >= tagraStickerOverlays.length) {
      return;
    }

    setState(() {
      tagraStickerOverlays.removeAt(index);
      _selectCanvasObject();
    });
  }

  Widget _buildTagraDeleteHandle() {
    final index = selectedTagraStickerIndex;
    if (index == null || index < 0 || index >= tagraStickerOverlays.length) {
      return const SizedBox.shrink();
    }
    final sticker = tagraStickerOverlays[index];
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvas = Offset.zero & constraints.biggest;
        final side = 140 * sticker.scale;
        final visible = (sticker.position & Size.square(side)).intersect(canvas);
        const targetSize = 44.0;
        if (visible.isEmpty ||
            canvas.width < targetSize ||
            canvas.height < targetSize) {
          return const SizedBox.shrink();
        }

        // Scale the art, not the touch target. Keep the control on the canvas
        // even when the selected sticker extends past one of its edges.
        final x = (visible.right - targetSize).clamp(
          0.0,
          canvas.width - targetSize,
        ).toDouble();
        final y = visible.top.clamp(0.0, canvas.height - targetSize).toDouble();
        return Stack(
          children: [
            Positioned(
              left: x,
              top: y,
              width: targetSize,
              height: targetSize,
              child: IconButton(
                key: const ValueKey('delete-tagra-sticker'),
                onPressed: deleteSelectedTagraSticker,
                tooltip: AppLanguage.tr('Delete Tagra sticker'),
                padding: EdgeInsets.zero,
                icon: const SizedBox.square(
                  dimension: 26,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.delete, color: Colors.white, size: 17),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void openLetterStyleGallery(bool sideA) {
    if (_cutoutEditing) return;
    final options = sideA ? _EditorOptions.aStyle : _EditorOptions.bStyle;
    if (_editorOptions == options) {
      _closeEditorOptions();
      return;
    }
    setState(() {
      _clearCanvasSelection();
      _photoPanel = null;
      _editorOptions = options;
      final index = letterOverlays.lastIndexWhere((item) => item.sideA == sideA);
      if (index >= 0) _selectCanvasObject(letterIndex: index);
    });
  }

  void addLetterStyleOverlay(String asset, bool sideA) {
    setState(() {
      final matchingIndices = <int>[];

      for (var i = 0; i < letterOverlays.length; i++) {
        if (letterOverlays[i].sideA == sideA) {
          matchingIndices.add(i);
        }
      }

      late final int index;

      if (matchingIndices.isNotEmpty) {
        index = matchingIndices.first;
        final old = letterOverlays[index];

        final replacement = _LetterStyleOverlay(
          asset: asset,
          sideA: sideA,
        )
          ..position = old.position
          ..scale = old.scale;

        letterOverlays[index] = replacement;

        for (final duplicateIndex
            in matchingIndices.skip(1).toList().reversed) {
          letterOverlays.removeAt(duplicateIndex);
        }
      } else {
        letterOverlays.add(
          _LetterStyleOverlay(asset: asset, sideA: sideA),
        );
        index = letterOverlays.length - 1;
      }

      _clearCanvasSelection();
      _selectCanvasObject(letterIndex: index);
    });
  }

  void deleteSelectedLetterOverlay() {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length) return;
    setState(() {
      letterOverlays.removeAt(index);
      _selectCanvasObject();
    });
  }

  bool get _hasSelectedAStyle {
    final index = selectedLetterOverlayIndex;
    return index != null &&
        index >= 0 &&
        index < letterOverlays.length &&
        letterOverlays[index].sideA;
  }

  void _setSelectedAStyleScale(double nextScale) {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length) return;
    final item = letterOverlays[index];
    if (!item.sideA) return;

    final clampedScale = nextScale.clamp(0.2, 5.0).toDouble();
    if ((clampedScale - item.scale).abs() < 0.0001) return;

    setState(() {
      // Keep the visual centre fixed while the top-left anchored Transform scales.
      final sizeDelta = 110.0 * (item.scale - clampedScale) / 2;
      item.position += Offset(sizeDelta, sizeDelta);
      item.scale = clampedScale;
    });
  }

  void _moveSelectedAStyle(Offset delta) {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length) return;
    final item = letterOverlays[index];
    if (!item.sideA) return;
    setState(() => item.position += delta);
  }

  Widget _buildCompactLetterStylePanel(bool sideA) {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length ||
        letterOverlays[index].sideA != sideA) {
      return const SizedBox.shrink();
    }
    final item = letterOverlays[index];
    final accent = sideA ? gold : const Color(0xFFD6B5FF);
    void setScale(double value) {
      if (sideA) { _setSelectedAStyleScale(value); }
      else { _setSelectedBStyleScale(value); }
    }
    void move(Offset delta) {
      if (sideA) { _moveSelectedAStyle(delta); }
      else { _moveSelectedBStyle(delta); }
    }
    Widget button(IconData icon, String tooltip, VoidCallback action,
        {bool danger = false}) {
      return SizedBox(
        width: 42, height: 42,
        child: Tooltip(
          message: AppLanguage.tr(tooltip),
          child: Material(
            color: danger ? const Color(0xFFCF393B) : const Color(0xFF263047),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: action,
              child: Icon(icon, size: 21,
                  color: danger ? Colors.white : accent),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Center(
        child: Container(
          width: (MediaQuery.sizeOf(context).width - 28)
              .clamp(240.0, 370.0).toDouble(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF141D2D),
            border: Border.all(color: accent.withValues(alpha: 0.8),
                width: 1.3),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(color: Color(0x50000000), blurRadius: 12,
                  offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 35,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(AppLanguage.tr(sideA ? 'A STYLE' : 'B STYLE'),
                        textDirection: AppLanguage.direction,
                        style: TextStyle(color: accent, fontSize: 11,
                            fontWeight: FontWeight.w800, letterSpacing: 1)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(AppLanguage.tr('Drag • Pinch • Adjust'), maxLines: 1,
                          textDirection: AppLanguage.direction,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10, color: Colors.white60)),
                    ),
                    SizedBox(
                      width: 36, height: 34,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: AppLanguage.tr('Deselect style'),
                        onPressed: () => setState(_clearCanvasSelection),
                        icon: const Icon(Icons.close_rounded,
                            size: 19, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 41,
                child: Row(
                  children: [
                    button(Icons.remove_rounded, 'Zoom out',
                        () => setScale(item.scale - 0.1)),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          inactiveTrackColor: const Color(0xFF364054),
                          thumbColor: Colors.white,
                          trackHeight: 3,
                          overlayShape: SliderComponentShape.noOverlay,
                        ),
                        child: Slider(
                          min: 0.2, max: 5.0,
                          value: item.scale.clamp(0.2, 5.0).toDouble(),
                          onChanged: setScale,
                        ),
                      ),
                    ),
                    button(Icons.add_rounded, 'Zoom in',
                        () => setScale(item.scale + 0.1)),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  button(Icons.keyboard_arrow_up_rounded, 'Move up',
                      () => move(const Offset(0, -8))),
                  button(Icons.keyboard_arrow_left_rounded, 'Move left',
                      () => move(const Offset(-8, 0))),
                  button(Icons.keyboard_arrow_down_rounded, 'Move down',
                      () => move(const Offset(0, 8))),
                  button(Icons.keyboard_arrow_right_rounded, 'Move right',
                      () => move(const Offset(8, 0))),
                  button(Icons.delete_outline_rounded, 'Delete style',
                      deleteSelectedLetterOverlay, danger: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAStyleControlPanel() => _buildCompactLetterStylePanel(true);

  bool get _hasSelectedBStyle {
    final index = selectedLetterOverlayIndex;
    return index != null &&
        index >= 0 &&
        index < letterOverlays.length &&
        !letterOverlays[index].sideA;
  }

  void _setSelectedBStyleScale(double nextScale) {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length) return;
    final item = letterOverlays[index];
    if (item.sideA) return;

    final clampedScale = nextScale.clamp(0.2, 5.0).toDouble();
    if ((clampedScale - item.scale).abs() < 0.0001) return;

    setState(() {
      // Keep the visual centre fixed while the top-left anchored Transform scales.
      final sizeDelta = 110.0 * (item.scale - clampedScale) / 2;
      item.position += Offset(sizeDelta, sizeDelta);
      item.scale = clampedScale;
    });
  }

  void _moveSelectedBStyle(Offset delta) {
    final index = selectedLetterOverlayIndex;
    if (index == null || index < 0 || index >= letterOverlays.length) return;
    final item = letterOverlays[index];
    if (item.sideA) return;
    setState(() => item.position += delta);
  }

  Widget _buildBStyleControlPanel() => _buildCompactLetterStylePanel(false);

  Widget letterStyleTool(String asset, String title, VoidCallback tap) {
    return Container(
      key: const {
        'Add Photo A', 'Add Photo B', 'Change Photo A', 'Change Photo B',
        'Ready-made Templates', 'Templates', 'Text', 'BG Remover',
        'A Side Label', 'B Side Label', '3D Backgrounds', 'Background',
        'Stickers', 'Voting Sticker', 'Emoji', 'Frame', 'Stylish Frames',
        'Canvas', 'VS Styles',
      }.contains(title) ? ValueKey('guide-tool-$title') : null,
      width: 94,
      height: 68,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: const Color(0xFF1B2638),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 35,
                width: 58,
                child: LetterArtwork(asset),
              ),
              const SizedBox(height: 3),
              Text(
                AppLanguage.tr(title),
                textDirection: AppLanguage.direction,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildPremiumTextPanel() {
    final active = _selectedTextForEditing;
    final revision = _textSelectionRevision;
    final section = _activeTextSection;

    bool isCurrent() =>
        mounted &&
        !isExportingPoster &&
        active != null &&
        _selectedTextForEditing == active &&
        _textSelectionRevision == revision &&
        _activeTextSection == section &&
        _editorOptions == null;

    void updateSelected(VoidCallback mutation) {
      if (active == null) {
        msg('پہلے ٹیکسٹ منتخب کریں');
        return;
      }
      if (!isCurrent()) return;
      _rememberTextEdit();
      setState(mutation);
    }

    return PremiumTextEditorPanel(
      section: _activeTextSection,
      onClose: () => _selectTextSection(_activeTextSection),
      onOpenGradient: () => _selectTextSection(TextToolSection.gradient),
      onOpenPresets: chooseTextPreset,
      selectedText: active == null ? null : overlays[active],
      styleActions: [
        TextPanelAction('Font', Icons.font_download_outlined, chooseTextFont),
        TextPanelAction(
          'Import TTF/OTF',
          Icons.upload_file,
          importSelectedTextFont,
        ),
        TextPanelAction('Zoom +', Icons.zoom_in, () => zoomSelectedText(1.2)),
        TextPanelAction('Zoom −', Icons.zoom_out, () => zoomSelectedText(0.8)),
        TextPanelAction('Bold', Icons.format_bold, toggleSelectedTextBold),
        TextPanelAction('Italic', Icons.format_italic, toggleTextItalic),
        TextPanelAction(
          'Underline',
          Icons.format_underline,
          toggleTextUnderline,
        ),
        TextPanelAction(
          'Strike',
          Icons.strikethrough_s,
          toggleTextStrikethrough,
        ),
        TextPanelAction('Presets', Icons.style_outlined, chooseTextPreset),
        TextPanelAction(
          'Reset Style',
          Icons.restart_alt,
          resetSelectedTextStyle,
        ),
      ],
      layoutActions: [
        TextPanelAction(
          'Alignment',
          Icons.format_align_center,
          cycleSelectedTextAlignment,
        ),
        TextPanelAction(
          'Line Height +',
          Icons.height,
          () => adjustTextLineHeight(0.1),
        ),
        TextPanelAction(
          'Line Height −',
          Icons.compress,
          () => adjustTextLineHeight(-0.1),
        ),
        TextPanelAction(
          'Letter Space +',
          Icons.space_bar,
          () => adjustSelectedTextSpacing(0.5),
        ),
        TextPanelAction(
          'Letter Space −',
          Icons.space_bar,
          () => adjustSelectedTextSpacing(-0.5),
        ),
        TextPanelAction(
          'Curve Up',
          Icons.keyboard_arrow_up,
          () => adjustSelectedTextCurve(0.2),
        ),
        TextPanelAction(
          'Curve Down',
          Icons.keyboard_arrow_down,
          () => adjustSelectedTextCurve(-0.2),
        ),
        TextPanelAction('Text case', Icons.text_format, _changeSelectedTextCase),
        TextPanelAction('Duplicate', Icons.copy, duplicateSelectedText),
      ],
      textColor: active == null
          ? Colors.white
          : (textColors[active] ?? Colors.white),
      onTextColor: (color) => updateSelected(() => textColors[active!] = color),
      onMoreColors: chooseTextColor,
      textOpacity: active == null ? 1 : (textOpacities[active] ?? 1),
      onOpacityStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onTextOpacity: (value) {
        if (active == null || !isCurrent()) return;
        setState(() => textOpacities[active] = value);
      },
      glowEnabled: active != null && (textGlowStrengths[active] ?? 0) > 0,
      onGlowToggle: () => updateSelected(() {
        textGlowStrengths[active!] = (textGlowStrengths[active] ?? 0) > 0
            ? 0
            : 100;
      }),
      glowStrength: active == null ? 0 : (textGlowStrengths[active] ?? 0),
      onGlowStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onGlowStrength: (value) {
        if (active == null || !isCurrent()) return;
        setState(() => textGlowStrengths[active] = value);
      },
      glowColor: active == null
          ? const Color(0xFFFF1744)
          : (textGlowColors[active] ?? const Color(0xFFFF1744)),
      onGlowColor: (color) => updateSelected(() {
        textGlowColors[active!] = color;
        if ((textGlowStrengths[active] ?? 0) <= 0) {
          textGlowStrengths[active] = 100;
        }
      }),
      shadowStrength: active == null ? 0 : (textShadowStrengths[active] ?? 0),
      onShadowToggle: () => updateSelected(() {
        if ((textShadowStrengths[active] ?? 0) > 0) {
          textShadowStrengths.remove(active);
        } else {
          textShadowStrengths[active!] = 0.75;
        }
      }),
      onShadowStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onShadowStrength: (value) {
        if (active == null || !isCurrent()) return;
        setState(() => textShadowStrengths[active] = value);
      },
      gradientEnabled:
          active != null && gradientTextOverlayIds.contains(active),
      onGradientToggle: toggleSelectedTextGradient,
      outlineWidth: active == null ? 0 : (textOutlineWidths[active] ?? 0),
      onOutlineToggle: () => updateSelected(() {
        if ((textOutlineWidths[active] ?? 0) > 0) {
          textOutlineWidths.remove(active);
        } else {
          textOutlineWidths[active!] = 1.5;
        }
      }),
      outlineColor: textOutlineColors[active] ?? Colors.black,
      onOutlineStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onOutlineWidth: (value) {
        if (active == null || !isCurrent()) return;
        setState(() => textOutlineWidths[active] = value);
      },
      onOutlineColor: (color) => updateSelected(() {
        textOutlineColors[active!] = color;
        if ((textOutlineWidths[active] ?? 0) == 0) {
          textOutlineWidths[active] = 1.5;
        }
      }),
      backgroundEnabled: _textBackgroundVisible(active),
      onBackgroundToggle: () =>
          updateSelected(() => _toggleTextBackground(active!)),
      backgroundColor: textBgColors[active] ?? const Color(0xFF0C1430),
      onBackgroundColor: (color) =>
          updateSelected(() => _recolorTextBackground(active!, color)),
      backgroundOpacity: active == null
          ? 0.85
          : (textBgOpacities[active] ?? 0.85),
      onBackgroundOpacityStart: () {
        if (isCurrent()) _rememberTextEdit();
      },
      onBackgroundOpacity: (value) {
        if (active == null || !isCurrent()) return;
        setState(() {
          _enableTextBackground(active);
          textBgOpacities[active] = value;
        });
      },
      onBackgroundSettings: editTextBackground,
    );
  }

  Widget tool(String icon, String title, VoidCallback tap) {
    final isGlowTool = title == 'Glow';
    final originalTap = tap;
    tap = () {
      if (_cutoutEditing) return;
      final previousOptions = _editorOptions;
      if (title != 'VS Styles' && isVsSelected && mounted) {
        setState(() => isVsSelected = false);
      }
      originalTap();
      if (previousOptions == _editorOptions) _closeEditorOptions();
    };
    return Container(
      width: 94,
      height: 68,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: isGlowTool
            ? const [
                BoxShadow(
                  color: Color(0x6600E5FF),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Material(
        color: isGlowTool ? const Color(0xFF063747) : const Color(0xFF1B2638),
        elevation: isGlowTool ? 8 : 0,
        shadowColor: const Color(0xFF00E5FF),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: isGlowTool
                  ? Border.all(
                      color: const Color(0xFF00E5FF),
                      width: 1.8,
                    )
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  icon,
                  textScaler: TextScaler.noScaling,
                  maxLines: 1,
                  style: TextStyle(
                    color: isGlowTool ? const Color(0xFF00E5FF) : mint,
                    fontSize: isGlowTool ? 24 : 21,
                    fontWeight: FontWeight.bold,
                    shadows: isGlowTool
                        ? const [
                            Shadow(
                              color: Color(0xFF00E5FF),
                              blurRadius: 12,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: Text(
                    AppLanguage.tr(title),
                    textDirection: AppLanguage.direction,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:
                          isGlowTool ? const Color(0xFF00E5FF) : Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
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

  // Text mode REPLACES the main toolbar at exactly the same bottom slot.
  // Keep the original toolbar height while fitting more Text actions on screen.
  Widget _textToolbarButton(
    IconData icon,
    String title,
    VoidCallback? tap, {
    TextToolSection? section,
    bool isBack = false,
    double width = 49,
    bool? active,
  }) {
    final selected = active ?? (section != null && _activeTextSection == section);
    final emphasized = selected || isBack;
    final label = AppLanguage.tr(title);
    final iconColor = tap == null ? Colors.white38 : (emphasized ? gold : Colors.white);
    final labelColor =
        tap == null ? Colors.white38 : (emphasized ? gold : Colors.white);
    return Container(
      key: const {'Zoom In', 'Backgrounds', 'Remove Background', 'Add Text'}
          .contains(title) ? ValueKey('guide-photo-$title') : null,
      width: isBack ? 48 : width,
      height: 68,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: emphasized
              ? const [Color(0xFF54411A), Color(0xFF171004)]
              : const [Color(0xFF182F4B), Color(0xFF041022)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: emphasized ? gold : const Color(0xFF39566D),
          width: emphasized ? 2 : 1,
        ),
        boxShadow: emphasized
            ? const [BoxShadow(color: Color(0x55FFD84D), blurRadius: 10)]
            : null,
      ),
      child: Semantics(
        selected: section != null || active != null ? selected : null,
        button: true,
        enabled: tap != null,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: tap == null
                  ? null
                  : () {
                      final previous = _editorOptions;
                      tap();
                      if (previous == _editorOptions) _closeEditorOptions();
                    },
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: iconColor, size: 23),
                    const SizedBox(height: 4),
                    Flexible(
                      child: Text(
                        label,
                        textDirection: AppLanguage.direction,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: labelColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundToolbar() => Row(
    key: const ValueKey('text-background-toolbar'),
    textDirection: TextDirection.ltr,
    children: [
      _textToolbarButton(
        Icons.reply_rounded, 'Back', _closeBackgroundDock, isBack: true,
      ),
      Expanded(
        child: SingleChildScrollView(
          key: const ValueKey('text-background-tool-scroll'),
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (tab, icon, label, width) in [
                (TextBackgroundTab.overview, Icons.format_color_fill, 'Text Backgrounds', 76.0),
                (TextBackgroundTab.advanced, Icons.auto_awesome, 'Advanced Backgrounds', 86.0),
                (TextBackgroundTab.gradient, Icons.gradient, 'Gradient', 60.0),
                (TextBackgroundTab.border, Icons.border_outer, 'Border', 55.0),
                (TextBackgroundTab.shadow, Icons.blur_on, 'Shadow Blur', 62.0),
                (TextBackgroundTab.opacity, Icons.opacity, 'Opacity', 58.0),
              ])
                _textToolbarButton(
                  icon, label, () => _openBackgroundDock(tab),
                  width: width, active: _backgroundTab == tab,
                ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _buildTextToolbar() => Row(
    key: const ValueKey('text-toolbar'),
    textDirection: TextDirection.ltr,
    children: [
      _textToolbarButton(Icons.reply_rounded, 'Back', openTextTools, isBack: true),
      Expanded(
        child: Directionality(
          textDirection: AppLanguage.direction,
          child: SingleChildScrollView(
            key: const ValueKey('text-tool-scroll'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _textToolbarButton(Icons.add, 'Add Text', addText),
                _textToolbarButton(Icons.edit, 'Edit Text', editSelectedText),
                _textToolbarButton(Icons.layers_outlined, 'Text Layers',
                    _selectTextLayer, width: 68),
                _textToolbarButton(Icons.event_note, 'Voting details',
                    _addVotingDetails, width: 76),
                _textToolbarButton(
                  Icons.palette_outlined,
                  'Color',
                  () => _selectTextSection(TextToolSection.color),
                  section: TextToolSection.color,
                ),
                _textToolbarButton(
                  Icons.color_lens_outlined,
                  'Color Palette',
                  chooseTextColor,
                ),
                _textToolbarButton(
                  Icons.text_fields,
                  'Style',
                  () => _selectTextSection(TextToolSection.style),
                  section: TextToolSection.style,
                ),
                _textToolbarButton(
                  Icons.font_download_outlined,
                  'Font',
                  chooseTextFont,
                ),
                _textToolbarButton(
                  Icons.auto_awesome,
                  'Glow',
                  () => _selectTextSection(TextToolSection.glow),
                  section: TextToolSection.glow,
                ),
                _textToolbarButton(
                  Icons.layers_outlined,
                  'Shadow',
                  () => _selectTextSection(TextToolSection.shadow),
                  section: TextToolSection.shadow,
                ),
                _textToolbarButton(
                  Icons.format_color_fill,
                  'Text Background',
                  () => _openBackgroundDock(TextBackgroundTab.overview),
                  section: TextToolSection.background,
                  width: 75,
                ),
                _textToolbarButton(
                  Icons.auto_awesome_mosaic_outlined,
                  'Premium Text Backgrounds',
                  () => _openBackgroundDock(TextBackgroundTab.advanced),
                  active: _activeTextSection == TextToolSection.background,
                  width: 86,
                ),
                _textToolbarButton(
                  Icons.border_outer,
                  'Outline',
                  () => _selectTextSection(TextToolSection.outline),
                  section: TextToolSection.outline,
                ),
                _textToolbarButton(
                  Icons.gradient,
                  'Gradient',
                  () => _selectTextSection(TextToolSection.gradient),
                  section: TextToolSection.gradient,
                ),
                _textToolbarButton(
                  Icons.dashboard_outlined,
                  'Layout',
                  () => _selectTextSection(TextToolSection.layout),
                  section: TextToolSection.layout,
                ),
                _textToolbarButton(
                  Icons.undo,
                  'Undo Text',
                  _textUndoHistory.isEmpty ? null : undoTextEdit,
                ),
                _textToolbarButton(
                  Icons.redo,
                  'Redo Text',
                  _textRedoHistory.isEmpty ? null : redoTextEdit,
                ),
                _textToolbarButton(
                  Icons.upload_file,
                  'Import TTF/OTF',
                  importSelectedTextFont,
                ),
                _textToolbarButton(Icons.format_bold, 'Bold', toggleSelectedTextBold,
                    active: boldTextOverlayIds.contains(_selectedTextForEditing)),
                _textToolbarButton(Icons.format_italic, 'Italic', toggleTextItalic,
                    active: italicTextOverlayIds.contains(_selectedTextForEditing)),
                _textToolbarButton(
                  Icons.format_underline,
                  'Underline',
                  toggleTextUnderline,
                  active: underlineTextOverlayIds.contains(_selectedTextForEditing),
                ),
                _textToolbarButton(
                  Icons.strikethrough_s,
                  'Strikethrough',
                  toggleTextStrikethrough,
                  active: strikeTextOverlayIds.contains(_selectedTextForEditing),
                ),
                _textToolbarButton(Icons.style, 'Text Presets', chooseTextPreset),
                _textToolbarButton(Icons.copy, 'Duplicate', duplicateSelectedText),
                _textToolbarButton(
                  Icons.format_align_center,
                  'Alignment',
                  cycleSelectedTextAlignment,
                ),
                _textToolbarButton(
                  Icons.keyboard_arrow_up,
                  'Curve Up',
                  () => adjustSelectedTextCurve(0.2),
                ),
                _textToolbarButton(
                  Icons.keyboard_arrow_down,
                  'Curve Down',
                  () => adjustSelectedTextCurve(-0.2),
                ),
                _textToolbarButton(
                  Icons.zoom_in,
                  'Zoom +',
                  () => zoomSelectedText(1.2),
                ),
                _textToolbarButton(
                  Icons.zoom_out,
                  'Zoom −',
                  () => zoomSelectedText(0.8),
                ),
                _textToolbarButton(
                  Icons.space_bar,
                  'Letter Space +',
                  () => adjustSelectedTextSpacing(0.5),
                ),
                _textToolbarButton(
                  Icons.space_bar,
                  'Letter Space −',
                  () => adjustSelectedTextSpacing(-0.5),
                ),
                _textToolbarButton(
                  Icons.height,
                  'Line Height +',
                  () => adjustTextLineHeight(0.1),
                ),
                _textToolbarButton(
                  Icons.compress,
                  'Line Height −',
                  () => adjustTextLineHeight(-0.1),
                ),
                _textToolbarButton(
                  Icons.opacity,
                  'Opacity +',
                  () => adjustTextOpacity(0.1),
                ),
                _textToolbarButton(
                  Icons.opacity,
                  'Opacity −',
                  () => adjustTextOpacity(-0.1),
                ),
                _textToolbarButton(
                  Icons.add,
                  'Outline +',
                  () => adjustSelectedTextOutline(0.5),
                ),
                _textToolbarButton(
                  Icons.remove,
                  'Outline −',
                  () => adjustSelectedTextOutline(-0.5),
                ),
                _textToolbarButton(
                  Icons.palette,
                  'Outline Color',
                  cycleTextOutlineColor,
                ),
                _textToolbarButton(
                  Icons.restart_alt,
                  'Reset Style',
                  resetSelectedTextStyle,
                ),
                _textToolbarButton(
                  Icons.content_cut,
                  'BG Remover',
                  openBackgroundRemover,
                ),
                _textToolbarButton(
                  Icons.delete_outline,
                  'Delete Text',
                  deleteSelectedText,
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  _PhotoPanel? _photoPanel;
  bool get _cutoutEditing => _brushKey.currentState?.editing == true;

  bool? _mainRemoverSide;
  int _mainRemoverSession = 0;
  GlobalKey<BackgroundRemoverPageState> _brushKey = GlobalKey();
  String? _brushIdentity;

  final _photoBackgrounds = <bool, String>{};
  final _inlineOriginalPhotos = <bool, File>{};

  static const _photoPalettes = <String, List<Color>>{
    'Navy': [Color(0xFF102342), Color(0xFF102342)],
    'Mint': [Color(0xFF167C72), Color(0xFF167C72)],
    'Sunset': [Color(0xFF742492), Color(0xFFF6A333)],
    'Ocean': [Color(0xFF062A69), Color(0xFF29B8C4)],
    'Pearl': [Color(0xFF293445), Color(0xFF1B2534)],
    'Black': [Color(0xFF202B3B), Color(0xFF151D2A)],
  };

  Offset get _defaultVsOffset {
    final viewportWidth = MediaQuery.maybeOf(context)?.size.width ?? 360.0;
    final canvasWidth =
        (viewportWidth - 38).clamp(220.0, 1200.0).toDouble();
    return Offset(0, canvasWidth / (4 / 3) * 0.16);
  }

  double get _votingStickerSize {
    final viewportWidth = MediaQuery.maybeOf(context)?.size.width ?? 360.0;
    return (viewportWidth * 0.12).clamp(44.0, 86.0).toDouble();
  }

  double get _votingStickerInset {
    // Anchor both default voting badges to the poster's outer top corners.
    // This keeps them on the gold frame instead of floating over the photos.
    return 0.0;
  }

  bool? get _photoToolsSide =>
      _mainRemoverSide == null && selectedReadyMadeTemplate == null && !showTextTools
      ? _selectedPhotoSideA
      : null;

  bool? get _templatePhotoBackgroundSide =>
      _mainRemoverSide == null &&
      selectedReadyMadeTemplate != null &&
      _photoPanel == _PhotoPanel.backgrounds
          ? _selectedTemplatePhotoSideA
          : null;

  void _openTemplatePhotoBackgrounds(bool sideA) {
    if (busy || selectedReadyMadeTemplate == null) return;
    if ((sideA ? a : b) == null) {
      msg('Upload Your Picture first');
      return;
    }
    setState(() {
      _editorOptions = null;
      _selectCanvasObject(templatePhotoSideA: sideA);
      _photoPanel = _PhotoPanel.backgrounds;
    });
  }

  void _closePhotoTools() {
    if (_cutoutEditing) return;
    setState(() {
      _photoPanel = null;
      _clearCanvasSelection();
    });
  }

  void _scheduleAutoFaceCentering(bool sideA, File source) {
    final template = selectedReadyMadeTemplate;
    final pickRevision = _photoPickRevisions[sideA];
    final adjustmentRevision = _faceAdjustmentRevisions[sideA];
    final elapsed = Stopwatch()..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || selectedReadyMadeTemplate != template ||
          (sideA ? a : b)?.path != source.path ||
          _photoPickRevisions[sideA] != pickRevision ||
          _faceAdjustmentRevisions[sideA] != adjustmentRevision) return;
      final remaining = _autoFaceBudget - elapsed.elapsed;
      if (remaining <= Duration.zero) return;
      unawaited(_centerPhotoFace(sideA, automatic: true, timeBudget: remaining));
    });
  }

  Future<void> _centerPhotoFace(
    bool sideA, {
    bool automatic = false,
    Duration timeBudget = const Duration(seconds: 4),
  }) async {
    if (!_faceCenteringSupported || _centeringFace || busy ||
        _cutoutEditing || _mainRemoverSide != null ||
        _photoPanel == _PhotoPanel.remover || isExportingPoster ||
        _isRestoringProject || _isRestartingProject || _installingUpdate) return;
    final source = sideA ? a : b;
    if (source == null) {
      if (!automatic) msg('Upload Your Picture first');
      return;
    }
    final template = selectedReadyMadeTemplate;
    final pickRevision = _photoPickRevisions[sideA];
    final adjustmentRevision = _faceAdjustmentRevisions[sideA];
    // Only search the actual poster, never a gallery preview. A and B may
    // contain the same file, so identify the aperture by side, not file path.
    TemplatePhotoViewportState? viewport;
    void findViewport(Element element) {
      if (viewport != null) return;
      if (element is StatefulElement &&
          element.state is TemplatePhotoViewportState &&
          (element.widget as TemplatePhotoViewport).faceCenteringSide == sideA) {
        viewport = element.state as TemplatePhotoViewportState;
        return;
      }
      element.visitChildren(findViewport);
    }
    _posterCaptureKey.currentContext?.visitChildElements(findViewport);
    if (viewport == null) {
      if (!automatic) msg('Face centering unavailable. Adjust the photo manually.');
      return;
    }
    bool canApply() => mounted && !busy && !_cutoutEditing &&
        !isExportingPoster && !_isRestoringProject && !_isRestartingProject &&
        !_installingUpdate && (automatic || !_androidGalleryOpen) &&
        _photoPickRevisions[sideA] == pickRevision &&
        _faceAdjustmentRevisions[sideA] == adjustmentRevision &&
        _mainRemoverSide == null && _photoPanel != _PhotoPanel.remover &&
        selectedReadyMadeTemplate == template &&
        (sideA ? a : b)?.path == source.path &&
        (template != null
            ? (!automatic || _selectedTemplatePhotoSideA == sideA)
            : _selectedPhotoSideA == sideA);
    if (!automatic) super.setState(() => _centeringFace = true);
    try {
      final result = await viewport!.centerFace(
        widget.faceDetector ?? const AndroidFaceCenteringDetector(),
        canApply: canApply,
        timeBudget: timeBudget,
      );
      // Automatic centering is opportunistic: no spinner, toast, or delay.
      if (!mounted || automatic) return;
      switch (result) {
        case FaceCenteringResult.centered:
          msg('Face centered');
          break;
        case FaceCenteringResult.noFace:
          msg('No face detected. Adjust the photo manually.');
          break;
        case FaceCenteringResult.unavailable:
          msg('Face centering unavailable. Adjust the photo manually.');
          break;
        case FaceCenteringResult.canceled:
          break;
      }
    } finally {
      if (mounted && !automatic) super.setState(() => _centeringFace = false);
    }
  }

  void _fitWholePhoto(bool sideA) {
    _faceAdjustmentRevisions.update(sideA, (v) => v + 1, ifAbsent: () => 1);
    setState(() {
      _photoScales[sideA] = 1.0;
      _photoOffsets[sideA] = Offset.zero;
      _photoStartScales[sideA] = 1.0;
      _templatePhotoScales[sideA] = 1.0;
      _templatePhotoOffsets[sideA] = Offset.zero;
    });
  }

  void _zoomPhoto(bool sideA, double factor) {
    _faceAdjustmentRevisions.update(sideA, (v) => v + 1, ifAbsent: () => 1);
    final current = _photoScales[sideA] ?? 1;
    setState(() {
      _photoScales[sideA] = (current * factor).clamp(0.5, 5.0).toDouble();
    });
  }

  Widget _buildPhotoToolbar(bool sideA) {
    final scale = _photoScales[sideA] ?? 1;
    void toggle(_PhotoPanel panel) => setState(() {
      _photoPanel = _photoPanel == panel ? null : panel;
    });
    return Row(
      key: const ValueKey('photo-toolbar'),
      textDirection: TextDirection.ltr,
      children: [
        _textToolbarButton(
          Icons.arrow_back,
          'Back',
          _closePhotoTools,
          isBack: true,
        ),
        Expanded(
          child: Directionality(
            textDirection: AppLanguage.direction,
            child: SingleChildScrollView(
              key: const ValueKey('photo-tool-scroll'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _textToolbarButton(
                    Icons.image_outlined,
                    'Replace Photo',
                    busy ? null : () => pick(sideA),
                    width: 68,
                  ),
                  _textToolbarButton(
                    Icons.zoom_in,
                    'Zoom In',
                    scale >= 5 ? null : () => _zoomPhoto(sideA, 1.1),
                    width: 58,
                  ),
                  _textToolbarButton(
                    Icons.zoom_out,
                    'Zoom Out',
                    scale <= 0.5 ? null : () => _zoomPhoto(sideA, 1 / 1.1),
                    width: 58,
                  ),
                  _textToolbarButton(
                    Icons.fit_screen,
                    'Fit Photo',
                    () => _fitWholePhoto(sideA),
                    width: 64,
                  ),
                  if (_faceCenteringSupported)
                    _textToolbarButton(
                      Icons.face_retouching_natural,
                      _centeringFace ? 'Centering face…' : 'Center Face',
                      _centeringFace ? null : () => unawaited(_centerPhotoFace(sideA)),
                      width: 86,
                    ),
                  _textToolbarButton(
                    Icons.content_cut,
                    'Remove Background',
                    () => toggle(_PhotoPanel.remover),
                    width: 80,
                    active: _photoPanel == _PhotoPanel.remover,
                  ),
                  _textToolbarButton(
                    Icons.layers_outlined,
                    'Backgrounds',
                    () => toggle(_PhotoPanel.backgrounds),
                    width: 72,
                    active: _photoPanel == _PhotoPanel.backgrounds,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Transient brush frames are not project edits. Only the committed cutout
  // schedules persistence, avoiding an autosave timer for every preview frame.
  void _refreshCutoutPreview() {
    if (mounted) super.setState(() {});
  }

  Widget _buildPhotoPanel(bool sideA, {bool mainRemover = false}) {
    final source = sideA ? a : b;
    if (source == null && !mainRemover) return const SizedBox.shrink();
    if (mainRemover || _photoPanel == _PhotoPanel.remover) {
      final session = _mainRemoverSession;
      bool stillActive() => mounted && (mainRemover
          ? _mainRemoverSide == sideA && _mainRemoverSession == session
          : _photoToolsSide == sideA && _photoPanel == _PhotoPanel.remover) &&
          (sideA ? a : b)?.path == source?.path;
      final identity = '$mainRemover-$sideA-$session-${_photoSourceRevisions[sideA] ?? 0}';
      if (identity != _brushIdentity) {
        _brushKey = GlobalKey();
        _brushIdentity = identity;
      }
      return BackgroundRemoverPage(
        key: _brushKey,
        onCanvasChanged: _refreshCutoutPreview,
        onCutoutWrite: (path, writing) {
          if (writing) {
            _inFlightProjectFiles.add(path);
          } else {
            _inFlightProjectFiles.remove(path);
          }
        },
        onSelectSide: mainRemover ? (side) => setState(() => _setMainRemoverSide(side)) : null,
        onUpload: mainRemover ? () => _uploadMainRemoverPhoto(sideA) : null,
        initialOriginal: _inlineOriginalPhotos[sideA],
        initialPhotoA: sideA ? source : null,
        initialPhotoB: sideA ? null : source,
        initialSideA: sideA,
        onClose: () => setState(() {
          if (mainRemover) { _closeMainRemover(); } else { _photoPanel = null; }
        }),
        onApply: (target, cutout) async {
          if (source == null || target != sideA || !stillActive()) {
            throw StateError('The selected photo changed.');
          }
          if (!_inlineOriginalPhotos.containsKey(sideA)) {
            final dir = await _projectDirectory();
            if (!stillActive()) throw StateError('The selected photo changed.');
            // Gallery imports already have immutable project paths.
            if (source.parent.path == dir.path) {
              _inlineOriginalPhotos[sideA] = source;
            } else {
              final path = '${dir.path}/inline_original_${sideA ? 'a' : 'b'}_'
                  '${DateTime.now().microsecondsSinceEpoch}.img';
              _inFlightProjectFiles.add(path);
              try {
                final original = await source.copy(path);
                if (!stillActive()) throw StateError('The selected photo changed.');
                _inlineOriginalPhotos[sideA] = original;
              } catch (_) {
                final partial = projectFile(path);
                if (await partial.exists()) await partial.delete();
                rethrow;
              } finally {
                _inFlightProjectFiles.remove(path);
              }
            }
          }
          _pendingProjectFiles.add(source.path);
          _pendingProjectFiles.add(cutout.path);
          unawaited(projectImageProvider(source).evict());
          setState(() {
            if (sideA) {
              a = cutout;
            } else {
              b = cutout;
            }
          });
        },
      );
    }
    if (source == null) return const SizedBox.shrink();
    return PhotoBackgroundSettings(
      sideA: sideA,
      key: ValueKey('photo-background-${source.path}-$sideA'),
      file: source,
      title: AppLanguage.tr('Backgrounds — ${sideA ? "A" : "B"} Side'),
      palettes: _photoPalettes,
      selected: _photoBackgrounds[sideA],
      onClose: () => setState(() => _photoPanel = null),
      onSelected: (preset) => setState(() {
        if (preset == null) {
          _photoBackgrounds.remove(sideA);
        } else {
          _photoBackgrounds[sideA] = preset;
        }
      }),
    );
  }

  final Map<bool, double> _photoScales = {true: 1.0, false: 1.0};
  final Map<bool, Offset> _photoOffsets = {true: Offset.zero, false: Offset.zero};
  final Map<bool, double> _photoStartScales = {true: 1.0, false: 1.0};

  // Independent zoom and pan for Ready-made template photos.
  final Map<bool, double> _templatePhotoScales = {true: 1.0, false: 1.0};
  final Map<bool, Offset> _templatePhotoOffsets = {
    true: Offset.zero,
    false: Offset.zero,
  };

  // Exactly one canvas object is active at a time. This prevents overlapping
  // GestureDetectors from leaving multiple objects selected or moving together.
  bool? _selectedPhotoSideA;
  bool? _selectedTemplatePhotoSideA;

  // While a text layer is selected, do not send gestures to the photo below.
  bool get _textOwnsCanvasGestures =>
      !isExportingPoster &&
      selectedTextIndex != null &&
      textOverlayIds.contains(selectedTextIndex);

  void _selectCanvasObject({
    int? tagraIndex,
    int? letterIndex,
    int? textIndex,
    int? stickerIndex,
    bool isVs = false,
    bool? photoSideA,
    bool? templatePhotoSideA,
  }) {
    // Selected text is the editing target until another text is tapped or deleted.
    if (_cutoutEditing || (_textOwnsCanvasGestures && textIndex == null)) return;
    if (_mainRemoverSide != null) {
      final target = photoSideA ?? templatePhotoSideA;
      if (target != null) {
        _setMainRemoverSide(target);
        return;
      }
      _closeMainRemover();
    }
    // Centralized exclusive selection: passing one target clears every other
    // movable object's selection. Label asset paths are content, not selection.
    selectedTagraStickerIndex = tagraIndex;
    selectedLetterOverlayIndex = letterIndex;
    if (selectedTextIndex != textIndex) _textSelectionRevision++;
    selectedTextIndex = textIndex;
    selectedStickerIndex = stickerIndex;
    isVsSelected = isVs;
    if (_selectedPhotoSideA != photoSideA) _photoPanel = null;
    if (photoSideA != null && selectedReadyMadeTemplate == null) {
      showTextTools = false;
      _activeTextSection = TextToolSection.none;
      _editorOptions = null;
    }
    _selectedPhotoSideA = photoSideA;
    _selectedTemplatePhotoSideA = templatePhotoSideA;

    // Close stale label-delete handles when the user selects another object.
    showASideLabelDelete = false;
    showBSideLabelDelete = false;
  }

  Future<void> editSideLabelText(bool sideA) async {
    // TextFormField owns and disposes its internal controller when the dialog
    // route is actually unmounted. Disposing a caller-owned controller as soon
    // as showDialog returns breaks the route's reverse animation.
    var editedName = sideA ? aSideLabelText : bSideLabelText;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr(sideA ? 'Edit A Side Name' : 'Edit B Side Name')),
        content: StatefulBuilder(
          builder: (context, setDialogState) => TextFormField(
            initialValue: editedName,
            autofocus: true,
            maxLength: 28,
            textDirection: RegExp(r'[\u0600-\u06FF]').hasMatch(editedName)
                ? TextDirection.rtl
                : TextDirection.ltr,
            textAlign: RegExp(r'[\u0600-\u06FF]').hasMatch(editedName)
                ? TextAlign.right
                : TextAlign.left,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: AppLanguage.tr(
                sideA ? 'Enter A Side name' : 'Enter B Side name',
              ),
              hintText: AppLanguage.tr(
                sideA ? 'Type A Side name' : 'Type B Side name',
              ),
            ),
            onChanged: (value) {
              editedName = value;
              setDialogState(() {});
            },
            onFieldSubmitted: (value) =>
                Navigator.pop(dialogContext, value.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLanguage.tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, editedName.trim()),
            child: Text(AppLanguage.tr('Save')),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() {
        if (sideA) {
          aSideLabelText = result;
          _templateANameEdited = true;
        } else {
          bSideLabelText = result;
          _templateBNameEdited = true;
        }
      });
    }
  }

  // Bottom name plates must win taps over letter/sticker artwork with
  // transparent PNG padding. Their visible strip is a reserved edit target.
  Widget _sideLabelHitArea(bool sideA) {
    final hasLabel =
        sideA ? selectedASideLabel != null : selectedBSideLabel != null;
    final showDelete =
        sideA ? showASideLabelDelete : showBSideLabelDelete;
    return SizedBox(
      height: hasLabel ? 42 : 32,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            key: ValueKey<String>(
              sideA ? 'a-side-label-hit-target' : 'b-side-label-hit-target',
            ),
            behavior: HitTestBehavior.opaque,
            onTap: () => editSideLabelText(sideA),
            onDoubleTap: () {
              if (!hasLabel) return;
              setState(() {
                if (sideA) {
                  showASideLabelDelete = true;
                } else {
                  showBSideLabelDelete = true;
                }
              });
            },
            child: const SizedBox.expand(),
          ),
          if (hasLabel && showDelete)
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                key: ValueKey<String>(
                  sideA ? 'delete-a-side-label' : 'delete-b-side-label',
                ),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() {
                  if (sideA) {
                    selectedASideLabel = null;
                    showASideLabelDelete = false;
                  } else {
                    selectedBSideLabel = null;
                    showBSideLabelDelete = false;
                  }
                }),
                icon: const Icon(
                  Icons.delete,
                  color: Colors.white,
                  size: 20,
                ),
                style: IconButton.styleFrom(backgroundColor: Colors.red),
              ),
            ),
        ],
      ),
    );
  }

  PhotoViewportImageBuilder? _cutoutImageBuilder(bool sideA) {
    final activeSide = _mainRemoverSide ??
        (_photoPanel == _PhotoPanel.remover ? _photoToolsSide : null);
    final brush = activeSide == sideA ? _brushKey.currentState : null;
    if (brush == null || !brush.manualBrush || isExportingPoster) return null;
    return (image, viewport) => Builder(builder: (context) {
      void stroke(Offset position, bool start) {
        final box = context.findRenderObject()! as RenderBox;
        final zoom = (box.localToGlobal(const Offset(1, 0)) -
                box.localToGlobal(Offset.zero)).distance;
        brush.canvasStroke(position, viewport, start: start, zoom: zoom);
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (event) => stroke(event.localPosition, true),
        onPanUpdate: (event) => stroke(event.localPosition, false),
        onPanEnd: (_) => brush.finishCanvasStroke(),
        onPanCancel: brush.finishCanvasStroke,
        onTapUp: (event) {
          stroke(event.localPosition, true);
          unawaited(brush.finishCanvasStroke());
        },
        child: ListenableBuilder(
          listenable: brush.livePreview,
          builder: (_, __) {
            final live = brush.livePixels;
            return live == null ? image : Image.memory(
              live,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            );
          },
        ),
      );
    });
  }

  Widget photoSlot(bool sideA) {
    final file = sideA ? a : b;
    final label = sideA ? selectedASideLabel : selectedBSideLabel;
    // The VS emblem is a separate overlay, not part of either photo frame.
    // Fit the entire portrait into the available width on both sides.
    const photoPadding = 4.0;
    final nameStripHeight = label == null ? 32.0 : 42.0;
    final labelText = sideA ? aSideLabelText : bSideLabelText;
    final selected = file != null &&
        !isExportingPoster &&
        _selectedPhotoSideA == sideA;
    final isUrduLabelText = RegExp(r'[\u0600-\u06FF]').hasMatch(labelText);
    return GestureDetector(
      onTap: () {
        if (file == null) {
          pick(sideA);
          return;
        }
        if (!_textOwnsCanvasGestures) {
          setState(() => _selectCanvasObject(photoSideA: sideA));
        }
      },
      child: Container(
        key: ValueKey('photo-frame-${sideA ? "A" : "B"}'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF18202B),
          border: Border.all(color: gold, width: 3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(fit: StackFit.expand, children: [
          if (_photoBackgrounds[sideA] case final preset?)
            if (PhotoScene.byId[preset] case final scene?)
              PhotoSceneArt(scene, sideA: sideA)
            else DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: _photoPalettes[preset]!),
              ),
            ),
          if (file != null)
            TemplatePhotoViewport(
              key: ValueKey('editor-photo-viewport-${sideA ? "A" : "B"}'),
              faceCenteringSide: sideA,
              fullBleed: false,
              coverInsetArea: _readyTemplateOptions.any((option) =>
                  option.frame.isNotEmpty && option.frame == selectedStylishFrame),
              file: file,
              scale: _photoScales[sideA] ?? 1.0,
              offset: _photoOffsets[sideA] ?? Offset.zero,
              // Both the decorative and plain name strips occupy real space.
              // Keep all original pixels visible at the default contain fit.
              photoInsets: EdgeInsets.fromLTRB(
                photoPadding,
                photoPadding,
                photoPadding,
                nameStripHeight + photoPadding,
              ),
              minScale: 0.5,
              maxScale: 5.0,
              filterQuality: FilterQuality.medium,
              interactive: !_textOwnsCanvasGestures && !isExportingPoster,
              onSelected: () {
                if (_textOwnsCanvasGestures) return;
                setState(() {
                  _selectCanvasObject(photoSideA: sideA);
                  _photoStartScales[sideA] = _photoScales[sideA] ?? 1.0;
                });
              },
              onTransform: (scale, offset) {
                if (_textOwnsCanvasGestures ||
                    _selectedPhotoSideA != sideA) return;
                _photoScales[sideA] = scale;
                _photoOffsets[sideA] = offset;
                _scheduleProjectSave();
              },
              // Publish the final gesture state to the toolbar. Without this,
              // Fit Photo could send the old scale back to a locally zoomed view.
              onTransformEnd: () {
                if (mounted) setState(() {});
              },
              imageBuilder: _cutoutImageBuilder(sideA),
            )
          else
            Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_photo_alternate_outlined, color: mint, size: 34),
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    AppLanguage.tr('Add photo'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            )),
          if (selected)
            Positioned(
              top: 1, left: 1, right: 1, bottom: nameStripHeight,
              child: IgnorePointer(
                child: CustomPaint(
                  key: ValueKey('photo-selection-${sideA ? "A" : "B"}'),
                  painter: const _PhotoSelectionGlow(),
                ),
              ),
            ),
          if (label != null)
            Positioned(
              left: 0, right: 0, bottom: 0, height: nameStripHeight,
              child: GestureDetector(
                key: ValueKey('photo-name-strip-${sideA ? "A" : "B"}'),
                onTap: () => editSideLabelText(sideA),
                onDoubleTap: () => setState(() {
                  if (sideA) { showASideLabelDelete = true; }
                  else { showBSideLabelDelete = true; }
                }),
                child: Stack(fit: StackFit.expand, children: [
                  // Keep the selected label artwork unchanged while only its name text updates.
                  SideLabelArtwork(label),
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.center,
                      // Give long names a wider safe area, then scale them down
                      // as needed so they remain inside the original label artwork.
                      child: FractionallySizedBox(
                        widthFactor: 0.78,
                        heightFactor: 0.90,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labelText,
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            textDirection: isUrduLabelText
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: TextStyle(
                              fontFamily: isUrduLabelText
                                  ? 'NotoNastaliqUrdu'
                                  : 'OswaldLocal',
                              color: label.contains('Style_4')
                                  ? const Color(0xFFFFD45C)
                                  : Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              shadows: const [
                                Shadow(
                                  color: Colors.black,
                                  blurRadius: 3,
                                  offset: Offset(1, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            )
          else
            Positioned(
              left: 0, right: 0, bottom: 0, height: nameStripHeight,
              child: Container(
                key: ValueKey('photo-name-strip-${sideA ? "A" : "B"}'),
                color: sideA ? const Color(0xCCB40E1B) : const Color(0xCC087B37),
                padding: const EdgeInsets.all(5),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => editSideLabelText(sideA),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labelText,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_isRestartingProject && !_installingUpdate && _mainRemoverSide == null &&
        _editorOptions == null &&
        !showTextTools &&
        _photoToolsSide == null &&
        _templatePhotoBackgroundSide == null,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop || _isRestartingProject || _installingUpdate || _cutoutEditing) return;
      if (_mainRemoverSide != null) {
        setState(_closeMainRemover);
      } else if (_photoToolsSide != null) {
        if (_photoPanel != null) {
          setState(() => _photoPanel = null);
        } else {
          _closePhotoTools();
        }
      } else if (_templatePhotoBackgroundSide != null) {
        setState(() => _photoPanel = null);
      } else if (_editorOptions != null) {
        _closeEditorOptions();
      } else if (_activeTextSection == TextToolSection.background) {
        _closeBackgroundDock();
      } else if (_activeTextSection != TextToolSection.none) {
        _selectTextSection(_activeTextSection);
      } else if (showTextTools) {
        openTextTools();
      }
    },
    child: ExcludeFocus(
      excluding: _isRestoringProject,
      child: AbsorbPointer(
        absorbing: _isRestoringProject || _isRestartingProject ||
            isExportingPoster || _installingUpdate,
        child: Scaffold(
    key: _editorScaffoldKey,
    endDrawer: _buildSettingsDrawer(),
    body: SafeArea(child: Column(key: const ValueKey('editor-safe-content'), children: [
    if (_isRestoringProject)
      Semantics(
        liveRegion: true,
        child: Text(
          AppLanguage.tr('Restoring project…'),
          textDirection: AppLanguage.direction,
        ),
      ),
    if (!_isRestoringProject && !_projectReadyForSave)
      Semantics(
        liveRegion: true,
        child: ListTile(
          dense: true,
          title: Text(
            AppLanguage.tr('Autosave is off. Export your poster before leaving.'),
            textDirection: AppLanguage.direction,
          ),
          trailing: TextButton(
            onPressed: busy ? null : restartProject,
            child: Text(AppLanguage.tr('Restart')),
          ),
        ),
      ),
    Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      Row(children: [
        const Icon(Icons.workspace_premium, color: gold, size: 34),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Voting Pro', style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w900, color: gold)),
            Text(AppLanguage.tr('Poster Maker'),
              textDirection: AppLanguage.direction,
              style: const TextStyle(fontSize: 10, letterSpacing: 2)),
          ])),
        SizedBox(
          width: 48, height: 48,
          child: IconButton(
            key: const ValueKey('guide-settings'),
            tooltip: AppLanguage.tr('Settings'),
            padding: EdgeInsets.zero,
            iconSize: 21,
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
            onPressed: () => _editorScaffoldKey.currentState?.openEndDrawer(),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: ElevatedButton.icon(key: const ValueKey('guide-save'), onPressed: busy ? null : save, icon: const Icon(Icons.download_rounded), label: Text(AppLanguage.tr(busy ? 'ذرا انتظار کریں…' : 'Save Poster ↓'), textDirection: AppLanguage.direction))),
        const SizedBox(width: 8), IconButton(key: const ValueKey('guide-share'), onPressed: busy ? null : share, tooltip: AppLanguage.tr('Share Poster'), icon: const Icon(Icons.share)),
      ]),
    ])),
    if (_playUpdate != null)
      PlayUpdateBanner(
        controller: _playUpdate!,
        onUpdate: () => unawaited(_requestPlayUpdate()),
      ),
    Expanded(child: LayoutBuilder(builder: (context, constraints) {
      final posterHeight = ((constraints.maxWidth - 24) / canvasRatio) + (constraints.maxWidth - 24) / PosterSignature.ratio + 12;
      final maxPanelHeight = (constraints.maxHeight * 0.65).clamp(0.0, 232.0);
      final minPanelHeight = (constraints.maxHeight * 0.40)
          .clamp(maxPanelHeight.clamp(0.0, 116.0), maxPanelHeight);
      final panelHeight = (constraints.maxHeight - posterHeight)
          .clamp(minPanelHeight, maxPanelHeight)
          .toDouble();
      final backgroundDockHeight = panelHeight
          .clamp(0.0, constraints.maxHeight * 0.46)
          .toDouble();
      return Column(children: [
      Expanded(child: SingleChildScrollView(
          key: const ValueKey('poster-scroll'),
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: Column(children: [
      // Empty canvas touches must not deselect an active text overlay.
      // Only another text selection or Delete changes the active text.
      GestureDetector(
        behavior: HitTestBehavior.deferToChild,
        onTap: () {
          if (selectedTextIndex == null &&
              selectedLetterOverlayIndex != null) {
            setState(_clearCanvasSelection);
          }
        },
        child: Stack(children: [
          Screenshot(key: _posterCaptureKey, controller: shot, child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PosterSignature(index: _signature.index),
              AspectRatio(key: const ValueKey('poster-artwork'), aspectRatio: canvasRatio,
        child: Container(
        padding: selectedReadyMadeTemplate == null ? const EdgeInsets.all(7) : EdgeInsets.zero,
        decoration: selectedReadyMadeTemplate == null
            ? BoxDecoration(color: background, border: Border.all(color: frameColor, width: frameWidth))
            : const BoxDecoration(color: dark),
        child: Stack(children: [
          if (selectedReadyMadeTemplate == null)
            Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: IgnorePointer(
                      ignoring: _textOwnsCanvasGestures,
                      child: photoSlot(true),
                    )),
                    const SizedBox(width: 6),
                    Expanded(child: IgnorePointer(
                      ignoring: _textOwnsCanvasGestures,
                      child: photoSlot(false),
                    )),
                  ],
                ),
              ),
            ],
          ),
          if (selectedReadyMadeTemplate == null && leftVotingSticker != null)
            Positioned(
              left: _votingStickerInset,
              top: _votingStickerInset,
              width: _votingStickerSize,
              height: _votingStickerSize,
              child: GestureDetector(
                key: const ValueKey('voting-sticker-A'),
                behavior: HitTestBehavior.opaque,
                onTap: isExportingPoster ? null : () => _editVotingSticker(true),
                child: PremiumVotingSticker(id: leftVotingSticker!),
              ),
            ),
          if (selectedReadyMadeTemplate == null && rightVotingSticker != null)
            Positioned(
              right: _votingStickerInset,
              top: _votingStickerInset,
              width: _votingStickerSize,
              height: _votingStickerSize,
              child: GestureDetector(
                key: const ValueKey('voting-sticker-B'),
                behavior: HitTestBehavior.opaque,
                onTap: isExportingPoster ? null : () => _editVotingSticker(false),
                child: PremiumVotingSticker(id: rightVotingSticker!),
              ),
            ),
          if (selectedReadyMadeTemplate == null && showVs)
            Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: vsOffset,
                child: Transform.scale(
                  scale: vsScale,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectCanvasObject(isVs: true)),
                    onScaleStart: (_) {
                      setState(() {
                        _selectCanvasObject(isVs: true);
                        vsStartScale = vsScale;
                      });
                    },
                    onScaleUpdate: (details) {
                      if (!isVsSelected) return;
                      setState(() {
                        vsOffset += details.focalPointDelta;
                        vsScale =
                            (vsStartScale * details.scale).clamp(0.5, 3.0).toDouble();
                      });
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: !isExportingPoster && isVsSelected
                                  ? Colors.cyanAccent
                                  : Colors.transparent,
                            ),
                          ),
                          child: PremiumVsRenderer(
                            key: const ValueKey('poster-vs'),
                            width: _classicVsWidth,
                            style: VsStyleDefinition.fromName(vsStyle),
                          ),
                        ),
                        if (!isExportingPoster && isVsSelected)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              key: const ValueKey('delete-poster-vs'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() {
                                showVs = false;
                                vsOffset = _defaultVsOffset;
                                vsScale = 1.0;
                                vsStartScale = 1.0;
                                _selectCanvasObject();
                              }),
                              child: Container(
                                width: 24,
                                height: 24,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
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


          if (selectedReadyMadeTemplate == null) ...letterOverlays.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final selected = !isExportingPoster && selectedLetterOverlayIndex == index;
            return Positioned(
              left: item.position.dx,
              top: item.position.dy,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => setState(() {
                  _selectCanvasObject(letterIndex: index);
                }),
                onScaleStart: (details) {
                  setState(() {
                    _selectCanvasObject(letterIndex: index);
                    letterGestureStartPosition = item.position;
                    letterGestureStartScale = item.scale;
                  });
                },
                onScaleUpdate: (details) {
                  if (selectedLetterOverlayIndex != index) return;
                  setState(() {
                    final oldScale = item.scale;
                    final nextScale = details.pointerCount >= 2
                        ? (letterGestureStartScale * details.scale)
                            .clamp(0.2, 5.0)
                            .toDouble()
                        : oldScale;
                    item.position += details.focalPointDelta;
                    final centerAdjustment = 55.0 * (oldScale - nextScale);
                    item.position += Offset(centerAdjustment, centerAdjustment);
                    item.scale = nextScale;
                  });
                },
                child: ScaledOverlay(
                  scale: item.scale,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: selected
                            ? BoxDecoration(
                                border: Border.all(color: gold, width: 1.5),
                              )
                            : null,
                        child: SizedBox(
                          width: 110,
                          height: 110,
                          child: LetterArtwork(item.asset),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (index < 0 || index >= letterOverlays.length) {
                                return;
                              }
                              setState(() {
                                letterOverlays.removeAt(index);
                                _selectCanvasObject();
                              });
                            },
                            child: Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      if (selected)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (details) {
                              setState(() {
                                _selectCanvasObject(letterIndex: index);
                                letterResizeStartY = details.globalPosition.dy;
                                letterResizeStartScale = item.scale;
                              });
                            },
                            onPanUpdate: (details) {
                              if (selectedLetterOverlayIndex != index) return;
                              setState(() {
                                final dy = details.globalPosition.dy - letterResizeStartY;
                                final oldScale = item.scale;
                                final nextScale = (letterResizeStartScale + dy * 0.01)
                                    .clamp(0.2, 5.0)
                                    .toDouble();
                                final centerAdjustment = 55.0 * (oldScale - nextScale);
                                item.position += Offset(centerAdjustment, centerAdjustment);
                                item.scale = nextScale;
                              });
                            },
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: gold,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(Icons.open_in_full, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (selectedReadyMadeTemplate == null) ...tagraStickerOverlays.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final selected = !isExportingPoster && selectedTagraStickerIndex == index;

            return Positioned(
              left: item.position.dx,
              top: item.position.dy,
              child: GestureDetector(
                key: ValueKey('tagra-sticker-$index'),
                behavior: HitTestBehavior.deferToChild,
                onTap: () => setState(() {
                  _selectCanvasObject(tagraIndex: index);
                }),
                onScaleStart: (details) {
                  setState(() {
                    _selectCanvasObject(tagraIndex: index);
                    tagraGestureStartPosition = item.position;
                    tagraGestureStartScale = item.scale;
                  });
                },
                onScaleUpdate: (details) {
                  if (selectedTagraStickerIndex != index) return;
                  setState(() {
                    final oldScale = item.scale;
                    final nextScale = details.pointerCount >= 2
                        ? (tagraGestureStartScale * details.scale)
                            .clamp(0.2, 5.0).toDouble()
                        : oldScale;
                    item.position += details.focalPointDelta +
                        Offset(70.0 * (oldScale - nextScale),
                            70.0 * (oldScale - nextScale));
                    item.scale = nextScale;
                  });
                },
                child: ScaledOverlay(
                  scale: item.scale,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox.square(
                        dimension: 140,
                        child: TagraStickerArtwork(item.asset),
                      ),
                      if (selected)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(color: gold, width: 2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      if (selected)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (details) {
                              setState(() {
                                _selectCanvasObject(tagraIndex: index);
                                tagraGestureStartScale = item.scale;
                                tagraResizeStartY = details.globalPosition.dy;
                              });
                            },
                            onPanUpdate: (details) {
                              if (selectedTagraStickerIndex != index) return;
                              setState(() {
                                final delta =
                                    details.globalPosition.dy -
                                    tagraResizeStartY;
                                final nextScale =
                                    (tagraGestureStartScale + delta * 0.01)
                                        .clamp(0.2, 5.0).toDouble();
                                final centerDelta = 70.0 * (item.scale - nextScale);
                                item.position += Offset(centerDelta, centerDelta);
                                item.scale = nextScale;
                              });
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: gold,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.open_in_full,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),

          if (selectedReadyMadeTemplate == null)
            ...([...overlays.asMap().entries]..sort((left, right) {
              // Keep the active text on top for hit testing, while preserving
              // the original poster stacking order when saving/exporting.
              if (_textOwnsCanvasGestures) {
                if (left.key == selectedTextIndex) return 1;
                if (right.key == selectedTextIndex) return -1;
              }
              return left.key.compareTo(right.key);
            })).map((entry) {
            final index = entry.key;
            final isText = textOverlayIds.contains(index);
            final isSticker = stickerOverlayIds.contains(index);
            final isSelectedSticker = !isExportingPoster && isSticker && selectedStickerIndex == index;
            final position = textPositions[index] ??
                _defaultOverlayPosition(index);
            final scale = (textScales[index] ?? 1.0).clamp(0.4, 4.0);
            // Enlarge the hit target without changing the painted text position.
            final textTouchInset = isText ? 15.0 : 0.0;
            Widget textHandle(
              Size canvasSize,
              Alignment alignment,
              Widget child,
            ) => Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: TextHandlePlacement(
                  placement: TextCanvasPlacement(position, textTouchInset),
                  canvasSize: canvasSize,
                  alignment: alignment,
                  margin: alignment == Alignment.bottomRight ? 2 : 0,
                ),
                child: child,
              ),
            );
            Widget buildOverlay(BuildContext? placementContext, [Size? canvasSize]) => GestureDetector(
                key: ValueKey(index),
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) {
                  // Do not wait for the double-tap recognizer before selecting.
                  if (isText && selectedTextIndex != index) {
                    setState(() => _selectCanvasObject(textIndex: index));
                  } else if (isSticker && selectedStickerIndex != index) {
                    setState(() => _selectCanvasObject(stickerIndex: index));
                  }
                },
                onTap: () {
                  if (isText && selectedTextIndex != index) {
                    setState(() => _selectCanvasObject(textIndex: index));
                  } else if (isSticker && selectedStickerIndex != index) {
                    setState(() => _selectCanvasObject(stickerIndex: index));
                  }
                },
                onDoubleTap: () {
                  if (isText) {
                    setState(() => _selectCanvasObject(textIndex: index));
                    editSelectedText();
                  }
                },
                onScaleStart: (details) {
                  // Gesture start cannot steal selection from another text.
                  if (_textOwnsCanvasGestures && selectedTextIndex != index) return;
                  _rememberTextEdit();
                  setState(() {
                    if (isText) {
                      _selectCanvasObject(textIndex: index);
                    } else {
                      _selectCanvasObject(stickerIndex: index);
                    }
                    textGestureStartPosition = textPositions[index] ??
                        _defaultOverlayPosition(index);
                    final overlayBox = placementContext?.findRenderObject();
                    final canvas = overlayBox is RenderBox ? overlayBox.parent : null;
                    if (overlayBox is RenderBox && canvas is RenderBox) {
                      textGestureStartPosition = overlayBox.localToGlobal(
                        Offset.zero, ancestor: canvas,
                      ) + Offset(textTouchInset, textTouchInset);
                      textPositions[index] = textGestureStartPosition;
                    }
                    textGestureStartScale = textScales[index] ?? 1.0;
                  });
                },
                onScaleUpdate: (details) {
                  if (_textOwnsCanvasGestures && selectedTextIndex != index) return;
                  if (isText ? selectedTextIndex != index : selectedStickerIndex != index) return;
                  setState(() {
                    if (isText) {
                      if (details.pointerCount >= 2) {
                        textScales[index] =
                            (textGestureStartScale * details.scale).clamp(0.4, 4.0).toDouble();
                      } else {
                        final overlayBox = placementContext?.findRenderObject();
                        final canvas = overlayBox is RenderBox
                            ? overlayBox.parent
                            : null;
                        if (overlayBox is RenderBox && canvas is RenderBox) {
                          final anchor =
                              textPositions[index] ?? textGestureStartPosition;
                          final delta = canvas.globalToLocal(details.focalPoint) -
                              canvas.globalToLocal(
                                details.focalPoint - details.focalPointDelta,
                              );
                          final placement = TextCanvasPlacement(
                            anchor + delta, textTouchInset,
                          );
                          textPositions[index] = placement.getPositionForChild(
                            canvas.size, overlayBox.size,
                          ) + Offset(textTouchInset, textTouchInset);
                        }
                      }
                    } else {
                      textPositions[index] =
                          (textPositions[index] ?? textGestureStartPosition) +
                          details.focalPointDelta;
                    }
                  });
                },
                child: Transform.scale(
                  scale: isSticker ? scale : 1.0,
                  alignment: Alignment.topLeft,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Padding(
                        padding: EdgeInsets.all(
                            textTouchInset),
                        child: ScaledOverlay(
                          scale: isText ? scale : 1.0,
                          fitHeight: isText,
                          child: AnimatedContainer(
                            duration: const Duration(
                                milliseconds: 220),
                            padding:
                                const EdgeInsets.all(
                                    5),
                            decoration: (!isExportingPoster &&
                                        isText &&
                                        selectedTextIndex ==
                                            index) ||
                                    isSelectedSticker
                                ? BoxDecoration(
                                    border:
                                        Border.all(
                                            color:
                                                gold,
                                            width: 2),
                                    borderRadius:
                                        BorderRadius.circular(
                                            isSticker
                                                ? 12
                                                : 3),
                                  )
                                : null,
                            child:
                                AdvancedTextOverlay(
                              text: entry.value,
                              backgroundColor: isText &&
                                      !_disabledTextBackgrounds.contains(index)
                                  ? textBgColors[
                                      index]
                                  : null,
                              backgroundDesign: textBgDesigns[index],
                              backgroundEdgeAdjustments: textBgEdges[index] ?? EdgeInsets.zero,
                              backgroundRadius: textBgRadii[index] ?? 8,
                              backgroundOpacity:
                                  textBgOpacities[
                                          index] ??
                                      0.8,
                              backgroundExpansion:
                                  textBgPaddings[index] ?? (textBgDesigns[index] == null ? 0 : 6),
                              backgroundGradient:
                                  textBgGradients
                                      .contains(
                                          index),
                              backgroundShadowBlur:
                                  textBgShadows[
                                          index] ??
                                      0,
                              backgroundBorderWidth:
                                  textBgBorders[
                                          index] ??
                                      0,
                              alignment:
                                  _overlayTextAlign(
                                      index),
                              direction:
                                  _textInputDirection(entry.value),
                              gradient:
                                  gradientTextOverlayIds
                                      .contains(
                                          index),
                              outlineWidth:
                                  textOutlineWidths[
                                          index] ??
                                      0.0,
                              shadow: (textShadowStrengths[
                                              index] ??
                                          0) >
                                      0
                                  ? Shadow(
                                      color: Colors
                                          .black
                                          .withValues(
                                        alpha:
                                            textShadowStrengths[
                                                index]!,
                                      ),
                                      offset:
                                          const Offset(
                                              3, 3),
                                      blurRadius: 5,
                                    )
                                  : null,
                              outlineColor:
                                  textOutlineColors[
                                          index] ??
                                      Colors.black,
                              curve:
                                  textCurves[index] ??
                                      0.0,
                              style: TextStyle(
                                fontFamilyFallback: const ['NotoNastaliqUrdu', 'RobotoLocal'],
                                fontFamily: textFonts[
                                        index] ??
                                    (RegExp(r'[\u0600-\u06FF]')
                                            .hasMatch(
                                                entry
                                                    .value)
                                        ? 'NotoNastaliqUrdu'
                                        : 'RobotoLocal'),
                                fontSize: 28,
                                fontWeight:
                                    boldTextOverlayIds
                                            .contains(
                                                index)
                                        ? FontWeight
                                            .w900
                                        : FontWeight
                                            .normal,
                                fontStyle:
                                    italicTextOverlayIds
                                            .contains(
                                                index)
                                        ? FontStyle
                                            .italic
                                        : FontStyle
                                            .normal,
                                decoration:
                                    TextDecoration
                                        .combine([
                                  if (underlineTextOverlayIds
                                      .contains(
                                          index))
                                    TextDecoration
                                        .underline,
                                  if (strikeTextOverlayIds
                                      .contains(
                                          index))
                                    TextDecoration
                                        .lineThrough,
                                ]),
                                decorationColor:
                                    textColors[
                                            index] ??
                                        Colors.white,
                                height:
                                    textLineHeights[
                                            index] ??
                                        1.2,
                                letterSpacing:
                                    textLetterSpacings[
                                            index] ??
                                        0.0,
                                color: (textColors[
                                            index] ??
                                        Colors.white)
                                    .withOpacity(
                                        textOpacities[
                                                index] ??
                                            1.0),
                                shadows:
                                    _textGlowShadows(
                                        index),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!isExportingPoster &&
                          isText &&
                          selectedTextIndex == index &&
                          _activeTextSection == TextToolSection.background &&
                          _textBackgroundVisible(index) &&
                          textBgDesigns[index] != null)
                        for (final (name, label, side) in const [
                          ('top', 'Adjust top of text background', Alignment.topCenter),
                          ('right', 'Adjust right of text background', Alignment.centerRight),
                          ('bottom', 'Adjust bottom of text background', Alignment.bottomCenter),
                          ('left', 'Adjust left of text background', Alignment.centerLeft),
                        ])
                          textHandle(
                            canvasSize!,
                            side,
                            _textBackgroundEdgeHandle(index, name, label, side, scale),
                          ),
                      if (isSticker &&
                          isSelectedSticker)
                        Positioned(
                          right: -13,
                          top: -13,
                          child: GestureDetector(
                            behavior: HitTestBehavior
                                .opaque,
                            onTap:
                                deleteSelectedSticker,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration:
                                  const BoxDecoration(
                                color: Colors.red,
                                shape:
                                    BoxShape.circle,
                              ),
                              child: const Icon(
                                  Icons.delete,
                                  size: 15,
                                  color:
                                      Colors.white),
                            ),
                          ),
                        ),
                      if (isSticker &&
                          isSelectedSticker)
                        Positioned(
                          right: -13,
                          bottom: -13,
                          child: GestureDetector(
                            behavior: HitTestBehavior
                                .opaque,
                            onPanStart: (details) {
                              _textUndoHistory
                                  .clear();
                              _textRedoHistory
                                  .clear();
                              setState(() {
                                _selectCanvasObject(
                                    stickerIndex:
                                        index);
                                stickerGestureStartScale =
                                    textScales[
                                            index] ??
                                        1.0;
                                stickerScaleStartY =
                                    details
                                        .globalPosition
                                        .dy;
                              });
                            },
                            onPanUpdate: (details) {
                              if (selectedStickerIndex !=
                                  index) return;
                              setState(() {
                                final deltaY = details
                                        .globalPosition
                                        .dy -
                                    stickerScaleStartY;
                                textScales[index] =
                                    (stickerGestureStartScale +
                                            deltaY *
                                                0.01)
                                        .clamp(
                                            0.4, 4.0)
                                        .toDouble();
                              });
                            },
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration:
                                  BoxDecoration(
                                color: gold,
                                shape:
                                    BoxShape.circle,
                                border: Border.all(
                                    color:
                                        Colors.white,
                                    width: 1.5),
                              ),
                              child: const Icon(
                                  Icons.open_in_full,
                                  size: 14,
                                  color:
                                      Colors.white),
                            ),
                          ),
                        ),
                      if (!isExportingPoster &&
                          isText &&
                          selectedTextIndex == index)
                        textHandle(
                          canvasSize!,
                          Alignment.topRight,
                          GestureDetector(
                            behavior: HitTestBehavior
                                .opaque,
                            onTap: () =>
                                deleteSelectedText(
                                    targetIndex:
                                        index),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration:
                                  const BoxDecoration(
                                color: Colors.red,
                                shape:
                                    BoxShape.circle,
                              ),
                              child: const Icon(
                                  Icons.delete,
                                  size: 17,
                                  color:
                                      Colors.white),
                            ),
                          ),
                        ),
                      if (!isExportingPoster &&
                          isText &&
                          selectedTextIndex == index)
                        textHandle(
                          canvasSize!,
                          Alignment.topLeft,
                          GestureDetector(
                            behavior: HitTestBehavior
                                .opaque,
                            onTap: editSelectedText,
                            child: Container(
                              width: 30,
                              height: 30,
                              alignment:
                                  Alignment.center,
                              decoration:
                                  const BoxDecoration(
                                color:
                                    Color(0xFF00A6A6),
                                shape:
                                    BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      if (!isExportingPoster &&
                          isText &&
                          selectedTextIndex == index)
                        textHandle(
                          canvasSize!,
                          Alignment.bottomRight,
                          GestureDetector(
                            behavior: HitTestBehavior
                                .opaque,
                            onVerticalDragStart: (details) {
                              _rememberTextEdit();
                              setState(() {
                                _selectCanvasObject(
                                    textIndex: index);
                                textGestureStartScale =
                                    textScales[
                                            index] ??
                                        1.0;
                                textGestureStartFocalPoint =
                                    details
                                        .globalPosition;
                              });
                            },
                            onVerticalDragUpdate: (details) {
                              if (selectedTextIndex !=
                                  index) return;
                              setState(() {
                                final deltaY = details
                                        .globalPosition
                                        .dy -
                                    textGestureStartFocalPoint
                                        .dy;
                                textScales[index] =
                                    (textGestureStartScale +
                                            deltaY *
                                                0.015)
                                        .clamp(
                                            0.4, 4.0)
                                        .toDouble();
                              });
                            },
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration:
                                  BoxDecoration(
                                color: gold,
                                shape:
                                    BoxShape.circle,
                                border: Border.all(
                                    color:
                                        Colors.white,
                                    width: 1.5),
                              ),
                              child: const Icon(
                                Icons.open_in_full,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            );
            if (isText) {
              return Positioned.fill(
                key: ValueKey('text-overlay-$index'),
                child: LayoutBuilder(
                  builder: (context, constraints) => CustomSingleChildLayout(
                    delegate: TextCanvasPlacement(position, textTouchInset),
                    child: Builder(
                      builder: (context) => buildOverlay(context, constraints.biggest),
                    ),
                  ),
                ),
              );
            }
            return Positioned(left: position.dx, top: position.dy, child: buildOverlay(null));
          }),
          if (selectedReadyMadeTemplate == null && selectedStylishFrame != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRect(
                  child: Transform.scale(
                    scale: 1.10,
                    child: FrameArtwork(
                      selectedStylishFrame!,
                      fit: BoxFit.fill,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            ),
          // Paint no extra artwork: only reserve bottom name-strip taps above
          // transparent sticker/letter hitboxes, including overlapping ones.
          if (selectedReadyMadeTemplate == null && !isExportingPoster &&
              !showTextTools && !_textOwnsCanvasGestures)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: _sideLabelHitArea(true)),
                  const SizedBox(width: 6),
                  Expanded(child: _sideLabelHitArea(false)),
                ],
              ),
            ),
          if (selectedReadyMadeTemplate == null &&
              !isExportingPoster &&
              selectedTagraStickerIndex != null)
            Positioned.fill(child: _buildTagraDeleteHandle()),
          if (selectedReadyMadeTemplate != null)
            Positioned.fill(child: _buildReadyMadeTemplateArtwork()),
        ]),
      )),
      ])),
          if (_showPosterGuides)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AspectRatio(
                aspectRatio: canvasRatio,
                child: PosterGuides(story: canvasRatio == 9 / 16),
              ),
            ),
        ]),
      ),
      if (!isExportingPoster && _hasSelectedAStyle)
        _buildAStyleControlPanel(),
      if (!isExportingPoster && _hasSelectedBStyle)
        _buildBStyleControlPanel(),
      // Compact controls scroll directly beneath the poster, in unused space.
      if (showTextTools &&
          _editorOptions == null &&
          !isExportingPoster &&
          selectedReadyMadeTemplate == null &&
          _activeTextSection != TextToolSection.none &&
          _activeTextSection != TextToolSection.background)
        KeyedSubtree(
          key: _textSettingsKey,
          child: KeyedSubtree(
            key: ValueKey(_activeTextSection),
            child: _buildPremiumTextPanel(),
          ),
        ),

    ]))),
      AnimatedSize(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.bottomCenter,
        curve: Curves.easeOutCubic,
        child: _mainRemoverSide != null
            ? SizedBox(height: panelHeight, child: _buildPhotoPanel(_mainRemoverSide!, mainRemover: true))
            : _photoToolsSide != null && _photoPanel != null
            ? SizedBox(height: panelHeight, child: _buildPhotoPanel(_photoToolsSide!))
            : _templatePhotoBackgroundSide != null
            ? SizedBox(
                height: panelHeight,
                child: _buildPhotoPanel(_templatePhotoBackgroundSide!),
              )
            : _editorOptions != null
            ? SizedBox(
                height: panelHeight,
                child: KeyedSubtree(
                  key: ValueKey(_editorOptions),
                  child: _buildEditorOptions(_editorOptions!),
                ),
              )
            : showTextTools &&
                _activeTextSection == TextToolSection.background &&
                backgroundDockHeight >= 70
            ? SizedBox(
                height: backgroundDockHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: IgnorePointer(
                    ignoring: isExportingPoster,
                    child: _buildBackgroundDock(),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
      ]);
    })),
    Container(
      padding: const EdgeInsets.fromLTRB(6, 7, 6, 9),
      color: const Color(0xFF101827),
      child: selectedReadyMadeTemplate != null
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                tool('A', 'Change Photo A', () => pick(true)),
                tool('B', 'Change Photo B', () => pick(false)),
                tool('A BG', 'Backgrounds', () => _openTemplatePhotoBackgrounds(true)),
                tool('B BG', 'Backgrounds', () => _openTemplatePhotoBackgrounds(false)),
                tool('🎨', 'Templates', readyMadeTemplatesTool),
                tool('✂', 'BG Remover', openBackgroundRemover),
                tool('↔', 'Fit Photo A', () => _fitWholePhoto(true)),
                tool('↔', 'Fit Photo B', () => _fitWholePhoto(false)),
                if (_faceCenteringSupported) ...[
                  _textToolbarButton(Icons.face_retouching_natural,
                      _centeringFace ? 'Centering face…' : 'Center Face A',
                      _centeringFace ? null : () => unawaited(_centerPhotoFace(true)),
                      width: 94),
                  _textToolbarButton(Icons.face_retouching_natural,
                      _centeringFace ? 'Centering face…' : 'Center Face B',
                      _centeringFace ? null : () => unawaited(_centerPhotoFace(false)),
                      width: 94),
                ],
                tool('↩', 'Classic Editor', () => setState(() {
                  _clearCanvasSelection();
                  _photoPanel = null;
                  selectedReadyMadeTemplate = null;
                  canvasRatio = 4 / 3;
                  frameWidth = 3;
                  frameColor = gold;
                  background = dark;
                })),
              ]),
            )
          : showTextTools
          ? (_activeTextSection == TextToolSection.background
              ? _buildBackgroundToolbar() : _buildTextToolbar())
          : _photoToolsSide != null
          ? _buildPhotoToolbar(_photoToolsSide!)
          : SingleChildScrollView(
              key: const PageStorageKey('main-toolbar'),
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                tool('A', 'Add Photo A', () => pick(true)),
                tool('B', 'Add Photo B', () => pick(false)),
                tool('🎨', 'Ready-made Templates', readyMadeTemplatesTool),
                letterStyleTool('assets/a_letter_styles/A_Style_01.png', 'A Style', () => openLetterStyleGallery(true)),
                letterStyleTool('assets/b_letter_styles/B_Style_01.png', 'B Style', () => openLetterStyleGallery(false)),
                tool('T', 'Text', openTextTools),
                tool('✂', 'BG Remover', openBackgroundRemover),
                tool('🟥', 'A Side Label', aSideLabelTool),
                tool('🟩', 'B Side Label', bSideLabelTool),
                tool('✦', '3D Backgrounds', backgrounds),
                tool('☻', 'Stickers', openStickerTools),
                tool('▣', 'Frame', frameTool),
                tool('😊', 'Emoji', emojiTool),
                tool('▱', 'Canvas', canvasTool),
                tool('👑', 'Voting Sticker', () => _toggleEditorOptions(_EditorOptions.votingStickers)),
                tool('▦', 'Background', backgrounds),
                tool('↗', 'Share Poster', share),
                tool('✨', 'Stylish Frames', stylishFramesTool),
                tool('⚔️', 'VS Styles', vsStylesTool),
                tool('🏆', 'تگڑا مقابلہ اسٹیکرز', openTagraStickerGallery),
                tool('↻', 'Restart Project', restartProject),
              ]),
            ),
    ),
  ]))))));
}

class _PhotoSelectionGlow extends CustomPainter {
  const _PhotoSelectionGlow();

  @override
  void paint(Canvas canvas, Size size) {
    final border = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2),
      const Radius.circular(7),
    );
    final glow = Paint()
      ..color = const Color(0xFF45F9FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawRRect(border, glow);
    canvas.drawRRect(
      border,
      Paint()
        ..color = const Color(0xFF8CFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PhotoSelectionGlow oldDelegate) => false;
}
