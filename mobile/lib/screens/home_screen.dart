import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/chess_widgets.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onPlayNow;
  final VoidCallback onOpenPuzzles;
  final VoidCallback onOpenLeaderboard;
  final bool hasSavedGame;
  final VoidCallback onResumeGame;
  final Map<String, dynamic>? stats;
  final VoidCallback? onOpenStats;

  const HomeScreen({
    super.key,
    required this.onPlayNow,
    required this.onOpenPuzzles,
    required this.onOpenLeaderboard,
    required this.hasSavedGame,
    required this.onResumeGame,
    required this.stats,
    this.onOpenStats,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HomeMetrics.pageGutter,
        20,
        HomeMetrics.pageGutter,
        28,
      ),
      children: [
        _HomeEntrance(delay: Duration.zero, child: const _BrandHeader()),
        const SizedBox(height: 22),
        _HomeEntrance(
          delay: const Duration(milliseconds: 55),
          child: HeroCard(
            onPlayNow: onPlayNow,
            hasSavedGame: hasSavedGame,
            onResumeGame: onResumeGame,
          ),
        ),
        const SizedBox(height: 28),
        const _SectionLabel(
          title: 'LATIHAN & KOMPETISI',
          detail: 'Pilih langkah berikutnya',
        ),
        const SizedBox(height: 12),
        _HomeEntrance(
          delay: const Duration(milliseconds: 130),
          child: MenuCard(
            title: 'Tantangan puzzle',
            detail: 'Uji insting dan temukan langkah terbaik.',
            icon: const ChessPieceGlyph(piece: 'N', squareSize: 32),
            accent: AppColors.lime,
            onTap: onOpenPuzzles,
          ),
        ),
        const SizedBox(height: 10),
        _HomeEntrance(
          delay: const Duration(milliseconds: 195),
          child: MenuCard(
            title: 'Papan peringkat',
            detail: 'Lihat posisi pemain dan raih peringkat lebih tinggi.',
            icon: const Icon(Icons.emoji_events_rounded, size: 23),
            accent: AppColors.gold,
            dark: true,
            onTap: onOpenLeaderboard,
          ),
        ),
        const SizedBox(height: 28),
        const _SectionLabel(
          title: 'PROGRES PERMAINAN',
          detail: 'Setiap pertandingan berarti',
        ),
        const SizedBox(height: 12),
        _HomeEntrance(
          delay: const Duration(milliseconds: 260),
          child: _ProgressCard(
            stats: stats ?? _emptyStats,
            onTap: onOpenStats,
            isGuest: onOpenStats == null,
          ),
        ),
      ],
    );
  }
}

const _emptyStats = <String, dynamic>{
  'total_matches': 0,
  'wins': 0,
  'losses': 0,
  'draws': 0,
  'win_rate': 0,
  'total_xp': 0,
};

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.inkDark,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A182B23),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.grid_4x4_rounded,
          color: AppColors.lime,
          size: 24,
        ),
      ),
      const SizedBox(width: 12),
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CHESSWAR', style: HomeText.brand),
          SizedBox(height: 3),
          Text('RUANG STRATEGI', style: HomeText.eyebrow),
        ],
      ),
      const Spacer(),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: .72),
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 6, color: AppColors.ink),
            SizedBox(width: 6),
            Text('STRATEGI', style: HomeText.badge),
          ],
        ),
      ),
    ],
  );
}

class HeroCard extends StatelessWidget {
  final VoidCallback onPlayNow;
  final bool hasSavedGame;
  final VoidCallback onResumeGame;

  const HeroCard({
    super.key,
    required this.onPlayNow,
    required this.hasSavedGame,
    required this.onResumeGame,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(HomeMetrics.heroRadius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x24182B23),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(HomeMetrics.heroRadius),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.inkDark, Color(0xFF223D31), AppColors.ink],
            stops: [0, .56, 1],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _BoardTexturePainter()),
              ),
            ),
            Positioned(
              top: -42,
              right: -42,
              child: Container(
                width: 142,
                height: 142,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .06),
                    width: 1.2,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 23, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.lime,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'GILIRANMU MENENTUKAN',
                        style: HomeText.heroEyebrow,
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.ssid_chart_rounded,
                        size: 19,
                        color: AppColors.lime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  const Text(
                    'Satu langkah.\nBanyak kemungkinan.',
                    style: HomeText.heroHeadline,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Asah strategi. Hadapi lawan pilihanmu.',
                    style: HomeText.heroSubtitle,
                  ),
                  const SizedBox(height: 20),
                  const Center(child: _MiniBoard()),
                  const SizedBox(height: 21),
                  _Pressable(
                    onTap: onPlayNow,
                    radius: HomeMetrics.buttonRadius,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 56),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [HomeColors.ctaTop, HomeColors.ctaBottom],
                        ),
                        borderRadius: BorderRadius.circular(
                          HomeMetrics.buttonRadius,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x4DD65F3D),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.white,
                            size: 21,
                          ),
                          SizedBox(width: 10),
                          Text('MASUK KE ARENA', style: HomeText.cta),
                        ],
                      ),
                    ),
                  ),
                  if (hasSavedGame) ...[
                    const SizedBox(height: 10),
                    _Pressable(
                      onTap: onResumeGame,
                      radius: HomeMetrics.buttonRadius,
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 50),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .07),
                          border: Border.all(
                            color: AppColors.lime.withValues(alpha: .52),
                          ),
                          borderRadius: BorderRadius.circular(
                            HomeMetrics.buttonRadius,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.replay_rounded,
                              color: AppColors.lime,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text('LANJUTKAN PERMAINAN', style: HomeText.resume),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MiniBoard extends StatefulWidget {
  const _MiniBoard();

  @override
  State<_MiniBoard> createState() => _MiniBoardState();
}

class _MiniBoardState extends State<_MiniBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  static const _pieces = <String?>[
    'r',
    'n',
    null,
    'q',
    'k',
    'p',
    'p',
    'p',
    'p',
    'p',
    null,
    null,
    'N',
    null,
    null,
    'P',
    'P',
    'P',
    'P',
    'P',
    'R',
    'N',
    'B',
    'Q',
    'K',
  ];

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _float,
    builder:
        (context, child) => Transform.translate(
          offset: Offset(0, sin(_float.value * pi) * 3),
          child: Transform.rotate(angle: -.025, child: child),
        ),
    child: Container(
      width: 190,
      height: 190,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.lime, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3A000000),
            blurRadius: 16,
            offset: Offset(0, 9),
          ),
          BoxShadow(color: Color(0x20D0DE83), blurRadius: 3, spreadRadius: 1),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _pieces.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
          ),
          itemBuilder: (context, index) {
            final isDark = ((index ~/ 5) + (index % 5)).isOdd;
            final piece = _pieces[index];
            return Container(
              color: isDark ? AppColors.boardDark : AppColors.boardLight,
              alignment: Alignment.center,
              child:
                  piece == null
                      ? null
                      : ChessPieceGlyph(piece: piece, squareSize: 31),
            );
          },
        ),
      ),
    ),
  );
}

class MenuCard extends StatelessWidget {
  final String title;
  final String detail;
  final Widget icon;
  final Color accent;
  final bool dark;
  final VoidCallback onTap;

  const MenuCard({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) => _Pressable(
    onTap: onTap,
    radius: HomeMetrics.cardRadius,
    child: Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: dark ? AppColors.inkDark : AppColors.white,
        border: Border.all(color: dark ? AppColors.inkDark : AppColors.line),
        borderRadius: BorderRadius.circular(HomeMetrics.cardRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C182B23),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: dark ? .18 : .22),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: accent.withValues(alpha: .18)),
            ),
            child: Center(child: icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: dark ? HomeText.menuTitleLight : HomeText.menuTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: dark ? HomeText.menuDetailLight : HomeText.menuDetail,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 15,
            color: dark ? AppColors.lime : HomeColors.secondaryText,
          ),
        ],
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  final VoidCallback? onTap;
  final bool isGuest;

  const _ProgressCard({
    required this.stats,
    required this.onTap,
    required this.isGuest,
  });

  int _value(String key) => stats[key] is num ? (stats[key] as num).toInt() : 0;

  @override
  Widget build(BuildContext context) {
    final total = _value('total_matches');
    final winRate = ((stats['win_rate'] as num? ?? 0) * 100).round();
    return _Pressable(
      onTap: onTap,
      radius: HomeMetrics.cardRadius,
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(HomeMetrics.cardRadius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C182B23),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.lime.withValues(alpha: .32),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: AppColors.ink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ringkasan permainan',
                        style: HomeText.progressTitle,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isGuest
                            ? 'Masuk untuk menyimpan progres dan riwayat.'
                            : total == 0
                            ? 'Statistikmu dimulai dari pertandingan pertama.'
                            : '$total pertandingan tercatat',
                        style: HomeText.progressDetail,
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: HomeColors.secondaryText,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.line),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatValue(label: 'GAME', value: '${_value('total_matches')}'),
                _StatValue(label: 'MENANG', value: '${_value('wins')}'),
                _StatValue(label: 'KALAH', value: '${_value('losses')}'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatValue(label: 'REMIS', value: '${_value('draws')}'),
                _StatValue(label: 'WIN RATE', value: '$winRate%'),
                _StatValue(label: 'TOTAL XP', value: '${_value('total_xp')}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  final String label;
  final String value;

  const _StatValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: HomeText.statValue),
        const SizedBox(height: 4),
        Text(label, style: HomeText.statLabel),
      ],
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final String detail;

  const _SectionLabel({required this.title, required this.detail});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(child: Text(title, style: HomeText.sectionTitle)),
      Text(detail, style: HomeText.sectionDetail),
    ],
  );
}

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;

  const _Pressable({
    required this.child,
    required this.onTap,
    required this.radius,
  });

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.onTap == null ? null : (_) => _setPressed(true),
    onPointerUp: widget.onTap == null ? null : (_) => _setPressed(false),
    onPointerCancel: widget.onTap == null ? null : (_) => _setPressed(false),
    child: AnimatedScale(
      scale: _pressed ? .985 : 1,
      duration: HomeMetrics.pressDuration,
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: HomeMetrics.pressDuration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow:
              widget.onTap == null
                  ? const []
                  : [
                    BoxShadow(
                      color: const Color(
                        0xFF182B23,
                      ).withValues(alpha: _pressed ? .04 : .09),
                      blurRadius: _pressed ? 5 : 9,
                      offset: Offset(0, _pressed ? 1 : 3),
                    ),
                  ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.radius),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(widget.radius),
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

class _HomeEntrance extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const _HomeEntrance({required this.child, required this.delay});

  @override
  State<_HomeEntrance> createState() => _HomeEntranceState();
}

class _HomeEntranceState extends State<_HomeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HomeMetrics.entranceDuration,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, .045),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(position: _slide, child: widget.child),
  );
}

class _BoardTexturePainter extends CustomPainter {
  const _BoardTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint =
        Paint()
          ..color = Colors.white.withValues(alpha: .035)
          ..strokeWidth = 1;
    const step = 34.0;
    for (var x = 0.0; x < size.width; x += step) {
      for (var y = 0.0; y < size.height; y += step) {
        if (((x ~/ step) + (y ~/ step)).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, step, step), linePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardTexturePainter oldDelegate) => false;
}
