import 'dart:convert';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const palette = [
  Color(0xFFE53935), Color(0xFF8E24AA), Color(0xFF43A047), Color(0xFFFB8C00),
  Color(0xFF00ACC1), Color(0xFFF5F5F5), Color(0xFF6D4C41),
];

class Landmark {
  final String name;
  final double at;
  final int kind;
  final bool left;
  const Landmark(this.name, this.at, this.kind, this.left);
}

class Line {
  final String name;
  final double len, dens;
  final int fare, cost;
  final List<Landmark> marks;
  const Line(this.name, this.len, this.dens, this.fare, this.cost, this.marks);
}

const allLines = [
  Line('Gombe – Limete', 1500, 1.0, 40, 0, [
    Landmark('Kin Marché', 0.2, 8, false),
    Landmark('Statue de Lumumba', 0.5, 2, true),
    Landmark('Échangeur de Limete', 0.78, 0, false),
    Landmark('Cathédrale Notre-Dame du Congo', 0.92, 9, true),
  ]),
  Line('Matete – Victoire', 2200, 1.3, 55, 600, [
    Landmark('Marché de Matete', 0.22, 3, true),
    Landmark('Ministère Chrétien de Combat Spirituel', 0.5, 4, false),
    Landmark('Monument Étienne Tshisekedi', 0.78, 5, true),
    Landmark('Mausolée Laurent-Désiré Kabila', 0.93, 11, false),
  ]),
  Line("N'djili – Gombe", 3000, 1.6, 75, 1500, [
    Landmark("Aéroport de N'djili", 0.08, 7, false),
    Landmark('Échangeur de Limete', 0.35, 0, false),
    Landmark('Statue de Lumumba', 0.5, 2, true),
    Landmark('Palais du Peuple', 0.75, 1, false),
    Landmark('Beach Ngobila', 0.92, 10, true),
  ]),
  Line('Masina – Kintambo', 4000, 2.0, 100, 3000, [
    Landmark('Marché de la Liberté', 0.15, 3, false),
    Landmark('Stade des Martyrs', 0.4, 6, true),
    Landmark('Palais du Peuple', 0.6, 1, true),
    Landmark('Marché Central (Zando)', 0.82, 3, false),
    Landmark('Cathédrale Notre-Dame du Congo', 0.93, 9, true),
  ]),
  Line('Gombe – Ngaliema', 5000, 2.2, 125, 4500, [
    Landmark('Marché de Kintambo', 0.18, 3, true),
    Landmark('Palais de la Nation', 0.42, 1, false),
    Landmark('Cathédrale Notre-Dame du Congo', 0.68, 9, true),
    Landmark('Beach Ngobila', 0.88, 10, false),
  ]),
];

const lingala = [
  'Mbote ! (Bonjour !)',
  'Malamu ! (Bien !)',
  'Tala ! (Regarde !)',
  'Bokebi ! (Attention !)',
  'Zila moke (Attends un peu)',
  'Tokende ! (On y va !)',
  'Esengo ! (Joie !)',
  'Kobanga te ! (N\'aie pas peur !)',
  'Mbongo ya mafuta ! (Du carburant !)',
  'Bino nyonso, bókende ! (Tout le monde, avancez !)',
];

const stopNames = [
  'Victoire', 'Matete', 'Lemba Terminus', 'Kasa-Vubu', 'Rond-point Ngaba', 'UPN', 'Kintambo Magasin',
  'Gambela', 'Bandal', 'Yolo', 'Kalamu', 'Ngiri-Ngiri', 'Righini', 'Pigeon', 'Ndolo', 'Binza', 'Socimat', 'Mombele',
  'Cinquantenaire', 'Kingabwa', 'Lingwala', 'Bumbu', 'Selembao', 'Makala', 'Ngaliema', 'Mont-Ngafula', 'Delvaux', 'Lemba Foire',
];

class Driver {
  final String name, emoji;
  final double speed, handling, eco;
  final int cost;
  const Driver(this.name, this.emoji, this.speed, this.handling, this.eco, this.cost);
}

const allDrivers = [
  Driver('Papa Joseph', '👨🏿', 1.0, 1.0, 1.0, 0),
  Driver('Mama Béatrice', '👩🏿', 1.0, 1.35, 1.1, 400),
  Driver('Fiston Vitesse', '🧑🏿', 1.25, 1.0, 0.9, 900),
  Driver('Dieudonné Éco', '👴🏿', 1.0, 1.15, 1.4, 1500),
  Driver('Champion Pro', '😎', 1.3, 1.3, 1.3, 2800),
];

class Skin {
  final String name;
  final Color body, roof, stripe;
  final int kind, cost;
  const Skin(this.name, this.body, this.roof, this.stripe, this.kind, this.cost);
}

const allSkins = [
  Skin('Bleu Kin', Color(0xFF1E88E5), Color(0xFF64B5F6), Color(0xFFFFEB3B), 0, 0),
  Skin('Drapeau RDC 🇨🇩', Color(0xFF29B6F6), Color(0xFF4FC3F7), Color(0xFFE53935), 1, 800),
  Skin('Taxi-bus Jaune', Color(0xFFFFC107), Color(0xFFFFE082), Color(0xFF1565C0), 0, 1200),
  Skin('Vert Mbote', Color(0xFF2E7D32), Color(0xFF66BB6A), Color(0xFFFFEB3B), 0, 1800),
  Skin('Léopard', Color(0xFFFFB300), Color(0xFFFFCA28), Color(0xFF3E2723), 2, 3000),
];

const upNames = ['🛠 Moteur', '⛽ Réservoir', '🛡 Carrosserie'];
const upDesc = ['+28 de vitesse max / niveau', '+25% de carburant / niveau', '+25 PV / niveau'];
int upCost(int lvl) => 300 * (lvl + 1);

class Save {
  int money = 0, line = 0, driver = 0, trips = 0;
  Set<int> unl = {0}, hired = {0};
  List<int> up = [0, 0, 0];
  int skin = 0;
  Set<int> owned = {0};
  bool tuto = false;
  List<List<int>> board = [];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('bus');
      if (s == null) return;
      final m = jsonDecode(s) as Map<String, dynamic>;
      money = m['money']; line = m['line']; driver = m['driver']; trips = m['trips'];
      unl = Set<int>.from(m['unl']); hired = Set<int>.from(m['hired']);
      up = List<int>.from(m['up']);
      skin = m['skin'] ?? 0;
      owned = Set<int>.from(m['owned'] ?? [0]);
      tuto = m['tuto'] ?? false;
      board = ((m['board'] ?? []) as List).map((e) => List<int>.from(e)).toList();
    } catch (_) {}
  }

  Future<void> store() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('bus', jsonEncode({
        'money': money, 'line': line, 'driver': driver, 'trips': trips,
        'unl': unl.toList(), 'hired': hired.toList(), 'up': up,
        'skin': skin, 'owned': owned.toList(), 'tuto': tuto, 'board': board,
      }));
    } catch (_) {}
  }
}

final save = Save();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await save.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        title: 'Bus Kinshasa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: const Home(),
      );
}

// ───────────────────────── MONDE DU JEU ─────────────────────────

class Car {
  double lane, tl, y, v, w, h, swT;
  int type;
  Color col;
  bool hit = false;
  Car(this.lane, this.y, this.v, this.w, this.h, this.type, this.col)
      : tl = lane, swT = 1 + Random().nextDouble() * 3;
}

class Ped {
  double x, y, dir, panic = 0;
  Color col;
  int kind;
  bool gone = false;
  Ped(this.x, this.y, this.dir, this.col, [this.kind = 0]);
}

class Item {
  double lane, y;
  bool can, used = false, stall = false;
  Item(this.lane, this.y, this.can);
}

class Stop {
  double d;
  int wait;
  String name;
  bool done = false;
  Stop(this.d, this.wait, this.name);
}

class Pa {
  double x, y, vx, vy, life, size, max;
  int kind;
  String txt;
  Color col;
  Pa(this.x, this.y, this.vx, this.vy, this.life, this.size, this.kind, this.col, [this.txt = ''])
      : max = life;
}

class Boarder {
  double t = 0, off;
  Boarder(this.off);
}

class Zone {
  final int type;
  final double a, b;
  final String name;
  Zone(this.type, this.a, this.b, this.name);
}

class Check {
  double d;
  bool done = false, warned = false;
  Check(this.d);
}

class Mission {
  final String text;
  final int reward;
  final bool Function() check;
  bool done = false;
  Mission(this.text, this.reward, this.check);
}

class Sfx {
  static bool mute = false;
  static final Map<String, AudioPlayer> _p = {};
  static final AudioPlayer _music = AudioPlayer();
  static final AudioPlayer _rain = AudioPlayer();
  static bool _started = false, _rainOn = false;
  static String _cur = 'music';

  static Future<void> setMusic(String n) async {
    if (_cur == n) return;
    _cur = n;
    if (_started && !mute) await _playMusic();
  }

  static Future<void> play(String n, [double vol = 0.8]) async {
    if (mute) return;
    try {
      final p = _p.putIfAbsent(n, () => AudioPlayer());
      await p.stop();
      await p.play(AssetSource('$n.wav'), volume: vol);
    } catch (_) {}
  }

  static Future<void> _playMusic() async {
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.45);
      await _music.play(AssetSource('$_cur.wav'));
    } catch (_) {}
  }

  static Future<void> startMusic() async {
    if (_started) return;
    _started = true;
    if (!mute) await _playMusic();
  }

  static Future<void> rain(bool on) async {
    if (on == _rainOn) return;
    _rainOn = on;
    try {
      if (on && !mute) {
        await _rain.setReleaseMode(ReleaseMode.loop);
        await _rain.setVolume(0.35);
        await _rain.play(AssetSource('rain.wav'));
      } else {
        await _rain.stop();
      }
    } catch (_) {}
  }

  static Future<void> toggle() async {
    mute = !mute;
    try {
      if (mute) {
        await _music.pause();
        await _rain.pause();
      } else {
        await _playMusic();
        if (_rainOn) await _rain.resume();
      }
    } catch (_) {}
  }

  static Future<void> pauseAll() async {
    try {
      await _music.pause();
      await _rain.pause();
    } catch (_) {}
  }

  static Future<void> resumeAll() async {
    if (mute) return;
    try {
      await _music.resume();
      if (_rainOn) await _rain.resume();
    } catch (_) {}
  }
}

class World {
  final Line line;
  final Driver drv;
  final r = Random();
  Size size = Size.zero;
  double roadL = 0, roadW = 0, laneW = 0, busY = 0, bw = 0, bh = 0, topPad = 0;
  double busLane = 2, speed = 0;
  double maxSpeed, fuelMax, hpMax, handling;
  late double fuel, hp;
  int target = 2, pass = 0, earned = 0, payout = 0, carried = 0;
  double dist = 0, scrollY = 0, time = 0, spawnT = 1, pedT = 3, invul = 0, shake = 0;
  double boardT = 0, smokeT = 0, msgT = 0, lingT = 14;
  bool brake = false, jam = false;
  String msg = '';
  String? over;
  List<Car> cars = [];
  List<Ped> peds = [];
  List<Item> items = [];
  List<Stop> stops = [];
  List<Pa> pa = [];
  List<Boarder> boarders = [];
  List<List<double>> jams = [[0.28, 0.4], [0.62, 0.76]];
  int horns = 0, cans = 0, stopsFull = 0, missionBonus = 0;
  bool crashed = false, jamPassed = false, wasJam = false, rainOn = false, raining = false;
  double rs = 0, re = 0, tod0 = 0;
  late List<Mission> missions;
  List<Zone> zones = [];
  List<Check> checks = [];
  bool inMarket = false, inProtest = false, inFete = false;
  int checksOk = 0, rank = -1;
  int get fare => line.fare * (inFete ? 2 : 1);
  double get dark => ((((dist / line.len) + tod0 - 0.4) / 0.4).clamp(0.0, 1.0) * 0.7).toDouble();

  World(this.line, this.drv)
      : maxSpeed = (300 + 28 * save.up[0]) * drv.speed,
        fuelMax = 100.0 * (1 + 0.25 * save.up[1]),
        hpMax = 100.0 + 25 * save.up[2],
        handling = drv.handling {
    fuel = fuelMax;
    hp = hpMax;
    final n = 4 + (line.len / 1500).floor();
    final names = List<String>.from(stopNames)..shuffle(r);
    for (var i = 0; i < n; i++) {
      stops.add(Stop(line.len * (i + 1) / (n + 1), 6 + r.nextInt(7), names[i % names.length]));
    }
    if (line.dens > 1.5) jams.add([0.12, 0.2]);
    say('Mbote ! En route pour Kin la belle ! 🇨🇩');
    rainOn = r.nextDouble() < 0.4;
    rs = 0.15 + r.nextDouble() * 0.35;
    re = rs + 0.25 + r.nextDouble() * 0.2;
    tod0 = r.nextDouble() * 0.45;
    final pool = <Mission>[
      Mission('Transporte 12 passagers', 150, () => carried >= 12),
      Mission('Klaxonne 5 fois', 80, () => horns >= 5),
      Mission('Ramasse 2 bidons', 120, () => cans >= 2),
      Mission('Traverse un embouteillage', 150, () => jamPassed),
      Mission('Arrive sans accident', 250, () => over == 'win' && !crashed),
      Mission('Finis avec 50% de carburant', 200, () => over == 'win' && fuel >= fuelMax * 0.5),
      Mission('Remplis 2 arrêts', 150, () => stopsFull >= 2),
      Mission('Passe un contrôle de police', 100, () => checksOk >= 1),
    ];
    pool.shuffle(r);
    missions = pool.take(3).toList();
    for (final m in line.marks) {
      if (m.kind == 3) zones.add(Zone(0, m.at - 0.05, m.at + 0.05, m.name));
    }
    if (r.nextDouble() < 0.7) {
      final p = 0.2 + r.nextDouble() * 0.55;
      zones.add(Zone(1, p, p + 0.06, 'Manifestation'));
    }
    final fp = 0.1 + r.nextDouble() * 0.7;
    zones.add(Zone(2, fp, fp + 0.08, 'Fête du 30 Juin'));
    final nc = line.len > 2500 ? 2 : 1;
    for (var i = 0; i < nc; i++) {
      checks.add(Check(line.len * (0.2 + 0.3 * i + r.nextDouble() * 0.2)));
    }
  }

  void checkMissions() {
    for (final m in missions) {
      if (!m.done && m.check()) {
        m.done = true;
        missionBonus += m.reward;
        addText('🎯 +${m.reward}', size.width / 2, size.height * 0.45, Colors.amberAccent);
        say('Malamu ! Mission accomplie +${m.reward} FC');
        Sfx.play('win', 0.5);
      }
    }
  }

  void init(Size s, double pad) {
    size = s;
    topPad = pad;
    roadW = s.width * 0.68;
    roadL = (s.width - roadW) / 2;
    laneW = roadW / 4;
    busY = s.height * 0.7;
    bw = laneW * 0.72;
    bh = bw * 2.3;
  }

  double laneX(double l) => roadL + laneW * (l + 0.5);
  void say(String s) { msg = s; msgT = 1.8; }
  void addText(String t, double x, double y, Color col) => pa.add(Pa(x, y, 0, -60, 1.0, 16, 2, col, t));

  void moveLane(int d) {
    if (over != null) return;
    target = max(0, min(3, target + d));
  }

  void honk() {
    if (over != null) return;
    horns++;
    Sfx.play('horn', 0.7);
    addText('TUT TUT!', laneX(busLane), busY - bh / 2 - 10, Colors.orange);
    for (final p in peds) {
      if ((p.y - busY).abs() < 260) p.panic = 1.5;
    }
    for (final c in cars) {
      if (c.y < busY && c.y > busY - 380 && (c.lane - busLane).abs() < 0.7) {
        final opts = <double>[];
        for (final l in [c.lane.round() - 1, c.lane.round() + 1]) {
          if (l >= 0 && l <= 3) opts.add(l.toDouble());
        }
        if (opts.isNotEmpty) c.tl = opts[r.nextInt(opts.length)];
      }
    }
  }

  void sparks(double x, double y) {
    for (var i = 0; i < 10; i++) {
      pa.add(Pa(x + (r.nextDouble() - 0.5) * bw, y, (r.nextDouble() - 0.5) * 260,
          -r.nextDouble() * 200, 0.6, 5, 1, i % 2 == 0 ? Colors.yellow : Colors.deepOrange));
    }
  }

  void crash(Car c) {
    c.hit = true;
    crashed = true;
    Sfx.play('crash');
    invul = 1.0;
    shake = 0.45;
    speed *= 0.35;
    hp -= c.type == 3 ? 24 : (c.type == 2 ? 8 : 15);
    sparks(laneX(busLane), busY - bh / 2);
    addText('BAM!', laneX(busLane), busY - bh / 2 - 20, Colors.redAccent);
  }

  void spawn() {
    final recent = cars.where((c) => c.y < 40 && c.y > -320).length;
    if (recent >= 3) return;
    final lane = r.nextInt(4).toDouble();
    for (final c in cars) {
      if ((c.lane - lane).abs() < 0.8 && c.y < 120 && c.y > -300) return;
    }
    final x = r.nextDouble();
    if (inMarket && x < 0.5) {
      items.add(Item(r.nextBool() ? 0.0 : 3.0, -80, false)..stall = true);
      return;
    }
    if (x < 0.10) { items.add(Item(lane, -80, true)); return; }
    if (x < 0.22) { items.add(Item(lane, -80, false)); return; }
    final t = r.nextDouble();
    double w, h, v;
    int type;
    if (t < 0.45) { type = 0; w = laneW * 0.62; h = w * 1.9; v = 120 + r.nextDouble() * 80; }
    else if (t < 0.70) { type = 1; w = laneW * 0.7; h = w * 2.2; v = 110 + r.nextDouble() * 70; }
    else if (t < 0.85) { type = 2; w = laneW * 0.28; h = w * 2.6; v = 170 + r.nextDouble() * 80; }
    else { type = 3; w = laneW * 0.8; h = w * 2.7; v = 90 + r.nextDouble() * 40; }
    if (jam) v = 30 + r.nextDouble() * 50;
    cars.add(Car(lane, -h - 40, v, w, h, type, palette[r.nextInt(palette.length)]));
  }

  void finish(String how) {
    if (over != null) return;
    over = how;
    speed = 0;
    brake = false;
    final k = how == 'win' ? 1.0 : (how == 'quit' ? 0.7 : 0.5);
    var bonus = 0;
    if (how == 'win') bonus = (line.len * 0.4).round() + (hp / hpMax * 100).round();
    checkMissions();
    payout = (earned * k).round() + bonus + missionBonus;
    Sfx.rain(false);
    Sfx.play(how == 'win' ? 'win' : 'lose');
    save.money += payout;
    save.trips++;
    Sfx.setMusic('music');
    final entry = [payout, save.line, carried];
    save.board.add(entry);
    save.board.sort((a, b) => b[0].compareTo(a[0]));
    rank = save.board.indexOf(entry);
    if (save.board.length > 10) save.board = save.board.sublist(0, 10);
    if (rank >= 10) rank = -1;
    save.store();
  }

  void update(double dt) {
    time += dt;
    if (invul > 0) invul -= dt;
    if (shake > 0) shake -= dt;
    if (msgT > 0) msgT -= dt;
    lingT -= dt;
    if (lingT <= 0 && over == null) {
      lingT = 20 + r.nextDouble() * 12;
      if (msgT <= 0) say(lingala[r.nextInt(lingala.length)]);
    }
    for (final p in pa) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += (p.vy + (p.kind == 2 ? 0 : speed)) * dt;
    }
    pa.removeWhere((p) => p.life <= 0);
    if (over != null) return;

    final f = dist / line.len;
    jam = jams.any((j) => f > j[0] && f < j[1]);
    if (wasJam && !jam) jamPassed = true;
    wasJam = jam;
    final nr = rainOn && f > rs && f < re;
    if (nr != raining) {
      raining = nr;
      Sfx.rain(nr);
      if (nr) say('🌧 Il pleut : route glissante !');
    }
    inMarket = zones.any((z) => z.type == 0 && f > z.a && f < z.b);
    inProtest = zones.any((z) => z.type == 1 && f > z.a && f < z.b);
    final nf = zones.any((z) => z.type == 2 && f > z.a && f < z.b);
    if (nf != inFete) {
      inFete = nf;
      if (nf) {
        say('🇨🇩 Esengo ! Fête du 30 Juin, billets x2');
        Sfx.play('fanfare');
        Sfx.setMusic('chacha');
      } else {
        Sfx.setMusic('music');
      }
    }
    final cap = jam ? maxSpeed * 0.55 : maxSpeed;
    if (brake) {
      speed -= (raining ? 380 : 560) * dt;
    } else if (speed < cap) {
      speed += 170 * dt;
    } else {
      speed -= 120 * dt;
    }
    if (speed < 0) speed = 0;
    busLane += (target - busLane) * min(1.0, dt * 7 * handling * (raining ? 0.75 : 1.0));
    dist += speed * dt * 0.1;
    scrollY += speed * dt;
    fuel -= (0.9 * speed / maxSpeed + 0.12) / drv.eco * dt;
    if (fuel <= 0) { fuel = 0; finish('fuel'); return; }
    if (dist >= line.len) { finish('win'); return; }

    smokeT -= dt;
    if (smokeT <= 0) {
      smokeT = 0.07;
      pa.add(Pa(laneX(busLane) + (r.nextDouble() - 0.5) * 8, busY + bh / 2,
          (r.nextDouble() - 0.5) * 20, 30, 0.7, 5, 0, Colors.grey));
    }

    spawnT -= dt;
    if (spawnT <= 0) {
      final gap = (jam ? 150.0 : 340.0) / line.dens;
      spawnT = gap / max(speed, 140.0) * (0.7 + r.nextDouble() * 0.6);
      spawn();
    }
    pedT -= dt;
    if (pedT <= 0) {
      pedT = (jam || inMarket || inProtest || inFete ? 1.0 : 4.0) / line.dens * (0.6 + r.nextDouble() * 0.8);
      final left = r.nextBool();
      peds.add(Ped(left ? roadL - 12 : roadL + roadW + 12, -60, left ? 1 : -1,
          palette[r.nextInt(palette.length)], inProtest ? 1 : (inFete ? 2 : 0)));
    }

    for (final c in cars) {
      c.y += (speed - c.v) * dt;
      c.swT -= dt;
      if (c.swT <= 0) {
        c.swT = 1.5 + r.nextDouble() * 3;
        if ((c.type == 1 || c.type == 2) && r.nextDouble() < 0.6) {
          final l = c.tl + (r.nextBool() ? 1 : -1);
          if (l >= 0 && l <= 3) c.tl = l;
        }
      }
      c.lane += (c.tl - c.lane).clamp(-1.8 * dt, 1.8 * dt).toDouble();
      if (!c.hit && invul <= 0) {
        final dx = (laneX(c.lane) - laneX(busLane)).abs();
        final dy = (c.y - busY).abs();
        if (dx < (bw + c.w) / 2 * 0.9 && dy < (bh + c.h) / 2 * 0.92) crash(c);
      }
    }
    cars.removeWhere((c) => c.y > size.height + 260 || c.y < -500);

    for (final it in items) {
      it.y += speed * dt;
      if (it.used) continue;
      final dx = (laneX(it.lane) - laneX(busLane)).abs();
      final dy = (it.y - busY).abs();
      if (dx < (bw + laneW * 0.4) / 2 && dy < bh / 2 + 14) {
        if (it.can) {
          it.used = true;
          cans++;
          Sfx.play('pickup');
          fuel = min(fuelMax, fuel + 22);
          addText('+22 ⛽', laneX(busLane), busY - bh / 2 - 10, Colors.lightGreenAccent);
        } else if (invul <= 0 && speed > 20) {
          it.used = true;
          speed *= 0.5;
          hp -= it.stall ? 12 : 6;
          crashed = true;
          Sfx.play('crash', 0.5);
          shake = 0.25;
          addText(it.stall ? 'Bokebi ! Étal renversé' : 'Aïe, nid-de-poule !', laneX(busLane), busY - bh / 2 - 10, Colors.orangeAccent);
        }
      }
    }
    items.removeWhere((i) => i.y > size.height + 100);

    for (final p in peds) {
      p.y += speed * dt;
      if (p.panic > 0) p.panic -= dt;
      p.x += p.dir * ((p.kind == 1 ? 32 : 50) + (p.panic > 0 ? 90 : 0)) * dt;
      if (!p.gone && invul <= 0) {
        final bx = laneX(busLane);
        if ((p.x - bx).abs() < bw / 2 + 8 && (p.y - busY).abs() < bh / 2 + 10) {
          p.gone = true;
          hp -= 30;
          crashed = true;
          Sfx.play('crash');
          invul = 1.0;
          shake = 0.5;
          speed *= 0.2;
          sparks(bx, busY - bh / 2);
          addText('AÏE ! Piéton !', bx, busY - bh / 2 - 20, Colors.redAccent);
        }
      }
    }
    peds.removeWhere((p) =>
        p.gone || p.y > size.height + 80 || p.x < roadL - 60 || p.x > roadL + roadW + 60);

    boardT -= dt;
    for (final s in stops) {
      if (s.done) continue;
      final sy = busY - (s.d - dist) * 10;
      if ((sy - busY).abs() < 80 && (busLane - 3).abs() < 0.35 && speed < 45) {
        if (pass >= 20 && s.wait > 0) {
          say('Bus plein !');
        } else if (boardT <= 0 && s.wait > 0) {
          boardT = 0.3;
          Sfx.play('coin', 0.5);
          s.wait--;
          pass++;
          carried++;
          earned += fare;
          boarders.add(Boarder((r.nextDouble() - 0.5) * 50));
          addText('+$fare FC', laneX(busLane) + bw / 2 + 24, busY, Colors.lightGreenAccent);
          if (s.wait == 0) {
            s.done = true;
            stopsFull++;
            pass = (pass * 0.6).floor();
            say('Malamu ! Arrêt terminé ✔');
          }
        }
      }
      if (sy > size.height + 60 && !s.done) {
        s.done = true;
        say('Arrêt raté ! Zila moke…');
      }
    }
    for (final ck in checks) {
      final sy = busY - (ck.d - dist) * 10;
      if (!ck.warned && sy > busY - 330) {
        ck.warned = true;
        Sfx.play('whistle', 0.6);
        say('👮 Bokebi ! Contrôle de police');
      }
      if (!ck.done && sy > busY - 15) {
        ck.done = true;
        if (speed > 70) {
          final fine = min(earned, 80);
          earned -= fine;
          Sfx.play('whistle');
          say('👮 Amende ! -$fine FC');
          addText('-$fine FC', laneX(busLane), busY - bh / 2 - 10, Colors.redAccent);
        } else {
          checksOk++;
          say('👮 Contrôle OK ✔');
        }
      }
    }
    for (final b in boarders) {
      b.t += dt / 0.5;
    }
    boarders.removeWhere((b) => b.t >= 1);

    if (hp <= 0) finish('wreck');
    checkMissions();
  }
}

// ───────────────────────── DESSIN DU JEU ─────────────────────────

const bcols = [
  Color(0xFFEF9A9A), Color(0xFFFFCC80), Color(0xFFA5D6A7), Color(0xFF90CAF9),
  Color(0xFFCE93D8), Color(0xFFFFF59D), Color(0xFFBCAAA4),
];

class GamePainter extends CustomPainter {
  final World w;
  final AnimationController ac;
  GamePainter(this.w, this.ac) : super(repaint: ac);
  final ol = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..color = const Color(0xFF212121);

  void txt(Canvas c, String s, double x, double y, double fs, Color col,
      {bool left = false, double alpha = 1}) {
    final tp = TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w900, color: col.withOpacity(alpha))),
        textDirection: TextDirection.ltr)
      ..layout();
    final tp2 = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontSize: fs,
                fontWeight: FontWeight.w900,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 4
                  ..color = Colors.black.withOpacity(alpha))),
        textDirection: TextDirection.ltr)
      ..layout();
    final dx = left ? x : x - tp.width / 2;
    tp2.paint(c, Offset(dx, y - tp.height / 2));
    tp.paint(c, Offset(dx, y - tp.height / 2));
  }

  void body(Canvas c, double cx, double cy, double bw, double bh, Color col, double rad) {
    final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: bw, height: bh), Radius.circular(rad));
    c.drawRRect(rr.shift(const Offset(3, 4)), Paint()..color = Colors.black26);
    c.drawRRect(rr, Paint()..color = col);
    c.drawRRect(rr, ol);
  }

  void person(Canvas c, double x, double y, Color col, double sw, {bool basket = false, int kind = 0}) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y + 6), width: 14, height: 6), Paint()..color = Colors.black26);
    final lp = Paint()..color = const Color(0xFF3E2723)..strokeWidth = 3;
    c.drawLine(Offset(x - 3, y + 3), Offset(x - 3 + sw, y + 9), lp);
    c.drawLine(Offset(x + 3, y + 3), Offset(x + 3 - sw, y + 9), lp);
    final ap = Paint()..color = const Color(0xFF5D4037)..strokeWidth = 2.5;
    c.drawLine(Offset(x - 6, y - 5), Offset(x - 7 - sw * 0.6, y + 2), ap);
    c.drawLine(Offset(x + 6, y - 5), Offset(x + 7 + sw * 0.6, y + 2), ap);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y - 2), width: 11, height: 14), const Radius.circular(4)),
        Paint()..color = col);
    c.drawCircle(Offset(x, y - 12), 6, Paint()..color = const Color(0xFF5D4037));
    c.drawArc(Rect.fromCircle(center: Offset(x, y - 13), radius: 6), pi, pi, true, Paint()..color = const Color(0xFF212121));
    c.drawCircle(Offset(x - 2, y - 12), 1.2, Paint()..color = Colors.white);
    c.drawCircle(Offset(x + 2, y - 12), 1.2, Paint()..color = Colors.white);
    if (basket) {
      c.drawOval(Rect.fromCenter(center: Offset(x, y - 20), width: 15, height: 6), Paint()..color = const Color(0xFFFFA726));
      c.drawOval(Rect.fromCenter(center: Offset(x, y - 20), width: 15, height: 6), ol);
    }
    if (kind == 1) {
      c.drawLine(Offset(x + 7, y - 4), Offset(x + 7, y - 30), Paint()..color = const Color(0xFF795548)..strokeWidth = 2);
      c.drawRect(Rect.fromLTWH(x - 3, y - 36, 22, 12), Paint()..color = Colors.white);
      c.drawRect(Rect.fromLTWH(x - 3, y - 36, 22, 12), Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.red);
    } else if (kind == 2) {
      c.drawLine(Offset(x + 7, y - 4), Offset(x + 7, y - 28), Paint()..color = const Color(0xFF795548)..strokeWidth = 2);
      c.drawRect(Rect.fromLTWH(x + 7, y - 28, 16, 5), Paint()..color = const Color(0xFF29B6F6));
      c.drawRect(Rect.fromLTWH(x + 7, y - 23, 16, 4), Paint()..color = const Color(0xFFFFEB3B));
      c.drawRect(Rect.fromLTWH(x + 7, y - 19, 16, 4), Paint()..color = const Color(0xFFE53935));
    }
  }

  void drawCar(Canvas c, Car k) {
    c.save();
    c.translate(w.laneX(k.lane), k.y);
    c.rotate((k.tl - k.lane) * 0.25);
    final cw = k.w, ch = k.h;
    final glass = Paint()..color = const Color(0xFF81D4FA);
    final tail = Paint()..color = Colors.redAccent;
    final head = Paint()..color = Colors.yellowAccent;
    if (k.type == 0) {
      body(c, 0, 0, cw, ch, k.col, 10);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -ch * 0.12), width: cw * 0.78, height: ch * 0.22), const Radius.circular(5)), glass);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, ch * 0.26), width: cw * 0.7, height: ch * 0.14), const Radius.circular(4)), glass);
    } else if (k.type == 1) {
      body(c, 0, 0, cw, ch, const Color(0xFFFFC107), 9);
      c.drawRect(Rect.fromCenter(center: Offset(0, ch * 0.1), width: cw * 0.96, height: ch * 0.13), Paint()..color = const Color(0xFF1565C0));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -ch * 0.3), width: cw * 0.76, height: ch * 0.16), const Radius.circular(5)), glass);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, ch * 0.3), width: cw * 0.6, height: ch * 0.2), const Radius.circular(3)), Paint()..color = const Color(0xFF8D6E63));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, ch * 0.3), width: cw * 0.6, height: ch * 0.2), const Radius.circular(3)), ol);
    } else if (k.type == 2) {
      body(c, 0, 0, cw, ch, const Color(0xFF37474F), 5);
      c.drawOval(Rect.fromCenter(center: Offset(0, ch * 0.05), width: cw * 1.9, height: cw * 1.1), Paint()..color = k.col);
      c.drawOval(Rect.fromCenter(center: Offset(0, ch * 0.05), width: cw * 1.9, height: cw * 1.1), ol);
      c.drawCircle(Offset(0, -ch * 0.08), cw * 0.6, Paint()..color = k.col);
      c.drawCircle(Offset(0, -ch * 0.08), cw * 0.6, ol);
    } else {
      body(c, 0, ch * 0.12, cw, ch * 0.74, const Color(0xFFECEFF1), 6);
      c.drawRect(Rect.fromCenter(center: Offset(0, ch * 0.12), width: cw * 0.9, height: ch * 0.1), Paint()..color = Colors.redAccent);
      body(c, 0, -ch * 0.38, cw * 0.9, ch * 0.24, k.col, 8);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -ch * 0.4), width: cw * 0.7, height: ch * 0.08), const Radius.circular(3)), glass);
    }
    if (k.type != 2) {
      final dk = Paint()..color = const Color(0xFF212121);
      for (final sx in [-1.0, 1.0]) {
        for (final sy in [-0.3, 0.3]) {
          c.drawRect(Rect.fromCenter(center: Offset(sx * cw / 2, sy * ch), width: 4, height: ch * 0.16), dk);
        }
      }
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-cw * 0.4, -ch * 0.44, cw * 0.28, ch * 0.88), const Radius.circular(6)), Paint()..color = Colors.white.withOpacity(0.15));
      c.drawCircle(Offset(-cw / 2 - 3, -ch * 0.2), 2.5, dk);
      c.drawCircle(Offset(cw / 2 + 3, -ch * 0.2), 2.5, dk);
      if (k.type == 1) body(c, 0, -ch * 0.02, cw * 0.4, ch * 0.07, Colors.white, 3);
    }
    if (k.type != 2) {
      c.drawCircle(Offset(-cw * 0.3, -ch / 2 + 3), 3, head);
      c.drawCircle(Offset(cw * 0.3, -ch / 2 + 3), 3, head);
    }
    c.drawRect(Rect.fromCenter(center: Offset(-cw * 0.3, ch / 2 - 2), width: 5, height: 3), tail);
    c.drawRect(Rect.fromCenter(center: Offset(cw * 0.3, ch / 2 - 2), width: 5, height: 3), tail);
    c.restore();
  }

  void drawBus(Canvas c) {
    if (w.invul > 0 && (w.invul * 14).floor() % 2 == 0) return;
    final x = w.laneX(w.busLane);
    final y = w.busY + (w.speed > 5 ? sin(w.time * 30) * 1.2 : 0);
    final bw = w.bw, bh = w.bh;
    c.save();
    c.translate(x, y);
    c.rotate((w.target - w.busLane) * 0.12);
    final wp = Paint()..color = const Color(0xFF212121);
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-0.3, 0.3]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(sx * bw / 2, sy * bh), width: 8, height: 22), const Radius.circular(3)), wp);
      }
    }
    final sk = allSkins[save.skin];
    body(c, 0, 0, bw, bh, sk.body, 14);
    body(c, 0, bh * 0.04, bw * 0.8, bh * 0.62, sk.roof, 8);
    c.drawRect(Rect.fromCenter(center: Offset(0, bh * 0.04), width: bw * 0.8, height: 10), Paint()..color = sk.stripe);
    if (sk.kind == 1) {
      final yb = Path()
        ..moveTo(-bw * 0.4, bh * 0.3)
        ..lineTo(-bw * 0.4, bh * 0.16)
        ..lineTo(bw * 0.4, -bh * 0.2)
        ..lineTo(bw * 0.4, -bh * 0.06)
        ..close();
      c.drawPath(yb, Paint()..color = const Color(0xFFFFEB3B));
      final rb = Path()
        ..moveTo(-bw * 0.4, bh * 0.27)
        ..lineTo(-bw * 0.4, bh * 0.19)
        ..lineTo(bw * 0.4, -bh * 0.17)
        ..lineTo(bw * 0.4, -bh * 0.09)
        ..close();
      c.drawPath(rb, Paint()..color = const Color(0xFFE53935));
      txt(c, '★', -bw * 0.25, -bh * 0.28, 16, const Color(0xFFFFEB3B));
    } else if (sk.kind == 2) {
      for (final q in [[-0.2, -0.25], [0.18, -0.15], [-0.15, 0.05], [0.2, 0.12], [-0.2, 0.3], [0.1, 0.34]]) {
        c.drawCircle(Offset(bw * q[0], bh * q[1]), 5, Paint()..color = const Color(0xFF3E2723));
      }
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -bh * 0.38), width: bw * 0.8, height: bh * 0.12), const Radius.circular(6)), Paint()..color = const Color(0xFFB3E5FC));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -bh * 0.38), width: bw * 0.8, height: bh * 0.12), const Radius.circular(6)), ol);
    c.drawRect(Rect.fromCenter(center: Offset(0, -bh * 0.18), width: bw * 0.4, height: 8), Paint()..color = Colors.white70);
    c.drawRect(Rect.fromCenter(center: Offset(0, bh * 0.26), width: bw * 0.4, height: 8), Paint()..color = Colors.white70);
    c.drawCircle(Offset(-bw / 2 - 5, -bh * 0.36), 4, Paint()..color = const Color(0xFF212121));
    c.drawCircle(Offset(bw / 2 + 5, -bh * 0.36), 4, Paint()..color = const Color(0xFF212121));
    for (final ay in [-0.2, 0.28]) {
      body(c, 0, bh * ay, bw * 0.42, bh * 0.1, const Color(0xFFECEFF1), 5);
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-bw * 0.46, -bh * 0.45, bw * 0.18, bh * 0.9), const Radius.circular(8)), Paint()..color = Colors.white.withOpacity(0.12));
    c.save();
    c.rotate(-pi / 2);
    txt(c, 'KIN BUS', 0, 0, 12, Colors.white);
    c.restore();
    c.drawCircle(Offset(-bw * 0.32, -bh / 2 + 5), 4, Paint()..color = Colors.yellowAccent);
    c.drawCircle(Offset(bw * 0.32, -bh / 2 + 5), 4, Paint()..color = Colors.yellowAccent);
    c.drawRect(Rect.fromCenter(center: Offset(-bw * 0.3, bh / 2 - 3), width: 8, height: 4), Paint()..color = Colors.redAccent);
    c.drawRect(Rect.fromCenter(center: Offset(bw * 0.3, bh / 2 - 3), width: 8, height: 4), Paint()..color = Colors.redAccent);
    final dl = w.target - w.busLane;
    if (dl.abs() > 0.15 && (w.time * 10).floor() % 2 == 0) {
      final sx = dl > 0 ? bw / 2 : -bw / 2;
      c.drawCircle(Offset(sx, -bh * 0.44), 4, Paint()..color = Colors.orange);
      c.drawCircle(Offset(sx, bh * 0.44), 4, Paint()..color = Colors.orange);
    }
    c.restore();
  }

  void sideBlock(Canvas c, Size z, bool left) {
    final edge = left ? w.roadL - 30 : w.roadL + w.roadW + 30;
    c.drawRect(
        left ? Rect.fromLTRB(0, 0, edge, z.height) : Rect.fromLTRB(edge, 0, z.width, z.height),
        Paint()..color = const Color(0xFF9E9E9E));
    final off = w.scrollY % 140;
    final base = (w.scrollY / 140).floor();
    for (var k = -1; k < z.height / 140 + 2; k++) {
      final sy = k * 140 + off;
      final n = base - k;
      final hs = ((n * 73856093) ^ (left ? 19349663 : 83492791)) & 0x7fffffff;
      final bwid = 40.0 + hs % 50;
      final col = bcols[hs % bcols.length];
      final rect = left
          ? Rect.fromLTWH(edge - bwid, sy + 8, bwid, 124)
          : Rect.fromLTWH(edge, sy + 8, bwid, 124);
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      c.drawRRect(rr.shift(const Offset(3, 4)), Paint()..color = Colors.black26);
      c.drawRRect(rr, Paint()..color = col);
      c.drawRRect(rr, ol);
      c.drawRect(Rect.fromCenter(center: rect.center, width: 18, height: 14), Paint()..color = Colors.white70);
      c.drawRect(Rect.fromCenter(center: rect.center + const Offset(0, 36), width: 12, height: 10), Paint()..color = Colors.white54);
      final ax = left ? rect.right - 8 : rect.left;
      for (var q = 0; q < 6; q++) {
        c.drawRect(Rect.fromLTWH(ax, rect.top + 14 + q * 16, 8, 16), Paint()..color = q.isEven ? Colors.redAccent : Colors.white);
      }
      if (hs % 4 == 1) {
        final tc = rect.center + Offset(left ? -10 : 10, -34);
        c.drawCircle(tc, 9, Paint()..color = const Color(0xFF455A64));
        c.drawCircle(tc, 9, ol);
      }
      if (hs % 3 == 0) {
        final tx = left ? w.roadL - 15 : w.roadL + w.roadW + 15;
        c.drawCircle(Offset(tx, sy + 70), 11, Paint()..color = const Color(0xFF2E7D32));
        c.drawCircle(Offset(tx, sy + 70), 4, Paint()..color = const Color(0xFF1B5E20));
      }
    }
    final pave = left
        ? Rect.fromLTRB(w.roadL - 30, 0, w.roadL, z.height)
        : Rect.fromLTRB(w.roadL + w.roadW, 0, w.roadL + w.roadW + 30, z.height);
    c.drawRect(pave, Paint()..color = const Color(0xFFCFD8DC));
  }

  String wrapName(String s) {
    if (s.length <= 16) return s;
    final mid = s.length ~/ 2;
    var best = -1;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == ' ' && (best < 0 || (i - mid).abs() < (best - mid).abs())) best = i;
    }
    return best < 0 ? s : '${s.substring(0, best)}\n${s.substring(best + 1)}';
  }

  void landmarks(Canvas c, Size z) {
    for (final m in w.line.marks) {
      if (m.kind == 0) continue;
      final sy = w.busY - (m.at * w.line.len - w.dist) * 10;
      if (sy < -200 || sy > z.height + 200) continue;
      final ex = m.left ? w.roadL - 30 : w.roadL + w.roadW + 30;
      c.save();
      c.translate(ex, sy);
      if (m.left) c.scale(-1, 1);
      lm(c, m.kind);
      c.restore();
      final tx = (m.left ? ex - 55 : ex + 55).clamp(50.0, z.width - 50.0).toDouble();
      final parts = wrapName(m.name).split('\n');
      for (var i = 0; i < parts.length; i++) {
        txt(c, parts[i], tx, sy - 104 + i * 11, 10, Colors.white);
      }
    }
  }

  void lm(Canvas c, int kind) {
    switch (kind) {
      case 1:
        body(c, 50, 0, 100, 150, const Color(0xFFECEFF1), 6);
        for (var i = 0; i < 6; i++) {
          c.drawRect(Rect.fromLTWH(6 + i * 14.0, -70, 6, 140), Paint()..color = const Color(0xFFB0BEC5));
        }
        c.drawCircle(const Offset(50, 0), 26, Paint()..color = const Color(0xFF78909C));
        c.drawCircle(const Offset(50, 0), 26, ol);
        c.drawCircle(const Offset(50, 0), 10, Paint()..color = const Color(0xFFFFD54F));
        c.drawLine(const Offset(14, -64), const Offset(14, -98), Paint()..color = Colors.black87..strokeWidth = 2);
        c.drawRect(const Rect.fromLTWH(14, -98, 22, 14), Paint()..color = const Color(0xFF29B6F6));
        c.drawRect(const Rect.fromLTWH(14, -92, 22, 4), Paint()..color = const Color(0xFFE53935));
        break;
      case 2:
        c.drawCircle(const Offset(40, 0), 34, Paint()..color = const Color(0xFF8BC34A));
        c.drawCircle(const Offset(40, 0), 34, ol);
        body(c, 40, 0, 26, 26, const Color(0xFF9E9E9E), 3);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, -18, 12, 28), const Radius.circular(5)), Paint()..color = const Color(0xFF6D4C41));
        c.drawCircle(const Offset(40, -22), 6, Paint()..color = const Color(0xFF6D4C41));
        c.drawLine(const Offset(46, -12), const Offset(54, -30), Paint()..color = const Color(0xFF6D4C41)..strokeWidth = 4);
        break;
      case 3:
        for (var i = 0; i < 4; i++) {
          final y = -60.0 + i * 38;
          c.drawRect(Rect.fromLTWH(10, y, 60, 22), Paint()..color = const Color(0xFF8D6E63));
          c.drawCircle(Offset(40, y + 11), 20, Paint()..color = palette[(i * 2 + 1) % palette.length]);
          c.drawCircle(Offset(40, y + 11), 20, ol);
          for (var j = 0; j < 3; j++) {
            c.drawCircle(Offset(18.0 + j * 9, y + 30), 4, Paint()..color = const Color(0xFF5D4037));
          }
        }
        break;
      case 4:
        body(c, 45, 0, 90, 130, const Color(0xFFFFF8E1), 6);
        c.drawRect(const Rect.fromLTWH(38, -52, 14, 36), Paint()..color = const Color(0xFF1565C0));
        c.drawRect(const Rect.fromLTWH(43, -68, 4, 28), Paint()..color = const Color(0xFFFFD54F));
        c.drawRect(const Rect.fromLTWH(34, -60, 22, 4), Paint()..color = const Color(0xFFFFD54F));
        for (var i = 0; i < 5; i++) {
          person(c, 12 + i * 8.0, 54, Colors.white, 0);
        }
        break;
      case 5:
        body(c, 40, 0, 70, 70, const Color(0xFF29B6F6), 6);
        body(c, 40, 0, 44, 44, const Color(0xFFFFEB3B), 4);
        body(c, 40, 0, 26, 26, const Color(0xFFE53935), 3);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(33, -26, 14, 30), const Radius.circular(5)), Paint()..color = const Color(0xFF263238));
        c.drawCircle(const Offset(40, -30), 6, Paint()..color = const Color(0xFF5D4037));
        for (var i = 0; i < 8; i++) {
          c.drawCircle(Offset(12.0 + i * 8, 44), 3, Paint()..color = palette[i % palette.length]);
        }
        break;
      case 6:
        c.drawOval(const Rect.fromLTWH(-10, -85, 120, 170), Paint()..color = const Color(0xFFB0BEC5));
        c.drawOval(const Rect.fromLTWH(-10, -85, 120, 170), ol);
        c.drawOval(const Rect.fromLTWH(10, -62, 80, 124), Paint()..color = const Color(0xFFD7CCC8));
        c.drawOval(const Rect.fromLTWH(20, -52, 60, 104), Paint()..color = const Color(0xFF43A047));
        c.drawLine(const Offset(20, 0), const Offset(80, 0), Paint()..color = Colors.white70..strokeWidth = 2);
        break;
      case 7:
        body(c, 40, -50, 80, 50, const Color(0xFFCFD8DC), 6);
        c.drawRect(const Rect.fromLTWH(10, -62, 60, 10), Paint()..color = const Color(0xFF81D4FA));
        c.drawPath(
            Path()
              ..moveTo(41, 40)
              ..lineTo(-10, 60)
              ..lineTo(-10, 68)
              ..lineTo(41, 62)
              ..lineTo(92, 68)
              ..lineTo(92, 60)
              ..close(),
            Paint()..color = const Color(0xFFECEFF1));
        c.drawOval(const Rect.fromLTWH(32, 5, 18, 90), Paint()..color = Colors.white);
        c.drawOval(const Rect.fromLTWH(32, 5, 18, 90), ol);
        c.drawRect(const Rect.fromLTWH(37, 84, 8, 14), Paint()..color = const Color(0xFFE53935));
        break;
      case 8:
        body(c, 45, 0, 90, 110, Colors.white, 6);
        c.drawRect(const Rect.fromLTWH(0, -55, 90, 26), Paint()..color = const Color(0xFFD32F2F));
        for (var i = 0; i < 6; i++) {
          c.drawRect(Rect.fromLTWH(i * 15.0, 20, 15, 14), Paint()..color = i.isEven ? Colors.redAccent : Colors.white);
        }
        c.drawRect(const Rect.fromLTWH(6, 38, 22, 10), Paint()..color = const Color(0xFF90A4AE));
        break;
      case 9:
        body(c, 40, 0, 84, 120, const Color(0xFFEFEBE9), 4);
        for (final tx in [14.0, 66.0]) {
          body(c, tx, -48, 22, 56, const Color(0xFFD7CCC8), 3);
          c.drawPath(
              Path()
                ..moveTo(tx - 12, -76)
                ..lineTo(tx + 12, -76)
                ..lineTo(tx, -100)
                ..close(),
              Paint()..color = const Color(0xFF5D4037));
        }
        c.drawRect(const Rect.fromLTWH(37, -62, 6, 26), Paint()..color = const Color(0xFF1565C0));
        c.drawRect(const Rect.fromLTWH(30, -54, 20, 6), Paint()..color = const Color(0xFF1565C0));
        break;
      case 10:
        c.drawRect(const Rect.fromLTWH(-30, -70, 130, 140), Paint()..color = const Color(0xFF0288D1));
        c.drawRect(const Rect.fromLTWH(-30, -70, 130, 140), ol);
        body(c, 40, -10, 70, 22, const Color(0xFF8D6E63), 4);
        body(c, 40, -24, 30, 14, const Color(0xFFFFF3E0), 3);
        c.drawLine(const Offset(40, -31), const Offset(40, -50), Paint()..color = Colors.black87..strokeWidth = 2);
        c.drawRect(const Rect.fromLTWH(40, -50, 14, 8), Paint()..color = const Color(0xFF29B6F6));
        for (var i = 0; i < 4; i++) {
          c.drawArc(Rect.fromLTWH(-20.0 + i * 30, 30, 24, 10), pi, pi, false,
              Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white70);
        }
        break;
      case 11:
        c.drawPath(
            Path()
              ..moveTo(-6, 54)
              ..lineTo(40, -54)
              ..lineTo(86, 54)
              ..close(),
            Paint()..color = const Color(0xFFF5F5F5));
        c.drawPath(
            Path()
              ..moveTo(-6, 54)
              ..lineTo(40, -54)
              ..lineTo(86, 54)
              ..close(),
            ol);
        c.drawRect(const Rect.fromLTWH(30, 20, 20, 34), Paint()..color = const Color(0xFF455A64));
        c.drawRect(const Rect.fromLTWH(36, -90, 3, 36), Paint()..color = Colors.black87);
        c.drawRect(const Rect.fromLTWH(39, -90, 20, 12), Paint()..color = const Color(0xFF29B6F6));
        c.drawRect(const Rect.fromLTWH(39, -85, 20, 3), Paint()..color = const Color(0xFFE53935));
        break;
      default:
        break;
    }
  }

  void overpass(Canvas c, Size z) {
    for (final m in w.line.marks) {
      if (m.kind != 0) continue;
      final sy = w.busY - (m.at * w.line.len - w.dist) * 10;
      if (sy < -120 || sy > z.height + 120) continue;
      final deck = Rect.fromLTWH(-20, sy - 50, z.width + 40, 90);
      c.drawRect(deck.shift(const Offset(0, 14)), Paint()..color = Colors.black.withOpacity(0.28));
      c.drawRect(deck, Paint()..color = const Color(0xFF607D8B).withOpacity(0.6));
      c.drawRect(Rect.fromLTWH(-20, sy - 50, z.width + 40, 8), Paint()..color = const Color(0xFF37474F));
      c.drawRect(Rect.fromLTWH(-20, sy + 32, z.width + 40, 8), Paint()..color = const Color(0xFF37474F));
      for (double x = 0; x < z.width; x += 40) {
        c.drawRect(Rect.fromLTWH(x, sy - 6, 22, 4), Paint()..color = Colors.white54);
      }
      for (final px in [w.roadL - 36, w.roadL + w.roadW + 36]) {
        body(c, px, sy - 5, 22, 70, const Color(0xFF455A64), 4);
      }
      txt(c, 'ÉCHANGEUR DE LIMETE', z.width / 2, sy - 22, 11, Colors.white);
    }
  }

  void fete(Canvas c, Size z) {
    const cols = [Color(0xFF29B6F6), Color(0xFFFFEB3B), Color(0xFFE53935)];
    for (final sx in [w.roadL - 4, w.roadL + w.roadW + 4]) {
      for (var i = 0; i < 14; i++) {
        final y = (i * 56.0 + w.scrollY) % (z.height + 60) - 30;
        c.drawPath(
            Path()
              ..moveTo(sx - 7, y)
              ..lineTo(sx + 7, y)
              ..lineTo(sx, y + 16)
              ..close(),
            Paint()..color = cols[i % 3]);
      }
    }
    for (var i = 0; i < 26; i++) {
      c.drawCircle(Offset((i * 47.0 + 20 * sin(w.time * 3 + i)) % z.width, (i * 31.0 + w.time * 110) % z.height), 3.5, Paint()..color = cols[i % 3]);
    }
  }

  void bar(Canvas c, double x, double y, double wd, double h, double f, Color col, String icon) {
    txt(c, icon, x, y + h / 2, 15, Colors.white, left: true);
    final bx = x + 24, bwid = wd - 24;
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(bx, y, bwid, h), const Radius.circular(6));
    c.drawRRect(rr, Paint()..color = Colors.black54);
    final fw = max(0.0, bwid * f.clamp(0.0, 1.0));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, y, fw, h), const Radius.circular(6)), Paint()..color = col);
    c.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.black87);
  }

  @override
  void paint(Canvas c, Size z) {
    c.save();
    if (w.shake > 0) c.translate(sin(w.time * 60) * w.shake * 14, cos(w.time * 55) * w.shake * 10);
    sideBlock(c, z, true);
    sideBlock(c, z, false);
    landmarks(c, z);
    final road = Rect.fromLTWH(w.roadL, -20, w.roadW, z.height + 40);
    c.drawRect(road, Paint()..color = const Color(0xFF4A4A4A));
    final dash = Paint()..color = Colors.white.withOpacity(0.8);
    final off = w.scrollY % 80;
    for (var i = 1; i < 4; i++) {
      final x = w.roadL + w.laneW * i;
      for (double y = -80 + off; y < z.height + 80; y += 80) {
        c.drawRect(Rect.fromLTWH(x - 2, y, 4, 40), dash);
      }
    }
    final zy = w.scrollY % 2400 - 60;
    if (zy < z.height + 60) {
      final zw = (w.roadW - 16) / 18;
      for (var q = 0; q < 9; q++) {
        c.drawRect(Rect.fromLTWH(w.roadL + 8 + q * 2 * zw, zy, zw, 46), Paint()..color = Colors.white.withOpacity(0.75));
      }
    }
    c.drawRect(Rect.fromLTWH(w.roadL + 2, 0, 3, z.height), Paint()..color = const Color(0xFFFFEB3B));
    c.drawRect(Rect.fromLTWH(w.roadL + w.roadW - 5, 0, 3, z.height), Paint()..color = const Color(0xFFFFEB3B));
    if (w.jam) {
      c.drawRect(road, Paint()..color = Colors.red.withOpacity(0.07 + 0.05 * sin(w.time * 5)));
    }
    final rx = w.roadL + w.roadW + 15;
    for (final s in w.stops) {
      final sy = w.busY - (s.d - w.dist) * 10;
      if (sy < -150 || sy > z.height + 150) continue;
      final zone = Rect.fromCenter(center: Offset(w.laneX(3), sy), width: w.laneW * 0.9, height: 110);
      c.drawRect(zone, Paint()..color = Colors.yellow.withOpacity(s.done ? 0.08 : 0.28));
      c.drawRect(zone, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.yellow.withOpacity(s.done ? 0.3 : 1));
      body(c, rx + 6, sy, 18, 70, const Color(0xFF1565C0), 4);
      txt(c, s.name, rx - 6, sy - 44, 9, Colors.white);
      if (!s.done) {
        for (var i = 0; i < min(s.wait, 8); i++) {
          person(c, rx - 4 + (i % 2) * 9, sy - 26 + i * 7, palette[(i + s.wait) % palette.length], sin(w.time * 6 + i) * 1.5);
        }
      }
    }
    for (final it in w.items) {
      final x = w.laneX(it.lane);
      if (it.can && !it.used) {
        c.drawCircle(Offset(x, it.y), 20 + 3 * sin(w.time * 6), Paint()..color = Colors.yellow.withOpacity(0.3));
        body(c, x, it.y, 16, 22, const Color(0xFFD32F2F), 4);
        c.drawRect(Rect.fromCenter(center: Offset(x, it.y - 12), width: 8, height: 5), Paint()..color = Colors.yellow);
      } else if (it.stall) {
        c.drawRect(Rect.fromCenter(center: Offset(x, it.y + 6), width: w.laneW * 0.6, height: 26), Paint()..color = const Color(0xFF8D6E63));
        c.drawRect(Rect.fromCenter(center: Offset(x, it.y + 6), width: w.laneW * 0.6, height: 26), ol);
        c.drawCircle(Offset(x, it.y - 4), 20, Paint()..color = palette[(it.y / 90).floor().abs() % palette.length]);
        c.drawCircle(Offset(x, it.y - 4), 20, ol);
        for (var q = 0; q < 3; q++) {
          c.drawCircle(Offset(x - 10.0 + q * 10, it.y + 10), 4, Paint()..color = palette[(q + 2) % palette.length]);
        }
      } else if (!it.can) {
        c.drawOval(Rect.fromCenter(center: Offset(x, it.y), width: w.laneW * 0.5, height: 22), Paint()..color = const Color(0xFF212121));
        c.drawOval(Rect.fromCenter(center: Offset(x, it.y), width: w.laneW * 0.5, height: 22), Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF757575));
      }
    }
    for (final ck in w.checks) {
      final sy = w.busY - (ck.d - w.dist) * 10;
      if (sy < -120 || sy > z.height + 120) continue;
      c.drawRect(Rect.fromLTWH(w.roadL, sy - 3, w.roadW, 6), Paint()..color = Colors.white);
      for (var i = 0; i < 8; i++) {
        c.drawRect(Rect.fromLTWH(w.roadL + i * w.roadW / 8, sy - 12, w.roadW / 16, 8), Paint()..color = const Color(0xFFD32F2F));
      }
      for (var i = 0; i < 5; i++) {
        c.drawCircle(Offset(w.roadL + 10 + i * (w.roadW - 20) / 4, sy + 14), 6, Paint()..color = const Color(0xFFFF6F00));
      }
      txt(c, '👮', w.laneX(3) + 6, sy - 30, 26, Colors.white);
      txt(c, 'POLICE', w.roadL + w.roadW / 2, sy - 28, 12, Colors.white);
    }
    for (final p in w.peds) {
      person(c, p.x, p.y, p.col, sin(w.time * 14 + p.x * 0.1) * (p.panic > 0 ? 5 : 3), basket: p.kind == 0 && palette.indexOf(p.col) % 3 == 0, kind: p.kind);
    }
    for (final k in w.cars) {
      drawCar(c, k);
    }
    for (final b in w.boarders) {
      final sx = rx - 4, ex = w.laneX(w.busLane) + w.bw / 2;
      person(c, sx + (ex - sx) * b.t, w.busY + b.off, palette[(b.off.abs() * 7).floor() % palette.length], sin(w.time * 20) * 3);
    }
    drawBus(c);
    overpass(c, z);
    if (w.inFete) fete(c, z);
    for (final p in w.pa) {
      final a = (p.life / p.max).clamp(0.0, 1.0);
      if (p.kind == 0) {
        c.drawCircle(Offset(p.x, p.y), p.size * (1 + (1 - a) * 1.4), Paint()..color = Colors.white.withOpacity(a * 0.5));
      } else if (p.kind == 1) {
        c.drawCircle(Offset(p.x, p.y), p.size * a + 1, Paint()..color = p.col);
      } else {
        txt(c, p.txt, p.x, p.y, p.size + 2, p.col, alpha: a);
      }
    }
    if (w.speed > 250) {
      final sp = Paint()..color = Colors.white.withOpacity(0.15)..strokeWidth = 2;
      for (var i = 0; i < 8; i++) {
        final x = w.roadL + (i * 53.0) % w.roadW;
        final y = (i * 97.0 + w.scrollY * 1.5) % z.height;
        c.drawLine(Offset(x, y), Offset(x, y + 40), sp);
      }
    }
    atmosphere(c, z);
    c.restore();
    hud(c, z);
  }

  void atmosphere(Canvas c, Size z) {
    final d = w.dark;
    final full = Rect.fromLTWH(-30, -30, z.width + 60, z.height + 60);
    final nk = (d / 0.7).clamp(0.0, 1.0).toDouble();
    if (d > 0.01) {
      c.drawRect(full, Paint()..color = Color.lerp(const Color(0xFFFF7043), const Color(0xFF0A1440), min(1.0, nk * 1.6))!.withOpacity(d * 0.9));
    }
    if (w.raining) c.drawRect(full, Paint()..color = const Color(0xFF263238).withOpacity(0.18));
    final off = w.scrollY % 140;
    final base = (w.scrollY / 140).floor();
    final a = max(nk, w.raining ? 0.35 : 0.0).toDouble();
    const blur = MaskFilter.blur(BlurStyle.normal, 12);
    for (var k = -1; k < z.height / 140 + 2; k++) {
      if ((base - k).isEven) {
        final ly = k * 140 + off + 20;
        for (final lx in [w.roadL - 24, w.roadL + w.roadW + 24]) {
          c.drawCircle(Offset(lx, ly), 3.5, Paint()..color = const Color(0xFF263238));
          if (a > 0.05) {
            c.drawCircle(Offset(lx, ly), 44, Paint()..color = const Color(0xFFFFCC80).withOpacity(0.45 * a)..blendMode = BlendMode.plus..maskFilter = blur);
          }
        }
      }
    }
    if (a > 0.05) {
      final bx = w.laneX(w.busLane), by = w.busY - w.bh / 2;
      final cone = Path()
        ..moveTo(bx - w.bw * 0.3, by)
        ..lineTo(bx - w.laneW * 0.95, by - 320)
        ..lineTo(bx + w.laneW * 0.95, by - 320)
        ..lineTo(bx + w.bw * 0.3, by)
        ..close();
      final cr = Rect.fromLTRB(bx - w.laneW, by - 320, bx + w.laneW, by);
      c.drawPath(
          cone,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
                colors: [const Color(0xFFFFF59D).withOpacity(0.6 * a), const Color(0x00FFF59D)]).createShader(cr));
      for (final k in w.cars) {
        final x = w.laneX(k.lane);
        final hp = Paint()..color = const Color(0xFFFFF59D).withOpacity(0.5 * a)..blendMode = BlendMode.plus..maskFilter = blur;
        if (k.type != 2) {
          c.drawCircle(Offset(x - k.w * 0.3, k.y - k.h / 2 - 4), 12, hp);
          c.drawCircle(Offset(x + k.w * 0.3, k.y - k.h / 2 - 4), 12, hp);
        } else {
          c.drawCircle(Offset(x, k.y - k.h / 2 - 4), 10, hp);
        }
        c.drawCircle(Offset(x, k.y + k.h / 2), 8, Paint()..color = Colors.red.withOpacity(0.5 * a)..blendMode = BlendMode.plus..maskFilter = blur);
      }
    }
    if (w.brake) {
      c.drawCircle(Offset(w.laneX(w.busLane), w.busY + w.bh / 2 + 4), 16,
          Paint()..color = Colors.red.withOpacity(0.6)..blendMode = BlendMode.plus..maskFilter = blur);
    }
    if (w.raining) {
      for (var i = 0; i < 5; i++) {
        final px = w.roadL + ((i * 131) % 100) / 100 * w.roadW;
        final py = (i * 230.0 + w.scrollY) % (z.height + 120) - 60;
        c.drawOval(Rect.fromCenter(center: Offset(px, py), width: 46, height: 18), Paint()..color = const Color(0xFF81D4FA).withOpacity(0.25));
      }
      final sp = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white.withOpacity(0.5);
      for (var i = 0; i < 14; i++) {
        final sx = w.roadL + (((w.time * 6).floor() * 37 + i * 53) % w.roadW.floor()).toDouble();
        final sy = (i * 89.0 + (w.time * 6).floor() * 61) % z.height;
        c.drawCircle(Offset(sx, sy), ((w.time * 6 + i) % 1) * 6, sp);
      }
      final rp = Paint()..color = Colors.white.withOpacity(0.45)..strokeWidth = 1.5;
      for (var i = 0; i < 70; i++) {
        final x = (i * 41.0 + w.time * 80) % (z.width + 40) - 20;
        final y = (i * 67.0 + w.time * 900) % (z.height + 40) - 20;
        c.drawLine(Offset(x, y), Offset(x - 5, y + 16), rp);
      }
      if (sin(w.time * 2.1) * sin(w.time * 0.7) > 0.96) {
        c.drawRect(full, Paint()..color = Colors.white.withOpacity(0.35));
      }
    }
  }

  void hud(Canvas c, Size z) {
    final y0 = w.topPad + 8;
    final panel = RRect.fromRectAndRadius(Rect.fromLTWH(8, y0, z.width - 64, 92), const Radius.circular(14));
    c.drawRRect(panel, Paint()..color = Colors.black.withOpacity(0.5));
    txt(c, '👥 ${w.pass}/20', 18, y0 + 16, 16, Colors.white, left: true);
    txt(c, '💰 ${w.earned} FC', z.width - 140, y0 + 16, 16, Colors.amberAccent);
    final px = 18.0, pw = z.width - 84, py = y0 + 36;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(px, py, pw, 10), const Radius.circular(5)), Paint()..color = Colors.black54);
    for (final j in w.jams) {
      c.drawRect(Rect.fromLTWH(px + pw * j[0], py, pw * (j[1] - j[0]), 10), Paint()..color = Colors.redAccent.withOpacity(0.7));
    }
    for (final s in w.stops) {
      c.drawCircle(Offset(px + pw * s.d / w.line.len, py + 5), 4, Paint()..color = s.done ? Colors.grey : Colors.white);
    }
    final f = (w.dist / w.line.len).clamp(0.0, 1.0);
    c.drawCircle(Offset(px + pw * f, py + 5), 8, Paint()..color = const Color(0xFF1E88E5));
    c.drawCircle(Offset(px + pw * f, py + 5), 8, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white);
    final bwid = (z.width - 84) / 2 - 4;
    bar(c, 18, y0 + 58, bwid, 14, w.fuel / w.fuelMax, w.fuel / w.fuelMax < 0.25 ? Colors.red : Colors.lightGreen, '⛽');
    bar(c, 18 + bwid + 8, y0 + 58, bwid, 14, w.hp / w.hpMax, Colors.pinkAccent, '❤');
    txt(c, w.line.name, 18, y0 + 83, 11, Colors.white70, left: true);
    var yy = y0 + 112;
    if (w.jam) {
      txt(c, '🚧 EMBOUTEILLAGE !', z.width / 2, yy, 18, Colors.orangeAccent);
      yy += 28;
    }
    for (final m in w.line.marks) {
      final sy = w.busY - (m.at * w.line.len - w.dist) * 10;
      if (sy > w.busY - 330 && sy < w.busY + 60) {
        txt(c, '📍 ${m.name}', z.width / 2, yy, 14, Colors.white);
        yy += 22;
        break;
      }
    }
    if (w.inMarket) {
      txt(c, '🛒 Zone de marché : attention aux étals !', z.width / 2, yy, 13, Colors.orangeAccent);
      yy += 22;
    }
    if (w.inProtest) {
      txt(c, '✊ Manifestation : attention !', z.width / 2, yy, 13, Colors.orangeAccent);
      yy += 22;
    }
    if (w.inFete) {
      txt(c, '🇨🇩 30 JUIN : billets x2 !', z.width / 2, yy, 15, Colors.yellowAccent);
      yy += 22;
    }
    for (final s in w.stops) {
      final sy = w.busY - (s.d - w.dist) * 10;
      if (!s.done && sy > w.busY - 380 && sy < w.busY + 40) {
        if ((w.busLane - 3).abs() > 0.35) {
          txt(c, '➡ Voie de droite !', z.width / 2, yy, 16, Colors.yellowAccent);
        } else if (w.speed > 45) {
          txt(c, '🛑 FREINE pour embarquer', z.width / 2, yy, 16, Colors.yellowAccent);
        }
        break;
      }
    }
    for (var i = 0; i < w.missions.length; i++) {
      final m = w.missions[i];
      txt(c, '${m.done ? "✅" : "🎯"} ${m.text} (+${m.reward})', 14, z.height - 160 + i * 18, 12,
          m.done ? Colors.lightGreenAccent : Colors.white, left: true);
    }
    if (w.raining) txt(c, '🌧', z.width - 30, y0 + 60, 22, Colors.white);
    if (w.dark > 0.3) txt(c, '🌙', z.width - 30, y0 + 86, 22, Colors.white);
    if (w.msgT > 0) {
      txt(c, w.msg, z.width / 2, z.height * 0.38, 26, Colors.white, alpha: min(1.0, w.msgT));
    }
    txt(c, '${(w.speed / 10).round()} km/h', z.width / 2, z.height - 22, 14, Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ───────────────────────── ÉCRAN DE JEU ─────────────────────────

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final World w;
  late final AnimationController ac;
  bool inited = false, shown = false;
  late bool tuto;
  DateTime last = DateTime.now();

  @override
  void initState() {
    super.initState();
    w = World(allLines[save.line], allDrivers[save.driver]);
    tuto = !save.tuto;
    ac = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..addListener(tick)
      ..repeat();
  }

  @override
  void dispose() {
    Sfx.rain(false);
    Sfx.setMusic('music');
    ac.dispose();
    super.dispose();
  }

  void tick() {
    final now = DateTime.now();
    var dt = now.difference(last).inMicroseconds / 1e6;
    last = now;
    if (dt > 0.05) dt = 0.05;
    if (!inited || tuto) return;
    w.update(dt);
    if (w.over != null && !shown) {
      shown = true;
      setState(() {});
    }
  }

  Widget roundBtn(String label, Color col, double size, {VoidCallback? down, VoidCallback? up, VoidCallback? tap}) =>
      GestureDetector(
        onTapDown: (_) { down?.call(); tap?.call(); },
        onTapUp: (_) => up?.call(),
        onTapCancel: () => up?.call(),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: col,
              shape: BoxShape.circle,
              border: Border.all(width: 4, color: Colors.black87),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(2, 4))]),
          child: Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 15)),
        ),
      );

  Widget tutorial() => Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(width: 4, color: Colors.black87)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🇨🇩 Mbote ! Comment jouer', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            const Flexible(
              child: SingleChildScrollView(
                child: Text(
                    "👆 Touche la gauche ou la droite de l'écran (ou glisse) pour changer de voie.\n\n🛑 Maintiens STOP pour freiner. Aux arrêts, place-toi sur la voie de droite et arrête-toi pour embarquer les passagers.\n\n📢 Le KLAXON pousse les voitures et les piétons.\n\n⛽ Ramasse les bidons rouges.\n\n👮 Ralentis aux contrôles de police.\n\n🏛 Passe devant l'Échangeur de Limete, le Palais du Peuple, la statue de Lumumba… Évite les étals des marchés et les manifestations !",
                    style: TextStyle(fontSize: 14)),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
                onPressed: () {
                  save.tuto = true;
                  save.store();
                  setState(() => tuto = false);
                },
                child: const Text("C'est parti !")),
          ]),
        ),
      );

  Widget result() {
    const titles = {
      'win': '🏁 Terminus ! Malamu mingi !',
      'wreck': '💥 Bus en panne',
      'fuel': '⛽ Panne sèche',
      'quit': '↩ Trajet abandonné',
    };
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(width: 4, color: Colors.black87)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(titles[w.over] ?? '', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text('👥 Passagers transportés : ${w.carried}', style: const TextStyle(fontSize: 16)),
          Text('🎫 Billets vendus : ${w.earned} FC', style: const TextStyle(fontSize: 16)),
          Text('🎯 Missions : +${w.missionBonus} FC (${w.missions.where((m) => m.done).length}/3)', style: const TextStyle(fontSize: 16)),
          Text('💰 Gain du trajet : ${w.payout} FC',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
          Text('Total : ${save.money} FC'),
          if (w.rank >= 0) Text('🏅 Classement : n°${w.rank + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(mainAxisSize: MainAxisSize.min, children: [
            FilledButton(
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const GameScreen())),
                child: const Text('Rejouer')),
            const SizedBox(width: 12),
            FilledButton.tonal(onPressed: () => Navigator.pop(context), child: const Text('Garage / Menu')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (ctx, cs) {
        if (!inited) {
          w.init(Size(cs.maxWidth, cs.maxHeight), pad.top);
          inited = true;
        }
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => w.moveLane(d.localPosition.dx < cs.maxWidth / 2 ? -1 : 1),
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() > 100) w.moveLane(v > 0 ? 1 : -1);
              },
              child: CustomPaint(painter: GamePainter(w, ac)),
            ),
          ),
          Positioned(
              right: 14,
              bottom: 26 + pad.bottom,
              child: roundBtn('STOP\nFREIN', const Color(0xFFD32F2F), 84,
                  down: () => w.brake = true, up: () => w.brake = false)),
          Positioned(
              left: 14,
              bottom: 26 + pad.bottom,
              child: roundBtn('📢\nKLAXON', const Color(0xFFF57C00), 72, tap: w.honk)),
          Positioned(
              right: 8,
              top: pad.top + 10,
              child: IconButton(
                  onPressed: () => w.finish('quit'),
                  icon: const Icon(Icons.close, color: Colors.white, size: 30))),
          if (tuto) tutorial(),
          if (w.over != null) result(),
        ]);
      }),
    );
  }
}

// ───────────────────────── MENU ─────────────────────────

class MenuPainter extends CustomPainter {
  final AnimationController ac;
  MenuPainter(this.ac) : super(repaint: ac);

  void sideBus(Canvas c, double x, double y, double s, Color col, bool bus) {
    final bw = (bus ? 170.0 : 100.0) * s, bh = (bus ? 62.0 : 42.0) * s;
    final o = Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF212121);
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y - bh, bw, bh), Radius.circular(12 * s));
    c.drawRRect(rr, Paint()..color = col);
    c.drawRRect(rr, o);
    final n = bus ? 5 : 3;
    for (var i = 0; i < n; i++) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + 10 * s + i * (bw - 20 * s) / n, y - bh + 8 * s, (bw - 30 * s) / n, bh * 0.35), Radius.circular(4 * s)),
          Paint()..color = const Color(0xFFB3E5FC));
    }
    c.drawRect(Rect.fromLTWH(x, y - bh * 0.35, bw, bh * 0.1), Paint()..color = bus ? const Color(0xFFFFEB3B) : const Color(0xFF1565C0));
    for (final wx in [x + bw * 0.2, x + bw * 0.78]) {
      c.drawCircle(Offset(wx, y), 11 * s, Paint()..color = const Color(0xFF212121));
      c.drawCircle(Offset(wx, y), 5 * s, Paint()..color = Colors.grey);
    }
    c.drawCircle(Offset(x + bw - 4, y - bh * 0.3), 4 * s, Paint()..color = Colors.yellowAccent);
  }

  @override
  void paint(Canvas c, Size z) {
    final t = ac.value;
    final rect = Offset.zero & z;
    c.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF29B6F6), Color(0xFFFFE0B2)]).createShader(rect));
    c.drawCircle(Offset(z.width * 0.8, z.height * 0.14), 34, Paint()..color = const Color(0xFFFFEB3B));
    for (var i = 0; i < 3; i++) {
      final x = (t * (z.width + 200) * (0.4 + i * 0.2) + i * 140) % (z.width + 200) - 100;
      c.drawOval(Rect.fromCenter(center: Offset(x, z.height * (0.1 + i * 0.07)), width: 90, height: 26), Paint()..color = Colors.white70);
    }
    final ground = z.height * 0.78;
    for (var i = 0; i < 10; i++) {
      final hs = (i * 7919) % 100;
      final bh = 60 + hs * 1.4;
      final bx = i * z.width / 9 - 20;
      c.drawRect(Rect.fromLTWH(bx, ground - bh, z.width / 9 + 4, bh), Paint()..color = Color.lerp(const Color(0xFF546E7A), const Color(0xFF90A4AE), (hs % 3) / 3)!);
      for (var j = 0; j < bh ~/ 22; j++) {
        c.drawRect(Rect.fromLTWH(bx + 8, ground - bh + 8 + j * 22, 10, 10), Paint()..color = Colors.yellow.withOpacity(0.6));
      }
    }
    c.drawRect(Rect.fromLTWH(z.width * 0.45, ground - 230, 14, 230), Paint()..color = const Color(0xFF37474F));
    c.drawCircle(Offset(z.width * 0.45 + 7, ground - 234), 5, Paint()..color = Colors.redAccent);
    c.drawRect(Rect.fromLTWH(0, ground, z.width, z.height - ground), Paint()..color = const Color(0xFF424242));
    c.drawRect(Rect.fromLTWH(0, ground, z.width, 8), Paint()..color = const Color(0xFFBDBDBD));
    for (double x = -80 + (t * 160) % 80 * -1; x < z.width; x += 80) {
      c.drawRect(Rect.fromLTWH(x, ground + (z.height - ground) * 0.55, 40, 5), Paint()..color = Colors.white70);
    }
    final bx = t * (z.width + 400) - 200;
    sideBus(c, bx, ground + 62 + sin(t * 120) * 1.5, 1, const Color(0xFF1E88E5), true);
    final tx = z.width + 200 - ((t * 1.7) % 1) * (z.width + 400);
    sideBus(c, tx, ground + 110, 0.9, const Color(0xFFFFC107), false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

Widget outlined(String t, double fs, Color fill) => Stack(children: [
      Text(t,
          style: TextStyle(
              fontSize: fs,
              fontWeight: FontWeight.w900,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 7
                ..color = Colors.black87)),
      Text(t, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w900, color: fill)),
    ]);

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController ac;

  @override
  void initState() {
    super.initState();
    ac = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
    WidgetsBinding.instance.addObserver(this);
    Sfx.startMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) Sfx.pauseAll();
    if (s == AppLifecycleState.resumed) Sfx.resumeAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ac.dispose();
    super.dispose();
  }

  Future<void> go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  void board() => showDialog(
      context: context,
      builder: (_) => AlertDialog(
            title: const Text('🏆 Classement'),
            content: SizedBox(
                width: double.maxFinite,
                child: save.board.isEmpty
                    ? const Text('Aucun trajet pour le moment.')
                    : ListView(shrinkWrap: true, children: [
                        for (var i = 0; i < save.board.length; i++)
                          ListTile(
                            dense: true,
                            leading: Text(i == 0 ? '🥇' : i == 1 ? '🥈' : i == 2 ? '🥉' : '${i + 1}.', style: const TextStyle(fontSize: 20)),
                            title: Text('${save.board[i][0]} FC'),
                            subtitle: Text('${allLines[save.board[i][1]].name} · ${save.board[i][2]} passagers'),
                          ),
                      ])),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
          ));

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: MenuPainter(ac))),
          SafeArea(
              child: Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                      onPressed: () async {
                        await Sfx.toggle();
                        if (mounted) setState(() {});
                      },
                      icon: Icon(Sfx.mute ? Icons.volume_off : Icons.volume_up, color: Colors.white, size: 30)))),
          SafeArea(
            child: Column(children: [
              const Spacer(flex: 2),
              outlined('BUS', 56, const Color(0xFFFFEB3B)),
              outlined('KINSHASA', 44, Colors.white),
              outlined('🇨🇩 Kin la belle', 18, Colors.white),
              const SizedBox(height: 6),
              outlined('💰 ${save.money} FC · 🚌 ${save.trips} trajets', 16, Colors.amberAccent),
              const Spacer(flex: 2),
              SizedBox(
                  width: 250,
                  height: 56,
                  child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
                      onPressed: () => go(const GameScreen()),
                      child: const Text('▶ JOUER', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)))),
              const SizedBox(height: 12),
              SizedBox(
                  width: 250,
                  height: 48,
                  child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF6C00)),
                      onPressed: () => go(const Garage()),
                      child: const Text('🔧 GARAGE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)))),
              TextButton(onPressed: board, child: const Text('🏆 Classement', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black87, fontSize: 16))),
              Text('Ligne : ${allLines[save.line].name}\nChauffeur : ${allDrivers[save.driver].name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
              const Spacer(flex: 5),
            ]),
          ),
        ]),
      );
}

// ───────────────────────── GARAGE ─────────────────────────

class Garage extends StatefulWidget {
  const Garage({super.key});
  @override
  State<Garage> createState() => _GarageState();
}

class _GarageState extends State<Garage> {
  void poor() => ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Pas assez d\'argent ! Fais plus de trajets.')));

  void buyLine(int i) {
    final l = allLines[i];
    if (save.money < l.cost) return poor();
    setState(() { save.money -= l.cost; save.unl.add(i); save.line = i; });
    save.store();
  }

  void buyDriver(int i) {
    final d = allDrivers[i];
    if (save.money < d.cost) return poor();
    setState(() { save.money -= d.cost; save.hired.add(i); save.driver = i; });
    save.store();
  }

  void buyUp(int k) {
    final lvl = save.up[k];
    if (lvl >= 4) return;
    if (save.money < upCost(lvl)) return poor();
    setState(() { save.money -= upCost(lvl); save.up[k]++; });
    save.store();
  }

  Widget linesTab() => ListView(padding: const EdgeInsets.all(8), children: [
        for (var i = 0; i < allLines.length; i++)
          Card(
            color: save.line == i ? Colors.green.shade50 : null,
            child: ListTile(
              leading: CircleAvatar(child: Text('${i + 1}')),
              title: Text(allLines[i].name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${allLines[i].len.round()} m · billet ${allLines[i].fare} FC · trafic ×${allLines[i].dens}\n📍 ${allLines[i].marks.map((m) => m.name).join(' · ')}'),
              isThreeLine: true,
              trailing: save.unl.contains(i)
                  ? (save.line == i
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : OutlinedButton(onPressed: () => setState(() { save.line = i; save.store(); }), child: const Text('Choisir')))
                  : FilledButton(onPressed: () => buyLine(i), child: Text('🔒 ${allLines[i].cost}')),
            ),
          ),
      ]);

  Widget driversTab() => ListView(padding: const EdgeInsets.all(8), children: [
        for (var i = 0; i < allDrivers.length; i++)
          Card(
            color: save.driver == i ? Colors.green.shade50 : null,
            child: ListTile(
              leading: Text(allDrivers[i].emoji, style: const TextStyle(fontSize: 34)),
              title: Text(allDrivers[i].name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('⚡ vitesse ×${allDrivers[i].speed}  🎯 maniabilité ×${allDrivers[i].handling}  ⛽ économie ×${allDrivers[i].eco}'),
              trailing: save.hired.contains(i)
                  ? (save.driver == i
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : OutlinedButton(onPressed: () => setState(() { save.driver = i; save.store(); }), child: const Text('Choisir')))
                  : FilledButton(onPressed: () => buyDriver(i), child: Text('Engager ${allDrivers[i].cost}')),
            ),
          ),
      ]);

  Widget upTab() => ListView(padding: const EdgeInsets.all(8), children: [
        for (var k = 0; k < 3; k++)
          Card(
            child: ListTile(
              title: Text('${upNames[k]}  ${'★' * save.up[k]}${'☆' * (4 - save.up[k])}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(upDesc[k]),
              trailing: FilledButton(
                  onPressed: save.up[k] >= 4 ? null : () => buyUp(k),
                  child: Text(save.up[k] >= 4 ? 'MAX' : '${upCost(save.up[k])} FC')),
            ),
          ),
      ]);

  void buySkin(int i) {
    final k = allSkins[i];
    if (save.money < k.cost) return poor();
    setState(() { save.money -= k.cost; save.owned.add(i); save.skin = i; });
    save.store();
  }

  Widget skinsTab() => ListView(padding: const EdgeInsets.all(8), children: [
        for (var i = 0; i < allSkins.length; i++)
          Card(
            color: save.skin == i ? Colors.green.shade50 : null,
            child: ListTile(
              leading: SizedBox(width: 40, height: 60, child: CustomPaint(painter: SkinPainter(allSkins[i]))),
              title: Text(allSkins[i].name, style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: save.owned.contains(i)
                  ? (save.skin == i
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : OutlinedButton(onPressed: () => setState(() { save.skin = i; save.store(); }), child: const Text('Choisir')))
                  : FilledButton(onPressed: () => buySkin(i), child: Text('${allSkins[i].cost} FC')),
            ),
          ),
      ]);

  @override
  Widget build(BuildContext c) => DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text('🔧 Garage · 💰 ${save.money} FC'),
            bottom: const TabBar(tabs: [Tab(text: 'Lignes'), Tab(text: 'Chauffeurs'), Tab(text: 'Bus'), Tab(text: 'Skins')]),
          ),
          body: TabBarView(children: [linesTab(), driversTab(), upTab(), skinsTab()]),
        ),
      );
}

class SkinPainter extends CustomPainter {
  final Skin s;
  SkinPainter(this.s);
  @override
  void paint(Canvas c, Size z) {
    final o = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFF212121);
    final b = RRect.fromRectAndRadius(Rect.fromLTWH(4, 2, z.width - 8, z.height - 4), const Radius.circular(8));
    c.drawRRect(b, Paint()..color = s.body);
    c.drawRRect(b, o);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(9, 12, z.width - 18, z.height - 26), const Radius.circular(5)), Paint()..color = s.roof);
    c.drawRect(Rect.fromLTWH(9, z.height * 0.45, z.width - 18, 6), Paint()..color = s.stripe);
    if (s.kind == 1) {
      c.drawLine(Offset(9, z.height * 0.7), Offset(z.width - 9, z.height * 0.25), Paint()..color = const Color(0xFFE53935)..strokeWidth = 5);
    }
    if (s.kind == 2) {
      for (var i = 0; i < 5; i++) {
        c.drawCircle(Offset(14.0 + (i * 7) % 16, 20.0 + i * 8), 3, Paint()..color = const Color(0xFF3E2723));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
