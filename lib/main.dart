import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Simulation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'data/archive.dart';
import 'data/sound.dart';
import 'data/souvenirs.dart';
import 'ui/souvenirs.dart';
import 'ui/challenge.dart';
import 'domain/story.dart';
import 'domain/workshop.dart';
import 'game/simulation.dart';
import 'render/scene.dart';
import 'ui/chronicle_view.dart';
import 'ui/explore.dart';
import 'ui/hero_sheet.dart';
import 'ui/hud.dart';
import 'ui/journal.dart';
import 'ui/kit.dart';
import 'ui/market.dart';
import 'ui/menu.dart';
import 'ui/sanctum.dart';
import 'ui/settlement.dart';
import 'ui/relics.dart';

final archiveProvider = FutureProvider<Archive>((ref) async {
  final base = await getApplicationSupportDirectory();
  final db = Archive(Directory('${base.path}/altar'));
  await db.open();
  ref.onDispose(db.close);
  return db;
});
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Myth · Cormorant',
    ], await rootBundle.loadString('assets/OFL.txt'));
  });
  runApp(const ProviderScope(child: LastAltar()));
}

class LastAltar extends ConsumerWidget {
  const LastAltar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archive = ref.watch(archiveProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LAST ALTAR',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
        ).copyWith(primary: gold),
        scaffoldBackgroundColor: ink,
        visualDensity: VisualDensity.compact,
      ),
      home: Scaffold(
        resizeToAvoidBottomInset: false,
        body: archive.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Rune(
              'Reintentar abrir las campañas',
              () => ref.invalidate(archiveProvider),
            ),
          ),
          data: (db) => Realm(db),
        ),
      ),
    );
  }
}

class Realm extends StatefulWidget {
  const Realm(this.db, {super.key, this.audio = true});
  final Archive db;
  final bool audio;
  @override
  State<Realm> createState() => _RealmState();
}

class _RealmState extends State<Realm>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Archive get db => widget.db;
  late final config = {...db.settings};
  final sound = Soundscape();
  final worldKey = GlobalKey();
  final moments = LastMoments();
  Simulation? sim;
  RunChronicle? selectedRun;
  late Workshop gear;
  late AltarScene scene;
  late final Ticker ticker;
  final pulse = ValueNotifier(0);
  int slot = 1, rate = 1;
  int houseRequest = 0;
  Settler? selectedResident;
  Structure? selectedPost;
  String page = 'title';
  bool busy = false, inactive = false, overlay = false;
  String? failure;
  Duration? previous;
  double carry = 0, draw = 0, refresh = 0, sinceSave = 0, probe = 0;
  int frames = 0, slow = 0;
  bool conservative = false;
  Weather? _audioWeather;
  int get fps => config['auto'] == false
      ? (config['fps'] ?? 60)
      : conservative
      ? 30
      : 60;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(_tick);
    _music();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    pulse.dispose();
    moments.clear();
    unawaited(sound.close());
    super.dispose();
  }

  void _music() {
    if (!widget.audio) return;
    final s = sim;
    _audioWeather = s?.weather;
    final quiet = inactive || s?.over == true;
    double level(String key) =>
        ((config[key] as num? ?? 80) / 100).clamp(0.0, 1.0);
    final music = quiet || config['music'] == false || level('musicLevel') == 0
        ? null
        : s?.night == true || s?.inDungeon == true
        ? 'siege'
        : 'dawn';
    final weather =
        quiet ||
            s == null ||
            s.inDungeon ||
            level('airLevel') == 0 ||
            config['fx'] == false
        ? null
        : s.weather.wet
        ? s.weather.name
        : 'breeze';
    sound.mix(
      music: music,
      weather: weather,
      effects: !quiet && config['fx'] != false,
      musicLevel: level('musicLevel'),
      airLevel: level('airLevel'),
      effectsLevel: level('effectsLevel'),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    inactive = state != AppLifecycleState.resumed;
    _music();
    if (inactive && sim != null) {
      if (page == 'play') _show('pause');
      if (!busy) unawaited(_persist());
    } else if (!inactive) {
      previous = null;
      if (sim != null) scene.pauseEngine();
    }
  }

  void _profile() {
    sim?.extra['haptics'] = config['haptics'] != false;
    sim?.extra['dodgePause'] = config['dodgePause'] == true;
    final auto = config['auto'] != false;
    for (final k in ['style', 'outfit']) {
      sim?.extra[k] = config[k] ?? 0;
    }
    for (final k in ['shadows', 'particles']) {
      sim?.extra[k] = auto ? !conservative : config[k] != false;
    }
  }

  void _setting(String k, dynamic value) {
    setState(() => config[k] = value);
    if (k == 'replay' && value != true) moments.clear();
    _profile();
    _music();
    db.preferences(config).catchError((Object _) {
      if (mounted)
        setState(() => failure = 'No se pudieron guardar los ajustes.');
    });
  }

  void _show(String id, {Settler? resident, Structure? post}) {
    if (page == 'camera') scene.closeCamera();
    if (id == 'camera') scene.openCamera();
    if (page == 'journal' && sim != null) sim!.extra['journalDay'] = sim!.day;
    if (sim != null) sim!.move(0, 0);
    setState(() {
      page = id;
      selectedResident = resident;
      selectedPost = post;
    });
    if (id == 'play') pulse.value++;
  }

  void _back() {
    if (busy) return;
    switch (page) {
      case 'title':
        return;
      case 'challenge':
      case 'create':
        _show('slots');
      case 'camera':
        _show('pause');
      case 'play':
        _show('pause');
      case 'options':
        _show(sim == null ? 'title' : 'pause');
      case 'defeat':
        _exit();
      case 'memory':
        _show('chronicles');
      case 'map' when selectedPost != null:
        _show('city', post: selectedPost);
      case 'chronicles':
        _show('stats');
      default:
        _show(sim == null ? 'title' : 'play');
    }
  }

  Future<void> _enter(int number, {Simulation? fresh}) async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final game = fresh ?? await db.load(number);
      if (!mounted) return;
      final work = Workshop(game)..refresh();
      if (fresh != null) work.equipStarterSword();
      game.extra['savedAt'] = DateTime.now().millisecondsSinceEpoch;
      if (fresh != null) await db.save(number, game);
      if (!mounted) return;
      moments.clear();
      slot = number;
      sim = game;
      gear = work;
      scene = AltarScene(game)..pauseEngine();
      rate = 1;
      overlay = false;
      carry = 0;
      draw = 0;
      refresh = 0;
      sinceSave = 0;
      previous = null;
      _profile();
      _music();
      page =
          game.choices.isEmpty &&
              !game.night &&
              !game.inDungeon &&
              hasNewChapter(game)
          ? 'journal'
          : 'play';
      ticker.start();
    } catch (e, st) {
      debugPrint('$e\n$st');
      failure =
          'No se pudo abrir la campaña. Revisa el espacio disponible. Se conservaron los datos anteriores.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> _persist() async {
    final game = sim;
    if (game == null) return true;
    try {
      game.extra['savedAt'] = DateTime.now().millisecondsSinceEpoch;
      await db.save(slot, game);
      return true;
    } catch (e, st) {
      debugPrint('$e\n$st');
      if (mounted && sim == game)
        setState(() {
          failure = 'No se pudo guardar. Libera espacio y vuelve a intentarlo.';
          if (page == 'play') page = 'pause';
        });
      return false;
    }
  }

  Future<void> _exit() => _leaveCampaign();

  // A retry must wait for the losing save, even if tapped on the first
  // frame of the defeat panel. Never reuse an occupied slot from Legado.
  Future<void> _leaveCampaign({
    bool fresh = false,
    RunChronicle? repeat,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await _persist();
    if (!mounted) return;
    if (ok) {
      final preferred = sim == null ? null : slot;
      if (ticker.isActive) ticker.stop();
      moments.clear();
      sim = null;
      page = 'title';
      failure = null;
      _music();
      if (fresh || repeat != null) {
        final free = preferred != null && !db.slots.containsKey(preferred)
            ? preferred
            : [1, 2, 3].where((n) => !db.slots.containsKey(n)).firstOrNull;
        if (free == null) {
          page = 'memory';
          failure =
              'Los tres espacios están ocupados. Tus campañas se conservan.';
        } else {
          slot = free;
          if (repeat != null) {
            busy = false;
            await _enter(slot, fresh: repeat.restart());
            return;
          }
          page = 'create';
        }
      }
    }
    setState(() => busy = false);
  }

  void _tick(Duration now) {
    final s = sim;
    final delta = previous == null
        ? 0.0
        : ((now - previous!).inMicroseconds / 1000000).clamp(0.0, .18);
    previous = now;
    // Never charge campaign time for decoding the map when resuming a save.
    if (s == null || inactive || busy || page != 'play' || !scene.isLoaded) {
      return;
    }
    // Rendering cadence can adapt independently from combat steps.
    draw += delta;
    if (draw + 1e-5 >= 1 / fps) {
      scene.stepEngine(stepTime: draw);
      draw = max(0.0, draw - 1 / fps).clamp(0.0, 1 / fps);
    }
    refresh += delta;
    if (refresh >= .10) {
      pulse.value++;
      refresh -= .10;
    }
    if (overlay || s.choices.isNotEmpty) return;
    if (config['replay'] == true) moments.sample(worldKey, delta);
    if (config['auto'] != false) {
      probe += delta;
      frames++;
      if (probe >= 2) {
        final observed = frames / probe;
        slow = observed < 42 ? min(3, slow + 1) : max(0, slow - 1);
        if (slow >= 2) conservative = true;
        if (slow == 0 && observed > 54) conservative = false;
        probe = 0;
        frames = 0;
        _profile();
      }
    }
    final beforeNight = s.night, inside = s.inDungeon;
    final loot = s.extra['loot'];
    if (s.bossAlive && rate != 1) setState(() => rate = 1);
    carry += delta * rate;
    while (carry >= 1 / 30 && !s.over && s.choices.isEmpty) {
      s.step(1 / 30);
      gear.tick();
      carry -= 1 / 30;
      if (s.showingBoss || s.bossAlive && rate > 1) {
        carry = 0;
        break;
      }
    }
    if (widget.audio && !s.over && s.extra['loot'] != loot) sound.play('gain');
    if (s.over) {
      _music();
      _show('defeat');
      unawaited(_persist());
      return;
    }
    final changed = beforeNight != s.night || inside != s.inDungeon;
    if (changed || (widget.audio && _audioWeather != s.weather)) {
      _music();
      if (widget.audio && !beforeNight && s.night && !s.inDungeon)
        sound.play('rift');
    }
    sinceSave += delta;
    if (changed || sinceSave >= 20) {
      sinceSave = 0;
      unawaited(_persist());
    }
    if (s.choices.isEmpty &&
        !s.showingBoss &&
        !s.night &&
        !s.inDungeon &&
        s.respawn <= 0 &&
        hasNewChapter(s))
      _show('journal');
  }

  @override
  Widget build(BuildContext context) {
    final s = sim;
    final latest = TitleMenu.newest(db);
    final titleEffects = config['auto'] != false
        ? !conservative
        : config['particles'] != false;
    final media = MediaQuery.of(context);
    final reduced = media.disableAnimations || config['motion'] == false;
    return MediaQuery(
      data: media.copyWith(
        disableAnimations: reduced,
        highContrast: media.highContrast || config['contrast'] == true,
        textScaler:
            config['larger'] == true && media.textScaler.scale(16) < 17.6
            ? TextScaler.linear(1.1)
            : media.textScaler,
      ),
      child: PopScope(
        canPop: page == 'title' && !busy,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _back();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (s == null)
              Horizon(
                db.slots[latest],
                animate: page == 'title' && titleEffects && !reduced,
              )
            else
              ExcludeFocus(
                excluding: page != 'play',
                child: IgnorePointer(
                  ignoring: page != 'play',
                  child: GameHud(
                    key: ObjectKey(scene),
                    worldKey: worldKey,
                    houseRequest: houseRequest,
                    onResident: (who) => _show('settlement', resident: who),
                    onPost: (post) => _show('settlement', post: post),
                    sim: s,
                    scene: scene,
                    refresh: pulse,
                    onPanel: _show,
                    onAttack: () {
                      // Commit wear before the player can pause or change weapon.
                      gear.tick();
                      if (widget.audio)
                        sound.play(Soundscape.weaponSound(s.extra['weapon']));
                    },
                    onBuilt: widget.audio ? () => sound.play('build') : null,
                    onEffect: widget.audio ? sound.play : null,
                    onSpeed: (v) => setState(() => rate = v),
                    speed: rate,
                    onPause: (v) => overlay = v,
                  ),
                ),
              ),
            switch (page) {
              'title' => TitleMenu(
                db,
                _show,
                _enter,
                animate: titleEffects && !reduced,
              ),
              'camera' => PhotoControls(scene, worldKey, _back),
              'challenge' => OpenChallenge(slot, _back, (game) {
                if (db.slots.containsKey(slot)) {
                  _show('slots');
                  return;
                }
                _enter(slot, fresh: game);
              }),
              'slots' => Slots(
                db,
                (n) {
                  slot = n;
                  if (db.slots.containsKey(n)) {
                    _enter(n);
                  } else {
                    _show('create');
                  }
                },
                _back,
                onChallenge: () {
                  slot = [1, 2, 3].firstWhere((i) => !db.slots.containsKey(i));
                  _show('challenge');
                },
              ),
              'create' => ForgeHero(_back, (data, difficulty) {
                final game = Simulation(
                  seed: Random().nextInt(0x7ffffffe) + 1,
                  difficulty: difficulty,
                );
                game.extra.addAll(data);
                _enter(slot, fresh: game);
              }, outfit: config['outfit'] ?? 0),
              'stats' => Legacy(
                db.totals(),
                _back,
                onChronicles: () => _show('chronicles'),
              ),
              'chronicles' => ChronicleList(
                db: db,
                close: _back,
                select: (run) {
                  selectedRun = run;
                  _show('memory');
                },
              ),
              'options' => Settings(config, _setting, _back),
              'pause' => Tablet(
                'Pausa',
                _back,
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${s!.extra["name"]}   ·   Día ${s.day}   ·   ${s.difficulty}',
                        style: small,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Rune(
                        'Reanudar',
                        _back,
                        art: const Sigil('flame'),
                        lit: true,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Rune(
                              'Ajustes',
                              () => _show('options'),
                              art: const Sigil('gear', size: 25),
                            ),
                          ),
                          if (!s.inDungeon && scene.isLoaded) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Rune(
                                'Modo foto',
                                () => _show('camera'),
                                icon: Icons.photo_camera_outlined,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Rune(
                        'Guardar y salir',
                        _exit,
                        art: const Sigil('book', size: 26),
                      ),
                      if (moments.available) ...[
                        const SizedBox(height: 8),
                        Rune(
                          'Últimos instantes',
                          () => showMoments(context, moments),
                          icon: Icons.replay,
                        ),
                      ],
                      const Divider(height: 20),
                      CopyChallenge(AltarChallenge.fromGame(s)),
                    ],
                  ),
                ),
                width: 405,
              ),
              'defeat' || 'memory' => ChroniclePage(
                run: s?.chronicle ?? selectedRun!,
                moments: page == 'defeat' ? moments : null,
                archived: page == 'memory',
                canStart: page == 'defeat' || db.slots.length < 3,
                close: _back,
                newWorld: () => _leaveCampaign(fresh: true),
                repeat: (run) => _leaveCampaign(repeat: run),
              ),
              'map' ||
              'survey' ||
              'discovery' ||
              'hephaestus' ||
              'pets' => ExplorePanel(
                sim: s!,
                survey: page == 'survey',
                pets: page == 'pets',
                discoveries: page == 'discovery' || page == 'hephaestus',
                initialLegend: page == 'hephaestus' ? page : null,
                initialBuilding: page == 'map' ? selectedPost : null,
                open: _show,
                close: _back,
              ),
              'settlement' || 'city' => SettlementPanel(
                sim: s!,
                close: _back,
                initialGrowth: page == 'city',
                initialResident: selectedResident,
                initialPost: page == 'settlement' ? selectedPost : null,
                initialDistrict: page == 'city' && selectedPost != null
                    ? District.of(selectedPost!)
                    : null,
                locate: (building) => _show('map', post: building),
                trade: () => _show('trade'),
                buildHouse: () {
                  houseRequest++;
                  _show('play');
                },
              ),
              'alchemy' ||
              'nectar' ||
              'anvil' ||
              'marble' ||
              'spells' ||
              'runes' ||
              'flame' ||
              'goals' => Sanctum(
                sim: s!,
                start: page,
                close: _back,
                open: _show,
                onSuccess: widget.audio ? () => sound.play('gain') : null,
              ),
              'journal' => Journal(sim: s!, close: _back, open: _show),
              'hero' ||
              'equipment' ||
              'found' ||
              'repair' ||
              'forge' ||
              'skills' => HeroSheet(
                sim: s!,
                close: _back,
                initialTab: switch (page) {
                  'forge' => HeroTab.forge,
                  'skills' => HeroTab.skills,
                  'hero' => HeroTab.attributes,
                  _ => HeroTab.equipment,
                },
                initialItem: switch (page) {
                  'found' => gear.bag.length - 1,
                  'repair' || 'equipment' => gear.bag.indexWhere(
                    (item) => item['equipped'] == true && item['id'] < 10,
                  ),
                  _ => 0,
                },
              ),
              'trade' || 'rituals' => Market(
                s!,
                page == 'rituals',
                _back,
                onRefuge: () => _show('settlement'),
              ),
              _ => const IgnorePointer(child: SizedBox.shrink()),
            },
            if (busy)
              const ColoredBox(
                color: Color(0x99081120),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (failure != null)
              Tablet(
                'Almacenamiento',
                () => setState(() => failure = null),
                Text(failure!),
                width: 430,
              ),
          ],
        ),
      ),
    );
  }
}
