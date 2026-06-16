import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class Particle {
  double x, y, vx, vy, opacity, life;
  Color color;
  Particle({required this.x, required this.y, required this.vx, required this.vy, required this.color, this.opacity = 1.0, this.life = 1.0});
}

class Ripple { double x, y, radius, opacity; Ripple({required this.x, required this.y, this.radius = 5.0, this.opacity = 0.8}); }
class CloudData { double x, y; final double size, opacity, speed; CloudData({required this.x, required this.y, required this.size, required this.opacity, required this.speed}); }
class FloatingText { double x, y, opacity; final String text; final Color color; FloatingText({required this.x, required this.y, required this.text, required this.color, this.opacity = 1.0}); }
class StarData { double x, y, size, opacity, twinkleSpeed, twinkleOffset; StarData({required this.x, required this.y, required this.size, required this.opacity, required this.twinkleSpeed, required this.twinkleOffset}); }

class BallData {
  double y; final int lane; final Color color; bool tapped;
  bool isAirplane, isShield, isGem, isGameOverBomb; String? emoji;
  BallData({required this.y, required this.lane, required this.color, this.tapped = false, this.isAirplane = false, this.isShield = false, this.isGem = false, this.isGameOverBomb = false, this.emoji});
}

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState() => _HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  BannerAd? _bannerAd;
  final List<Map<String, dynamic>> songs = [
    {'name': 'Accordion Vibes', 'file': 'the_accordion_sample_iv.ogg', 'bpm': 180, 'color': const Color(0xFF6C63FF)},
    {'name': 'Smooth Jazz', 'file': 'jazz.ogg', 'bpm': 180, 'color': const Color(0xFFE91E63)},
    {'name': 'Digital Wave', 'file': 'DWGS.mp3', 'bpm': 180, 'color': const Color(0xFF00BCD4)},
    {'name': 'Fusion Groove', 'file': 'fusion jazz.ogg', 'bpm': 180, 'color': const Color(0xFFFF9800)},
    {'name': 'Power Surge', 'file': 'not powerful enough.ogg', 'bpm': 180, 'color': const Color(0xFF4CAF50)},
    {'name': 'Laidback Flow', 'file': 'laidback.ogg', 'bpm': 180, 'color': const Color(0xFFFF5722)},
    {'name': 'Ninja Theme', 'file': 'ninja theme.ogg', 'bpm': 180, 'color': const Color(0xFF9C27B0)},
  ];
  @override void initState() { super.initState(); _createBannerAd(); }
  void _createBannerAd() { _bannerAd = BannerAd(size: AdSize.banner, adUnitId:'ca-app-pub-4105864489307055/8039810149' , listener: BannerAdListener(onAdLoaded: (_) { if (mounted) setState(() {}); }, onAdFailedToLoad: (ad, e) { ad.dispose(); }), request: const AdRequest())..load(); }
  @override Widget build(BuildContext c) => Scaffold(body: Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF87CEEB), Color(0xFFB0E0E6), Color(0xFFFFFFFF)])), child: SafeArea(child: Column(children: [const SizedBox(height: 40), const Text('🎵', style: TextStyle(fontSize: 60)), const SizedBox(height: 10), const Text('MELODY RUSH SAGA', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50), letterSpacing: 3)), const SizedBox(height: 5), const Text('Choose a song to play', style: TextStyle(fontSize: 14, color: Color(0xFF5D6D7E))), const SizedBox(height: 30), Expanded(child: ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: songs.length, itemBuilder: (c, i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: GestureDetector(onTap: () => Navigator.push(c, MaterialPageRoute(builder: (ctx) => GameScreen(songFile: songs[i]['file'], songBpm: songs[i]['bpm'], songName: songs[i]['name']))), child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), decoration: BoxDecoration(gradient: LinearGradient(colors: [songs[i]['color'].withAlpha(200), songs[i]['color'].withAlpha(80)]), borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: songs[i]['color'].withAlpha(80), blurRadius: 10, spreadRadius: 2)]), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(songs[i]['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)), Text('${songs[i]['bpm']} BPM', style: const TextStyle(fontSize: 14, color: Colors.white70))])))))), if (_bannerAd != null) SizedBox(width: _bannerAd!.size.width.toDouble(), height: _bannerAd!.size.height.toDouble(), child: AdWidget(ad: _bannerAd!))]))));
  @override void dispose() { _bannerAd?.dispose(); super.dispose(); }
}

class GameScreen extends StatefulWidget { final String songFile; final int songBpm; final String songName; const GameScreen({super.key, required this.songFile, required this.songBpm, required this.songName}); @override State<GameScreen> createState() => _GameScreenState(); }
class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  List<BallData> balls = []; int score = 0, combo = 0, streakCount = 0, gemsCollected = 0;
  double ballFallSpeed = 2.5, streakMultiplier = 1.0, ratingOpacity = 0.0;
  Timer? spawnTimer, airplaneTimer, emojiTimer, shieldTimer, gemTimer, skullTimer, dayNightTimer;
  late AnimationController gameLoop; final Random rng = Random();
  bool isGameOver = false, hasShield = false; String rating = '';
  final int lanes = 4; double laneWidth = 0, screenHeight = 0;
  List<Particle> particles = []; List<Ripple> ripples = []; List<FloatingText> floatingTexts = [];
  List<CloudData> clouds = []; List<StarData> stars = [];
  late AudioPlayer gameMusicPlayer; double beatInterval = 0.5;
  final emojis = ['😊', '😂', '🥳', '😎', '🔥'];
  InterstitialAd? _interstitialAd; int _gameOverCount = 0; double dayProgress = 0.0;

  @override void initState() { super.initState(); beatInterval = 60.0 / widget.songBpm; final crng = Random(123); clouds = List.generate(8, (i) => CloudData(x: crng.nextDouble() * 400, y: 50 + crng.nextDouble() * 200, size: 60 + crng.nextDouble() * 100, opacity: 0.5 + crng.nextDouble() * 0.4, speed: 0.2 + crng.nextDouble() * 0.5)); final srng = Random(42); stars = List.generate(80, (i) => StarData(x: srng.nextDouble() * 500, y: srng.nextDouble() * 300, size: 1.0 + srng.nextDouble() * 2.5, opacity: 0.3 + srng.nextDouble() * 0.7, twinkleSpeed: 0.02 + srng.nextDouble() * 0.05, twinkleOffset: srng.nextDouble() * 2 * pi)); gameMusicPlayer = AudioPlayer(); _playSong(); _loadInterstitialAd(); gameLoop = AnimationController(vsync: this, duration: const Duration(seconds: 1))..addListener(updateGame); gameLoop.repeat(); startSpawningOnBeat(); startAllTimers(); dayNightTimer = Timer.periodic(const Duration(milliseconds: 100), (t) { if (!isGameOver) setState(() { dayProgress += 0.0025; if (dayProgress >= 1.0) dayProgress = 0.0; }); }); }
  
  void startAllTimers() {
    airplaneTimer = Timer.periodic(const Duration(seconds: 20), (t) { if (!isGameOver) spawnSpecial('airplane'); });
    emojiTimer = Timer.periodic(const Duration(seconds: 15), (t) { if (!isGameOver) spawnSpecial('emoji'); });
    shieldTimer = Timer.periodic(const Duration(seconds: 25), (t) { if (!isGameOver && !hasShield) spawnSpecial('shield'); });
    gemTimer = Timer.periodic(const Duration(seconds: 12), (t) { if (!isGameOver) spawnSpecial('gem'); });
    skullTimer = Timer.periodic(Duration(seconds: rng.nextInt(11) + 20), (t) { if (!isGameOver) spawnSpecial('skull'); });
  }

  void spawnSpecial(String type) {
    int lane = rng.nextInt(lanes);
    // Skull always spawns above regular balls, never overlaps
    double offsetY = (type == 'skull') ? -120 : -70;
    setState(() {
      switch (type) {
        case 'airplane': balls.add(BallData(lane: lane, y: offsetY, color: const Color(0xFF78909C), isAirplane: true)); break;
        case 'emoji': balls.add(BallData(lane: lane, y: offsetY, color: const Color(0xFFFFD700), emoji: emojis[rng.nextInt(emojis.length)])); break;
        case 'shield': balls.add(BallData(lane: lane, y: offsetY, color: const Color(0xFF4CAF50), isShield: true)); break;
        case 'gem': balls.add(BallData(lane: lane, y: offsetY, color: const Color(0xFF00BCD4), isGem: true)); break;
        case 'skull': balls.add(BallData(lane: lane, y: -120, color: const Color(0xFF000000), isGameOverBomb: true)); break;
      }
    });
  }

  void _loadInterstitialAd() { InterstitialAd.load(adUnitId: 'ca-app-pub-4105864489307055/4859497478', request: const AdRequest(), adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (ad) { _interstitialAd = ad; ad.fullScreenContentCallback = FullScreenContentCallback(onAdDismissedFullScreenContent: (ad) { ad.dispose(); _loadInterstitialAd(); }, onAdFailedToShowFullScreenContent: (ad, e) { ad.dispose(); _loadInterstitialAd(); }); }, onAdFailedToLoad: (e) { _interstitialAd = null; })); }
  void _showInterstitialIfNeeded() { _gameOverCount++; if (_gameOverCount % 2 == 0) Future.delayed(const Duration(milliseconds: 300), () { if (_interstitialAd != null) { _interstitialAd!.show(); _interstitialAd = null; _loadInterstitialAd(); } }); }
  void _playSong() async { try { await gameMusicPlayer.setSource(AssetSource('audio/${widget.songFile}')); gameMusicPlayer.setReleaseMode(ReleaseMode.loop); await gameMusicPlayer.resume(); } catch (e) { debugPrint('Error: $e'); } }
  void updateGame() { if (isGameOver) return; updateBalls(); updateParticles(); updateRipples(); updateFloatingTexts(); updateClouds(); }
  void updateClouds() { setState(() { for (var c in clouds) { c.x += c.speed; if (c.x > 500) c.x = -c.size; } }); }
  void updateFloatingTexts() { setState(() { for (int i = floatingTexts.length - 1; i >= 0; i--) { floatingTexts[i].y -= 1.5; floatingTexts[i].opacity -= 0.02; if (floatingTexts[i].opacity <= 0) floatingTexts.removeAt(i); } }); }
  void startSpawningOnBeat() { int ms = (beatInterval * 1000).round(); spawnTimer = Timer.periodic(Duration(milliseconds: ms), (t) { if (!isGameOver) { spawnBall(); HapticFeedback.lightImpact(); SystemSound.play(SystemSoundType.click); } }); }
  void spawnBall() { int lane = rng.nextInt(lanes); setState(() => balls.add(BallData(lane: lane, y: -70, color: [const Color(0xFF6C63FF), const Color(0xFFE91E63), const Color(0xFF00BCD4), const Color(0xFFFF9800), const Color(0xFF4CAF50)][rng.nextInt(5)]))); }

  void updateBalls() {
    if (isGameOver) return;
    setState(() {
      for (int i = balls.length - 1; i >= 0; i--) {
        balls[i].y += ballFallSpeed;
        // Skull falling off screen does NOT trigger Game Over
        if (balls[i].isGameOverBomb && balls[i].y > screenHeight + 100) {
          balls[i].tapped = true;
          balls.removeAt(i);
          continue;
        }
        if (balls[i].y > screenHeight + 100) {
          if (hasShield && !balls[i].isShield) { hasShield = false; balls[i].tapped = true; balls.removeAt(i); }
          else { gameOver(); return; }
        }
      }
    });
  }

  void updateParticles() { setState(() { for (int i = particles.length - 1; i >= 0; i--) { var p = particles[i]; p.x += p.vx; p.y += p.vy; p.life -= 0.02; p.opacity = p.life; if (p.life <= 0) particles.removeAt(i); } }); }
  void updateRipples() { setState(() { for (int i = ripples.length - 1; i >= 0; i--) { var r = ripples[i]; r.radius += 2.5; r.opacity -= 0.03; if (r.opacity <= 0) ripples.removeAt(i); } }); }
  void spawnParticles(double x, double y, Color baseColor) { for (int i = 0; i < 14; i++) { double angle = rng.nextDouble() * 2 * pi, spd = 2.2 + rng.nextDouble() * 3.5; particles.add(Particle(x: x, y: y, vx: cos(angle) * spd, vy: sin(angle) * spd, color: baseColor)); } ripples.add(Ripple(x: x, y: y)); }
  void addFloatingText(double x, double y, String text, Color color) { floatingTexts.add(FloatingText(x: x, y: y, text: text, color: color)); }
  
  void popLane(int lane) {
    setState(() {
      for (int i = balls.length - 1; i >= 0; i--) {
        if (balls[i].lane == lane && !balls[i].tapped && !balls[i].isGameOverBomb) {
          balls[i].tapped = true; score += 50;
          spawnParticles(laneWidth * balls[i].lane + laneWidth / 2, balls[i].y + 35, balls[i].color);
        }
      }
      balls.removeWhere((b) => b.tapped);
    });
  }

  void tapBall(int index, {double? tapX, double? tapY}) {
    if (isGameOver || balls[index].tapped) return;
    final ball = balls[index];
    double px = tapX ?? (laneWidth * ball.lane + laneWidth / 2);
    double py = tapY ?? (ball.y + 35);
    
    // Only skull triggers Game Over (when TAPPED)
    if (ball.isGameOverBomb) {
      HapticFeedback.heavyImpact();
      setState(() { balls[index].tapped = true; balls.removeAt(index); });
      spawnParticles(px, py, Colors.black);
      addFloatingText(px, py - 20, '💀 GAME OVER!', Colors.red);
      Future.delayed(const Duration(milliseconds: 500), () { if (mounted) gameOver(); });
      return;
    }
    if (ball.isAirplane) { HapticFeedback.heavyImpact(); popLane(ball.lane); return; }
    if (ball.isGem) { HapticFeedback.mediumImpact(); setState(() { gemsCollected++; balls[index].tapped = true; balls.removeAt(index); spawnParticles(px, py, const Color(0xFF00BCD4)); addFloatingText(px, py - 20, '💎 +1', Colors.cyan); if (gemsCollected >= 10) { gemsCollected = 0; score += 100; spawnParticles(px, py, Colors.cyan); addFloatingText(px, py - 50, '💎 BONUS +100!', Colors.cyan); } }); return; }
    if (ball.isShield) { HapticFeedback.mediumImpact(); setState(() { hasShield = true; balls[index].tapped = true; balls.removeAt(index); spawnParticles(px, py, const Color(0xFF4CAF50)); addFloatingText(px, py - 20, '🛡️ SHIELD!', Colors.green); }); return; }
    if (ball.emoji != null) { HapticFeedback.mediumImpact(); setState(() { balls[index].tapped = true; score += 25; combo++; streakCount++; _updateStreak(); balls.removeAt(index); spawnParticles(px, py, const Color(0xFFFFD700)); addFloatingText(px, py - 20, '+25', Colors.amber); }); return; }
    int basePoints = 10 + (combo * 2); int totalPoints = (basePoints * streakMultiplier).round();
    setState(() { balls[index].tapped = true; score += totalPoints; combo++; streakCount++; _updateStreak(); if (combo >= 20) rating = 'PERFECT'; else if (combo >= 10) rating = 'GREAT'; else if (combo >= 5) rating = 'GOOD'; ratingOpacity = 1.0; Future.delayed(const Duration(milliseconds: 500), () { if (mounted) setState(() => ratingOpacity = 0.0); }); balls.removeAt(index); if (score % 150 == 0) ballFallSpeed += 0.15; spawnParticles(px, py, ball.color); String txt = '+$totalPoints'; if (streakMultiplier > 1) txt += ' 🔥'; addFloatingText(px, py - 20, txt, streakMultiplier > 1 ? Colors.orange : Colors.white); });
    HapticFeedback.lightImpact(); SystemSound.play(SystemSoundType.click);
  }

  void _updateStreak() { if (streakCount >= 30) streakMultiplier = 5.0; else if (streakCount >= 20) streakMultiplier = 3.0; else if (streakCount >= 10) streakMultiplier = 2.0; else streakMultiplier = 1.0; }

  void gameOver() { setState(() { isGameOver = true; spawnTimer?.cancel(); airplaneTimer?.cancel(); emojiTimer?.cancel(); shieldTimer?.cancel(); gemTimer?.cancel(); skullTimer?.cancel(); dayNightTimer?.cancel(); gameMusicPlayer.stop(); streakCount = 0; streakMultiplier = 1.0; hasShield = false; }); _showInterstitialIfNeeded(); showDialog(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(backgroundColor: const Color(0xFF1A1A3E), title: const Text('Game Over!', style: TextStyle(color: Colors.white, fontSize: 28)), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('Score: $score', style: const TextStyle(color: Colors.white70, fontSize: 22)), const SizedBox(height: 5), Text('Max Combo: $combo', style: const TextStyle(color: Colors.white54, fontSize: 16)), Text('Gems: $gemsCollected', style: const TextStyle(color: Colors.cyan, fontSize: 14))]), actions: [TextButton(onPressed: () { Navigator.of(ctx).pop(); Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const HomeScreen())); }, child: const Text('MENU', style: TextStyle(color: Color(0xFF6C63FF), fontSize: 18)))])); }
  List<Color> _getSkyColors() { if (dayProgress < 0.25) return [const Color(0xFF87CEEB), const Color(0xFFB0E0E6), const Color(0xFFE0F7FA), const Color(0xFFFFFFFF)]; if (dayProgress < 0.5) return [const Color(0xFF4A90D9), const Color(0xFF87CEEB), const Color(0xFFB0E0E6), const Color(0xFFFFFFFF)]; if (dayProgress < 0.75) return [const Color(0xFFFF7F50), const Color(0xFFFFD700), const Color(0xFFFFB347), const Color(0xFFFFF5E1)]; return [const Color(0xFF0D0221), const Color(0xFF1A0A3E), const Color(0xFF0D1B3E), const Color(0xFF000011)]; }

  @override Widget build(BuildContext context) { laneWidth = MediaQuery.of(context).size.width / lanes; screenHeight = MediaQuery.of(context).size.height; final skyColors = _getSkyColors(); final isNight = dayProgress >= 0.75; return Scaffold(body: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: skyColors)), child: Stack(children: [
    if (isNight) ...stars.map((s) { final twinkle = 0.5 + 0.5 * sin(dayProgress * 50 + s.twinkleOffset); return Positioned(left: s.x % MediaQuery.of(context).size.width, top: s.y % (screenHeight * 0.55), child: Opacity(opacity: (s.opacity * twinkle).clamp(0.2, 1.0), child: Container(width: s.size, height: s.size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: Colors.white.withAlpha(80), blurRadius: s.size * 2, spreadRadius: 1)])))); }),
    if (isNight) Positioned(top: screenHeight * 0.15, right: 50, child: Transform.rotate(angle: 0.3, child: Container(width: 30, height: 12, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: LinearGradient(colors: [const Color(0xFFFFD700), const Color(0xFFFFA000)]), boxShadow: [BoxShadow(color: const Color(0x50FFD700), blurRadius: 10, spreadRadius: 3)])))),
    if (isNight) Positioned(top: screenHeight * 0.25, left: 40, child: Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFF6B6B), const Color(0xFFC62828)]), boxShadow: [BoxShadow(color: const Color(0x66FF6B6B), blurRadius: 8, spreadRadius: 2)]))),
    ...clouds.map((cl) => Positioned(left: cl.x - cl.size / 2, top: cl.y, child: Opacity(opacity: isNight ? 0.2 : cl.opacity, child: Container(width: cl.size, height: cl.size * 0.6, decoration: BoxDecoration(borderRadius: BorderRadius.circular(cl.size), color: isNight ? Colors.white.withAlpha(60) : Colors.white, boxShadow: [BoxShadow(color: Colors.white.withAlpha(isNight ? 20 : 120), blurRadius: 20, spreadRadius: 5)]))))),
    if (!isNight) Positioned(top: 30 + (dayProgress * 200), right: 40 + (dayProgress * 100), child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFFF9C4), const Color(0xFFFFE082), const Color(0xFFFFCC02)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: const Color(0x99FFD54F), blurRadius: 40, spreadRadius: 15)]))),
    if (isNight) Positioned(top: 50, right: 50, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFFF9C4), const Color(0xFFF5F5DC), const Color(0xFFFFE082)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: const Color(0xCCFFFFF9), blurRadius: 35, spreadRadius: 12)]))),
    if (isNight) Positioned(top: 35, right: 55, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xDD0D0221)))),
    ...List.generate(lanes - 1, (i) => Positioned(left: laneWidth * (i + 1), top: 0, bottom: 0, child: Container(width: 1, color: isNight ? Colors.white.withAlpha(50) : Colors.white.withAlpha(75)))),
    ...particles.map((p) => Positioned(left: p.x - 3, top: p.y - 3, child: Opacity(opacity: p.opacity.clamp(0.0, 1.0), child: Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: p.color, boxShadow: [BoxShadow(color: p.color.withAlpha(180), blurRadius: 4, spreadRadius: 1)]))))),
    ...ripples.map((r) => Positioned(left: r.x - r.radius, top: r.y - r.radius, child: Opacity(opacity: r.opacity.clamp(0.0, 1.0), child: Container(width: r.radius * 2, height: r.radius * 2, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withAlpha(120), width: 2), color: Colors.white.withAlpha(20)))))),
    ...floatingTexts.map((ft) => Positioned(left: ft.x - 25, top: ft.y, child: Opacity(opacity: ft.opacity, child: Text(ft.text, style: TextStyle(color: ft.color, fontSize: 18, fontWeight: FontWeight.bold, shadows: const [Shadow(color: Colors.black54, blurRadius: 4)]))))),
    Positioned(top: 50, left: 20, child: Text('$score', style: TextStyle(color: isNight ? Colors.white : const Color(0xFF2C3E50), fontSize: 32, fontWeight: FontWeight.bold))),
    Positioned(top: 50, right: 20, child: Column(children: [Text('×$combo', style: TextStyle(color: combo > 10 ? const Color(0xFFFF6B9D) : const Color(0xFFE91E63), fontSize: 24, fontWeight: FontWeight.bold)), if (streakMultiplier > 1) Text('${streakMultiplier.toInt()}x STREAK!', style: const TextStyle(color: Colors.orange, fontSize: 14, fontWeight: FontWeight.bold))])),
    Positioned(top: 90, left: 20, child: Row(children: [if (hasShield) const Text('🛡️', style: TextStyle(fontSize: 20)), Text(' 💎$gemsCollected', style: const TextStyle(color: Colors.cyan, fontSize: 14))])),
    if (ratingOpacity > 0) Positioned(top: 120, left: 0, right: 0, child: Opacity(opacity: ratingOpacity, child: Text(rating, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFD700), fontSize: 28, fontWeight: FontWeight.bold)))),
    ...balls.asMap().entries.map((e) { int i = e.key; BallData b = e.value; return Positioned(left: laneWidth * b.lane + laneWidth / 2 - 35, top: b.y, child: GestureDetector(onTapDown: (d) { final RenderBox box = context.findRenderObject() as RenderBox; final pos = box.globalToLocal(d.globalPosition); tapBall(i, tapX: pos.dx, tapY: pos.dy); }, child: _buildBall(b, 70))); }),
  ]))); }

  Widget _buildBall(BallData b, double s) {
    if (b.isGameOverBomb) return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.black, Colors.grey, Colors.red], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: Colors.red.withAlpha(200), blurRadius: 25, spreadRadius: 8)], border: Border.all(color: Colors.white, width: 2)), child: const Center(child: Text('💀', style: TextStyle(fontSize: 30))));
    if (b.isAirplane) return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFE0E0E0), const Color(0xFFBDBDBD), const Color(0xFF9E9E9E)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: const Color(0x9990A4AE), blurRadius: 20, spreadRadius: 5)], border: Border.all(color: Colors.white, width: 2)), child: const Center(child: Text('✈️', style: TextStyle(fontSize: 30))));
    if (b.isGem) return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFB2EBF2), const Color(0xFF00BCD4), const Color(0xFF00838F)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: Colors.cyan.withAlpha(150), blurRadius: 20, spreadRadius: 5)], border: Border.all(color: Colors.white, width: 2)), child: const Center(child: Text('💎', style: TextStyle(fontSize: 30))));
    if (b.isShield) return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFC8E6C9), const Color(0xFF66BB6A), const Color(0xFF388E3C)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: Colors.green.withAlpha(150), blurRadius: 20, spreadRadius: 5)], border: Border.all(color: Colors.white, width: 2)), child: const Center(child: Text('🛡️', style: TextStyle(fontSize: 30))));
    if (b.emoji != null) return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFFF9C4), const Color(0xFFFFE082), const Color(0xFFFFCC02)], stops: const [0.0, 0.5, 1.0]), boxShadow: [BoxShadow(color: const Color(0x99FFD54F), blurRadius: 20, spreadRadius: 5)], border: Border.all(color: Colors.white, width: 2)), child: Center(child: Text(b.emoji!, style: const TextStyle(fontSize: 30))));
    return Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(center: const Alignment(-0.35, -0.35), radius: 0.75, colors: [Colors.white.withAlpha(230), Colors.white.withAlpha(150), b.color.withAlpha(120), b.color.withAlpha(60), Colors.white.withAlpha(40)], stops: const [0.0, 0.15, 0.35, 0.65, 1.0]), boxShadow: [BoxShadow(color: b.color.withAlpha(40), blurRadius: 15, spreadRadius: 2), BoxShadow(color: Colors.white.withAlpha(100), blurRadius: 4, offset: const Offset(-2, -2))], border: Border.all(color: Colors.white.withAlpha(150), width: 1.5)), child: Stack(children: [Positioned(top: s * 0.06, left: s * 0.06, child: Container(width: s * 0.22, height: s * 0.18, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withAlpha(240), Colors.white.withAlpha(80), Colors.transparent], stops: const [0.0, 0.4, 1.0])))), Positioned(bottom: s * 0.1, right: s * 0.1, child: Container(width: s * 0.12, height: s * 0.08, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withAlpha(160), Colors.transparent])))), Positioned(top: s * 0.13, left: s * 0.13, child: Container(width: s * 0.06, height: s * 0.06, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white)))]));
  }

  @override void dispose() { gameLoop.dispose(); spawnTimer?.cancel(); airplaneTimer?.cancel(); emojiTimer?.cancel(); shieldTimer?.cancel(); gemTimer?.cancel(); skullTimer?.cancel(); dayNightTimer?.cancel(); gameMusicPlayer.dispose(); _interstitialAd?.dispose(); super.dispose(); }
}