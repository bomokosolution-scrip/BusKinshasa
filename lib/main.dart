import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const palette = [
  Color(0xFFE53935), Color(0xFF8E24AA), Color(0xFF43A047), Color(0xFFFB8C00),
  Color(0xFF00ACC1), Color(0xFFF5F5F5), Color(0xFF6D4C41),
];

class Line {
  final String name;
  final double len, dens;
  final int fare, cost;
  const Line(this.name, this.len, this.dens, this.fare, this.cost);
}

const allLines = [
  Line('Gombe – Limete', 1500, 1.0, 40, 0),
  Line('Matete – Victoire', 2200, 1.3, 55, 600),
  Line('Ndjili – Gombe', 3000, 1.6, 75, 1500),
  Line('Masina – Kintambo', 4000, 2.0, 100, 3000),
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

const upNames = ['🛠 Moteur', '⛽ Réservoir', '🛡 Carrosserie'];
const upDesc = ['+28 de vitesse max / niveau', '+25% de carburant / niveau', '+25 PV / niveau'];
int upCost(int lvl) => 300 * (lvl + 1);

class Save {
  int money = 0, line = 0, driver = 0, trips = 0;
  Set<int> unl = {0}, hired = {0};
  List<int> up = [0, 0, 0];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('bus');
      if (s == null) return;
      final m = jsonDecode(s) as Map<String, dynamic>;
      money = m['money']; line = m['line']; driver = m['driver']; trips = m['trips'];
      unl = Set<int>.from(m['unl']); hired = Set<int>.from(m['hired']);
      up = List<int>.from(m['up']);
    } catch (_) {}
  }

  Future<void> store() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('bus', jsonEncode({
        'money': money, 'line': line, 'driver': driver, 'trips': trips,
        'unl': unl.toList(), 'hired': hired.toList(), 'up': up,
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
  bool gone = false;
  Ped(this.x, this.y, this.dir, this.col);
}

class Item {
  double lane, y;
  bool can, used = false;
  Item(this.lane, this.y, this.can);
}

class Stop {
  double d;
  int wait;
  bool done = false;
  Stop(this.d, this.wait);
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
  double boardT = 0, smokeT = 0, msgT = 0;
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

  World(this.line, this.drv)
      : maxSpeed = (300 + 28 * save.up[0]) * drv.speed,
        fuelMax = 100.0 * (1 + 0.25 * save.up[1]),
        hpMax = 100.0 + 25 * save.up[2],
        handling = drv.handling {
    fuel = fuelMax;
    hp = hpMax;
    final n = 4 + (line.len / 1500).floor();
    for (var i = 0; i < n; i++) {
      stops.add(Stop(line.len * (i + 1) / (n + 1), 6 + r.nextInt(7)));
    }
    if (line.dens > 1.5) jams.add([0.12, 0.2]);
    say('Allez, en route !');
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
    payout = (earned * k).round() + bonus;
    save.money += payout;
    save.trips++;
    save.store();
  }

  void update(double dt) {
    time += dt;
    if (invul > 0) invul -= dt;
    if (shake > 0) shake -= dt;
    if (msgT > 0) msgT -= dt;
    for (final p in pa) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += (p.vy + (p.kind == 2 ? 0 : speed)) * dt;
    }
    pa.removeWhere((p) => p.life <= 0);
    if (over != null) return;

    final f = dist / line.len;
    jam = jams.any((j) => f > j[0] && f < j[1]);
    final cap = jam ? maxSpeed * 0.55 : maxSpeed;
    if (brake) {
      speed -= 560 * dt;
    } else if (speed < cap) {
      speed += 170 * dt;
    } else {
      speed -= 120 * dt;
    }
    if (speed < 0) speed = 0;
    busLane += (target - busLane) * min(1.0, dt * 7 * handling);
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
      pedT = (jam ? 1.2 : 4.0) / line.dens * (0.6 + r.nextDouble() * 0.8);
      final left = r.nextBool();
      peds.add(Ped(left ? roadL - 12 : roadL + roadW + 12, -60, left ? 1 : -1,
          palette[r.nextInt(palette.length)]));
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
          fuel = min(fuelMax, fuel + 22);
          addText('+22 ⛽', laneX(busLane), busY - bh / 2 - 10, Colors.lightGreenAccent);
        } else if (invul <= 0 && speed > 20) {
          it.used = true;
          speed *= 0.5;
          hp -= 6;
          shake = 0.25;
          addText('Aïe, nid-de-poule !', laneX(busLane), busY - bh / 2 - 10, Colors.orangeAccent);
        }
      }
    }
    items.removeWhere((i) => i.y > size.height + 100);

    for (final p in peds) {
      p.y += speed * dt;
      if (p.panic > 0) p.panic -= dt;
      p.x += p.dir * (50 + (p.panic > 0 ? 90 : 0)) * dt;
      if (!p.gone && invul <= 0) {
        final bx = laneX(busLane);
        if ((p.x - bx).abs() < bw / 2 + 8 && (p.y - busY).abs() < bh / 2 + 10) {
          p.gone = true;
          hp -= 30;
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
          s.wait--;
          pass++;
          carried++;
          earned += line.fare;
          boarders.add(Boarder((r.nextDouble() - 0.5) * 50));
          addText('+${line.fare} FC', laneX(busLane) + bw / 2 + 24, busY, Colors.lightGreenAccent);
          if (s.wait == 0) {
            s.done = true;
            pass = (pass * 0.6).floor();
            say('Arrêt terminé ✔');
          }
        }
      }
      if (sy > size.height + 60 && !s.done) {
        s.done = true;
        say('Arrêt raté !');
      }
    }
    for (final b in boarders) {
      b.t += dt / 0.5;
    }
    boarders.removeWhere((b) => b.t >= 1);

    if (hp <= 0) finish('wreck');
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

  void person(Canvas c, double x, double y, Color col, double sw) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y + 6), width: 14, height: 6), Paint()..color = Colors.black26);
    final lp = Paint()..color = const Color(0xFF3E2723)..strokeWidth = 3;
    c.drawLine(Offset(x - 3, y + 3), Offset(x - 3 + sw, y + 9), lp);
    c.drawLine(Offset(x + 3, y + 3), Offset(x + 3 - sw, y + 9), lp);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y - 2), width: 11, height: 14), const Radius.circular(4)),
        Paint()..color = col);
    c.drawCircle(Offset(x, y - 12), 6, Paint()..color = const Color(0xFF5D4037));
    c.drawCircle(Offset(x - 2, y - 13), 1.2, Paint()..color = Colors.white);
    c.drawCircle(Offset(x + 2, y - 13), 1.2, Paint()..color = Colors.white);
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
    body(c, 0, 0, bw, bh, const Color(0xFF1E88E5), 14);
    body(c, 0, bh * 0.04, bw * 0.8, bh * 0.62, const Color(0xFF64B5F6), 8);
    c.drawRect(Rect.fromCenter(center: Offset(0, bh * 0.04), width: bw * 0.8, height: 10), Paint()..color = const Color(0xFFFFEB3B));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -bh * 0.38), width: bw * 0.8, height: bh * 0.12), const Radius.circular(6)), Paint()..color = const Color(0xFFB3E5FC));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -bh * 0.38), width: bw * 0.8, height: bh * 0.12), const Radius.circular(6)), ol);
    c.drawRect(Rect.fromCenter(center: Offset(0, -bh * 0.18), width: bw * 0.4, height: 8), Paint()..color = Colors.white70);
    c.drawRect(Rect.fromCenter(center: Offset(0, bh * 0.26), width: bw * 0.4, height: 8), Paint()..color = Colors.white70);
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
      txt(c, 'BUS', rx + 6, sy - 40, 10, Colors.white);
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
      } else if (!it.can) {
        c.drawOval(Rect.fromCenter(center: Offset(x, it.y), width: w.laneW * 0.5, height: 22), Paint()..color = const Color(0xFF212121));
        c.drawOval(Rect.fromCenter(center: Offset(x, it.y), width: w.laneW * 0.5, height: 22), Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF757575));
      }
    }
    for (final p in w.peds) {
      person(c, p.x, p.y, p.col, sin(w.time * 14 + p.x * 0.1) * (p.panic > 0 ? 5 : 3));
    }
    for (final k in w.cars) {
      drawCar(c, k);
    }
    for (final b in w.boarders) {
      final sx = rx - 4, ex = w.laneX(w.busLane) + w.bw / 2;
      person(c, sx + (ex - sx) * b.t, w.busY + b.off, palette[(b.off.abs() * 7).floor() % palette.length], sin(w.time * 20) * 3);
    }
    drawBus(c);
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
    c.restore();
    hud(c, z);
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
  DateTime last = DateTime.now();

  @override
  void initState() {
    super.initState();
    w = World(allLines[save.line], allDrivers[save.driver]);
    ac = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..addListener(tick)
      ..repeat();
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  void tick() {
    final now = DateTime.now();
    var dt = now.difference(last).inMicroseconds / 1e6;
    last = now;
    if (dt > 0.05) dt = 0.05;
    if (!inited) return;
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

  Widget result() {
    const titles = {
      'win': '🏁 Terminus atteint !',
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
          Text('💰 Gain du trajet : ${w.payout} FC',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
          Text('Total : ${save.money} FC'),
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

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late final AnimationController ac;

  @override
  void initState() {
    super.initState();
    ac = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  Future<void> go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: MenuPainter(ac))),
          SafeArea(
            child: Column(children: [
              const Spacer(flex: 2),
              outlined('BUS', 56, const Color(0xFFFFEB3B)),
              outlined('KINSHASA', 44, Colors.white),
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
              const SizedBox(height: 8),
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
              subtitle: Text('${allLines[i].len.round()} m · billet ${allLines[i].fare} FC · trafic ×${allLines[i].dens}'),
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

  @override
  Widget build(BuildContext c) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text('🔧 Garage · 💰 ${save.money} FC'),
            bottom: const TabBar(tabs: [Tab(text: 'Lignes'), Tab(text: 'Chauffeurs'), Tab(text: 'Bus')]),
          ),
          body: TabBarView(children: [linesTab(), driversTab(), upTab()]),
        ),
      );
}
