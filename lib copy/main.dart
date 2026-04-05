import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

void main() {
  runApp(const PremiumStopwatchApp());
}

class PremiumStopwatchApp extends StatelessWidget {
  const PremiumStopwatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Premium Stopwatch',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Duration _uiRefreshRate = Duration(milliseconds: 16);

  final Stopwatch _stopwatch = Stopwatch();
  final ScrollController _lapScrollController = ScrollController();
  Timer? _stopwatchUiTimer;
  Duration _stopwatchElapsed = Duration.zero;
  final List<Duration> _laps = [];

  @override
  void dispose() {
    _stopwatchUiTimer?.cancel();
    _lapScrollController.dispose();
    super.dispose();
  }

  void _toggleStartPause() {
    _stopwatch.isRunning ? _pauseStopwatch() : _startStopwatch();
  }

  void _reset() {
    _resetStopwatch();
  }

  bool get _isCurrentModeRunning {
    return _stopwatch.isRunning;
  }

  double get _ringProgress {
    return (_stopwatchElapsed.inMilliseconds % 60000) / 60000;
  }

  Widget _buildCenterContent() {
    return TimerDisplay(
      duration: _stopwatchElapsed,
      showMilliseconds: true,
      title: 'Stopwatch',
    );
  }

  void _startStopwatch() {
    if (_stopwatch.isRunning) {
      return;
    }

    _stopwatch.start();
    _stopwatchUiTimer?.cancel();
    _stopwatchUiTimer = Timer.periodic(_uiRefreshRate, (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _stopwatchElapsed = _stopwatch.elapsed;
      });
    });

    setState(() {
      _stopwatchElapsed = _stopwatch.elapsed;
    });
  }

  void _pauseStopwatch() {
    _stopwatch.stop();
    _stopwatchUiTimer?.cancel();

    setState(() {
      _stopwatchElapsed = _stopwatch.elapsed;
    });
  }

  void _resetStopwatch() {
    _stopwatch.stop();
    _stopwatch.reset();
    _stopwatchUiTimer?.cancel();

    setState(() {
      _stopwatchElapsed = Duration.zero;
      _laps.clear();
    });
  }

  void _addLap() {
    if (!_stopwatch.isRunning) {
      return;
    }

    setState(() {
      _laps.add(_stopwatchElapsed);
    });
  }

  String _formatLapTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final hundredths = ((duration.inMilliseconds % 1000) / 10).floor();

    final main = hours > 0
        ? '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return '$main.${hundredths.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final ringSize = math.min(size.width * 0.78, 360.0);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.15,
            colors: [Color(0xFF1C1D24), Color(0xFF121212), Color(0xFF0E0E10)],
            stops: [0.0, 0.58, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    Center(
                      child: CircularProgressWidget(
                        progress: _ringProgress,
                        size: ringSize,
                        child: _buildCenterContent(),
                      ),
                    ),
                    const Spacer(flex: 2),
                    ControlButtons(
                      isRunning: _isCurrentModeRunning,
                      onToggleStartPause: _toggleStartPause,
                      onReset: _reset,
                      onLap: _addLap,
                    ),
                    const SizedBox(height: 30),
                    if (_laps.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        height: 170,
                        child: ListView.builder(
                          controller: _lapScrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: _laps.length,
                          itemBuilder: (context, index) {
                            final lapNumber = index + 1;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                'Lap $lapNumber - ${_formatLapTime(_laps[index])}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class TimerDisplay extends StatelessWidget {
  const TimerDisplay({
    super.key,
    required this.duration,
    required this.showMilliseconds,
    required this.title,
  });

  final Duration duration;
  final bool showMilliseconds;
  final String title;

  String _formatMainTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatMilliseconds(Duration duration) {
    final hundredths = ((duration.inMilliseconds % 1000) / 10).floor();
    return '.${hundredths.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    final mainFontSize = shortestSide * 0.15;
    final milliFontSize = shortestSide * 0.08;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.74),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _formatMainTime(duration),
          style: TextStyle(
            color: Colors.white,
            fontSize: mainFontSize.clamp(48.0, 72.0),
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            height: 1,
          ),
        ),
        if (showMilliseconds) ...[
          const SizedBox(height: 10),
          Text(
            _formatMilliseconds(duration),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: milliFontSize.clamp(24.0, 36.0),
              fontWeight: FontWeight.w400,
              letterSpacing: 0.8,
              height: 1,
            ),
          ),
        ],
      ],
    );
  }
}

class CircularProgressWidget extends StatelessWidget {
  const CircularProgressWidget({
    super.key,
    required this.progress,
    required this.size,
    required this.child,
  });

  final double progress;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final normalizedProgress = progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: normalizedProgress),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, _) {
        return CustomPaint(
          painter: _RingPainter(progress: animatedProgress),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final strokeWidth = size.width * 0.085;
    final radius = (size.width - strokeWidth) / 2;

    // 🔥 Fix seam (IMPORTANT)
    const startAngle = -math.pi / 2 + 0.002;

    final trackPaint = Paint()
      ..color = const Color(0xFF272833).withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final sweep = (2 * math.pi) * progress;

    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // 🔥 Strong smooth gradient
    final gradient = SweepGradient(
      startAngle: 0,
      endAngle: 2 * math.pi,
      colors: const [Color(0xFFCC8A5E), Color(0xFFE6A57A), Color(0xFFCC8A5E)],
      stops: const [0.0, 0.5, 1.0],
      transform: GradientRotation(startAngle),
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap
          .round // ✅ keep round
      ..isAntiAlias = true;

    if (sweep > 0) {
      canvas.drawArc(arcRect, startAngle, sweep, false, progressPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class ControlButtons extends StatelessWidget {
  const ControlButtons({
    super.key,
    required this.isRunning,
    required this.onToggleStartPause,
    required this.onReset,
    required this.onLap,
  });

  final bool isRunning;
  final VoidCallback onToggleStartPause;
  final VoidCallback onReset;
  final VoidCallback onLap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _RoundOutlineButton(
          icon: isRunning ? Icons.pause : Icons.play_arrow,
          onTap: onToggleStartPause,
        ),
        if (isRunning) _RoundOutlineButton(icon: Icons.flag, onTap: onLap),
        _RoundOutlineButton(icon: Icons.close, onTap: onReset),
      ],
    );
  }
}

class _RoundOutlineButton extends StatelessWidget {
  const _RoundOutlineButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final buttonSize =
        MediaQuery.of(context).size.width.clamp(320.0, 480.0) * 0.16;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(buttonSize / 2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          width: buttonSize,
          height: buttonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF2A2D38), width: 2),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B1D25), Color(0xFF111216)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x70000000),
                blurRadius: 14,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: buttonSize * 0.4,
            color: const Color(0xFFE8E8E8),
          ),
        ),
      ),
    );
  }
}
