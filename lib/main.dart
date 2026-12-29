import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

const _background = Color(0xFF080A14);
const _cyan = Color(0xFF62F5FF);
const _pink = Color(0xFFFF4DA6);

void main() {
  runApp(const SonoraApp());
}

class SonoraApp extends StatelessWidget {
  const SonoraApp({super.key, this.enableStartupAudio = true});

  final bool enableStartupAudio;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sonora | TerlineT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: const ColorScheme.dark(
          primary: _cyan,
          secondary: _pink,
          surface: _background,
        ),
        useMaterial3: true,
      ),
      home: SonoraHomePage(enableStartupAudio: enableStartupAudio),
    );
  }
}

class SonoraHomePage extends StatefulWidget {
  const SonoraHomePage({super.key, this.enableStartupAudio = true});

  final bool enableStartupAudio;

  @override
  State<SonoraHomePage> createState() => _SonoraHomePageState();
}

class _SonoraHomePageState extends State<SonoraHomePage>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _logoController;
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _audioStateSubscription;
  String _audioStatus = 'ÁUDIO // PREPARANDO';
  Uint8List? _audioBytes;
  PlayerState _playerState = PlayerState.stopped;

  // Sleep Storm Audio Player variables
  AudioPlayer? _sleepAudioPlayer;
  StreamSubscription<PlayerState>? _sleepStateSubscription;
  Uint8List? _sleepAudioBytes;
  PlayerState _sleepPlayerState = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    if (widget.enableStartupAudio) {
      final player = AudioPlayer();
      _audioPlayer = player;
      _audioStateSubscription = player.onPlayerStateChanged.listen((state) {
        if (mounted) {
          setState(() {
            _playerState = state;
            _audioStatus =
                state == PlayerState.playing
                    ? 'ÁUDIO // EM LOOP'
                    : 'ÁUDIO // TOQUE PARA ATIVAR';
          });
        }
      }, onError: _handleAudioError);
      unawaited(_startAmbientAudio(player));
    }

    final sleepPlayer = AudioPlayer();
    _sleepAudioPlayer = sleepPlayer;
    _sleepStateSubscription = sleepPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _sleepPlayerState = state;
        });
      }
    });
  }

  Future<void> _startAmbientAudio(AudioPlayer player) async {
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      _audioBytes ??= (await rootBundle.load('assets/audio/metal.mp3'))
          .buffer
          .asUint8List();
      await player.play(BytesSource(_audioBytes!, mimeType: 'audio/mp3'));
    } catch (error, stackTrace) {
      _handleAudioError(error, stackTrace);
    }
  }

  Future<void> _toggleOrResumeAudio() async {
    final player = _audioPlayer;
    if (player == null) return;
    try {
      if (player.state == PlayerState.playing) {
        await player.pause();
      } else {
        await player.setReleaseMode(ReleaseMode.loop);
        _audioBytes ??= (await rootBundle.load('assets/audio/metal.mp3'))
            .buffer
            .asUint8List();
        await player.play(BytesSource(_audioBytes!, mimeType: 'audio/mp3'));
      }
    } catch (error, stackTrace) {
      _handleAudioError(error, stackTrace);
    }
  }

  Future<void> _toggleSleepAudio() async {
    final player = _sleepAudioPlayer;
    if (player == null) return;
    try {
      if (_sleepPlayerState == PlayerState.playing) {
        await player.pause();
      } else {
        await player.setReleaseMode(ReleaseMode.loop);
        _sleepAudioBytes ??=
            (await rootBundle.load('assets/audio/tempestada.m4a'))
                .buffer
                .asUint8List();
        await player.play(BytesSource(_sleepAudioBytes!, mimeType: 'audio/mp4'));
      }
    } catch (error, stackTrace) {
      debugPrint('Falha ao reproduzir assets/audio/tempestada.m4a: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleAudioError(Object error, StackTrace stackTrace) {
    debugPrint('Falha ao reproduzir assets/audio/metal.mp3: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (mounted) {
      setState(() => _audioStatus = 'ERRO NO ÁUDIO // VERIFIQUE METAL.MP3');
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _logoController.dispose();
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_sleepStateSubscription?.cancel());
    final player = _audioPlayer;
    if (player != null) {
      unawaited(player.dispose());
    }
    final sleepPlayer = _sleepAudioPlayer;
    if (sleepPlayer != null) {
      unawaited(sleepPlayer.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final isSleepActive = _sleepPlayerState == PlayerState.playing;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleOrResumeAudio,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.15),
                  radius: 1.15,
                  colors: [Color(0xFF14182A), _background],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _ambientController,
              builder:
                  (context, child) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _BackdropPainter(
                          _ambientController.value,
                          isPlaying,
                        ),
                      ),
                      CustomPaint(
                        painter: _LightBeamsPainter(
                          _ambientController.value,
                          isPlaying,
                        ),
                      ),
                    ],
                  ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final logoWidth = math.min(
                      360.0,
                      constraints.maxWidth * 0.96,
                    );
                    return Column(
                      children: [
                        const _TopBar(),
                        Expanded(
                          child: Stack(
                            children: [
                              Center(
                                child: AnimatedBuilder(
                                  animation: _logoController,
                                  builder:
                                      (context, child) => _TerlineTLogo(
                                        width: logoWidth,
                                        scale: 1.4,
                                        progress: _logoController.value,
                                      ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'S O N O R A  /  F R E Q U Ê N C I A  V I V A',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _cyan,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    AnimatedBuilder(
                                      animation: _ambientController,
                                      builder:
                                          (context, child) => SizedBox(
                                            width: 230,
                                            height: 38,
                                            child: CustomPaint(
                                              painter: _EqualizerPainter(
                                                _ambientController.value,
                                                isPlaying,
                                              ),
                                            ),
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      isSleepActive
                                          ? 'CHUVA E TEMPESTADE // MODO SONO'
                                          : _audioStatus,
                                      style: TextStyle(
                                        color:
                                            isSleepActive
                                                ? _cyan
                                                : const Color(0xFF778094),
                                        fontSize: 9,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            AnimatedBuilder(
                              animation: _ambientController,
                              builder:
                                  (context, child) => _CyberpunkPyramidButton(
                                    isActive: isSleepActive,
                                    progress: _ambientController.value,
                                    onTap: _toggleSleepAudio,
                                  ),
                            ),
                            const Spacer(),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const _BottomBar(),
                      ],
                    );
                  },
                ),
              ),
            ),
            // Full screen volumetric rain overlay covering the entire screen
            AnimatedBuilder(
              animation: _ambientController,
              builder:
                  (context, child) => IgnorePointer(
                    child: CustomPaint(
                      painter: _CyberRainPainter(
                        _ambientController.value,
                        isSleepActive,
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

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(color: _pink, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        const Text(
          'SONORA',
          style: TextStyle(
            color: Color(0xFF9BA4B8),
            fontSize: 8,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _TerlineTLogo extends StatelessWidget {
  const _TerlineTLogo({
    required this.width,
    required this.progress,
    required this.scale,
  });

  final double width;
  final double progress;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Logo TerlineT',
      child: SizedBox(
        width: width,
        height: 56 * scale,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _MurmurationPainter(progress, scale)),
            ),
            Positioned.fill(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'T',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34 * scale,
                          fontWeight: FontWeight.w100,
                          height: 1,
                        ),
                      ),
                      SizedBox(width: 6 * scale),
                      Text(
                        'E R L I N E',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w200,
                          letterSpacing: 4 * scale,
                        ),
                      ),
                      SizedBox(width: 6 * scale),
                      Text(
                        'T',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34 * scale,
                          fontWeight: FontWeight.w100,
                          height: 1,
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

class _MurmurationPainter extends CustomPainter {
  const _MurmurationPainter(this.progress, this.scale);

  final double progress;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final time = progress * math.pi * 2;
    for (var i = 0; i < 50; i++) {
      final position =
          center +
          Offset(
            math.sin(time + i * 0.4) * math.min(110 * scale, size.width * 0.42),
            math.cos(time + i * 0.6) * math.min(40 * scale, size.height * 0.62),
          );
      final alpha = 0.25 + math.sin(time + i).abs() * 0.3;
      canvas.drawCircle(
        position,
        1.2 * scale,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_MurmurationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.scale != scale;
}

class _CyberpunkPyramidButton extends StatelessWidget {
  const _CyberpunkPyramidButton({
    required this.isActive,
    required this.progress,
    required this.onTap,
  });

  final bool isActive;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Botão Dormir - Modo Tempestade',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: (isActive ? _cyan : _background).withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? _cyan : _pink.withValues(alpha: 0.6),
              width: isActive ? 1.5 : 1,
            ),
            boxShadow: [
              if (isActive)
                BoxShadow(
                  color: _cyan.withValues(alpha: 0.35),
                  blurRadius: 14,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CustomPaint(
                  painter: _PyramidPainter(progress, isActive),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DORMIR',
                    style: TextStyle(
                      color: isActive ? _cyan : Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    isActive ? 'TEMPESTADE // LOOP' : 'MODO SONO',
                    style: const TextStyle(
                      color: Color(0xFF778094),
                      fontSize: 7,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PyramidPainter extends CustomPainter {
  const _PyramidPainter(this.progress, this.isActive);

  final double progress;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final paintLeft =
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF1a1c2e), Color(0xFF0f1221)],
          ).createShader(Rect.fromLTWH(0, 0, size.width / 2, size.height));

    final paintRight =
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF2a2e48), Color(0xFF14182a)],
          ).createShader(
            Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height),
          );

    final apex = Offset(size.width / 2, 2);
    final bottomLeft = Offset(4, size.height - 2);
    final bottomRight = Offset(size.width - 4, size.height - 2);
    final centerBottom = Offset(size.width / 2, size.height - 2);

    // Left face
    final pathLeft =
        Path()
          ..moveTo(apex.dx, apex.dy)
          ..lineTo(bottomLeft.dx, bottomLeft.dy)
          ..lineTo(centerBottom.dx, centerBottom.dy)
          ..close();
    canvas.drawPath(pathLeft, paintLeft);

    // Right face
    final pathRight =
        Path()
          ..moveTo(apex.dx, apex.dy)
          ..lineTo(centerBottom.dx, centerBottom.dy)
          ..lineTo(bottomRight.dx, bottomRight.dy)
          ..close();
    canvas.drawPath(pathRight, paintRight);

    // Neon edges
    final edgeColor = isActive ? _cyan : _pink;
    final glowAlpha = isActive ? 0.95 : 0.5;
    final edgePaint =
        Paint()
          ..color = edgeColor.withValues(alpha: glowAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isActive ? 1.8 : 1.0;

    canvas.drawLine(apex, bottomLeft, edgePaint);
    canvas.drawLine(apex, bottomRight, edgePaint);
    canvas.drawLine(bottomLeft, bottomRight, edgePaint);
    canvas.drawLine(apex, centerBottom, edgePaint);

    if (isActive) {
      final glowPaint =
          Paint()
            ..color = _cyan.withValues(
              alpha: 0.4 + math.sin(progress * math.pi * 2) * 0.2,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height - 2),
          width: size.width * 0.85,
          height: 6,
        ),
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_PyramidPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isActive != isActive;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'CYBERPUNK  ·  IDENTIDADE SONORA',
            style: TextStyle(
              color: Color(0xFF778094),
              fontSize: 8,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(width: 24, height: 1, color: _pink.withValues(alpha: 0.7)),
        const SizedBox(width: 8),
        const Text(
          '01',
          style: TextStyle(color: _cyan, fontSize: 9, letterSpacing: 1.5),
        ),
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.progress, this.isPlaying);

  final double progress;
  final bool isPlaying;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint =
        Paint()
          ..color = _cyan.withValues(alpha: isPlaying ? 0.055 : 0.035)
          ..strokeWidth = 0.6;
    for (var x = 0.0; x < size.width; x += 38) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final wave = Path();
    final baseline = size.height * 0.78;
    final freqMultiplier = isPlaying ? 2.0 : 1.0;
    final ampMultiplier = isPlaying ? 18.0 : 12.0;

    for (var x = 0.0; x <= size.width; x += 3) {
      final envelope = math.sin((x / size.width) * math.pi);
      final y =
          baseline +
          math.sin(
                x * 0.035 * freqMultiplier +
                    progress * math.pi * 2 * freqMultiplier,
              ) *
              ampMultiplier *
              envelope;
      if (x == 0) {
        wave.moveTo(x, y);
      } else {
        wave.lineTo(x, y);
      }
    }
    canvas.drawPath(
      wave,
      Paint()
        ..color = _pink.withValues(alpha: isPlaying ? 0.32 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isPlaying ? 1.5 : 1,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isPlaying != isPlaying;
}

class _LightBeamsPainter extends CustomPainter {
  const _LightBeamsPainter(this.progress, this.isPlaying);

  final double progress;
  final bool isPlaying;

  @override
  void paint(Canvas canvas, Size size) {
    const beamCount = 4;
    final time = progress * math.pi * 2;
    final speed = isPlaying ? 2.2 : 0.5;

    for (var i = 0; i < beamCount; i++) {
      final xOffset = (size.width / (beamCount + 1)) * (i + 1);
      final phase = (time * speed + i * 1.5) % (math.pi * 2);
      final alpha = (math.sin(phase) * 0.5 + 0.5) * (isPlaying ? 0.22 : 0.05);

      final paint =
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _cyan.withValues(alpha: 0),
                (i % 2 == 0 ? _cyan : _pink).withValues(alpha: alpha),
                _pink.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromLTWH(xOffset - 50, 0, 100, size.height));

      canvas.drawRect(Rect.fromLTWH(xOffset - 30, 0, 60, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_LightBeamsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isPlaying != isPlaying;
}

class _CyberRainPainter extends CustomPainter {
  const _CyberRainPainter(this.progress, this.isRaining);

  final double progress;
  final bool isRaining;

  static final List<_RainDrop> _drops = List.generate(
    280,
    (i) => _RainDrop(
      x: (i * 17.3) % 1.0,
      y: (i * 23.7) % 1.0,
      speed: 1.4 + (i % 9) * 0.4,
      length: 35.0 + (i % 7) * 16.0,
      thickness: 0.9 + (i % 3) * 0.7,
      opacity: 0.2 + (i % 5) * 0.15,
      angle: -0.15,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (!isRaining) return;

    for (final drop in _drops) {
      final currentY = ((drop.y + progress * drop.speed) % 1.0) * size.height;
      final currentX = drop.x * size.width;

      final paint =
          Paint()
            ..color = _cyan.withValues(alpha: drop.opacity * 0.9)
            ..strokeWidth = drop.thickness
            ..strokeCap = StrokeCap.round;

      final start = Offset(currentX, currentY);
      final end = Offset(
        currentX + drop.length * drop.angle,
        currentY + drop.length,
      );

      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(_CyberRainPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isRaining != isRaining;
}

class _RainDrop {
  const _RainDrop({
    required this.x,
    required this.y,
    required this.speed,
    required this.length,
    required this.thickness,
    required this.opacity,
    required this.angle,
  });

  final double x;
  final double y;
  final double speed;
  final double length;
  final double thickness;
  final double opacity;
  final double angle;
}

class _EqualizerPainter extends CustomPainter {
  const _EqualizerPainter(this.progress, this.isPlaying);

  final double progress;
  final bool isPlaying;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 37;
    final gap = 3.0;
    final barWidth = (size.width - gap * (count - 1)) / count;
    final multiplier = isPlaying ? 1.35 : 0.45;
    for (var i = 0; i < count; i++) {
      final wave =
          (math.sin(
                i * 0.58 +
                    progress * math.pi * 2 * (isPlaying ? 2.0 : 1.0),
              ) +
              1) /
          2.0;
      final secondary =
          (math.sin(i * 0.2 - progress * math.pi * 4) + 1) / 2.0;
      final height = (5 + wave * 23 * (0.35 + secondary * 0.65)) * multiplier;
      final left = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, (size.height - height) / 2, barWidth, height),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (i % 9 == 0 ? _pink : _cyan).withValues(
            alpha: (0.42 + wave * 0.48) * (isPlaying ? 1.0 : 0.6),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_EqualizerPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isPlaying != isPlaying;
}
