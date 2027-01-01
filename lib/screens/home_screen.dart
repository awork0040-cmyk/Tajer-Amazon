import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import '../utils/store_info.dart';
import 'customer_list_screen.dart';
import 'order_management_screen.dart';
import 'qr_display_screen.dart';
import 'quick_sale_screen.dart';
import 'settings_screen.dart';
import 'sorting_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedPeriodIndex = 0;

  static const Color _bgColor = Color(0xFF151922);
  static const Color _cardColor = Color(0xFF232936);
  static const Color _statsCardColor = Color(0xFF152923);
  static const Color _borderColor = Color(0xFF343C4E);
  static const Color _statsBorderColor = Color(0xFF10B981);
  static const Color _activeTabColor = Color(0xFF3A4150);
  static const Color _accentBlue = Color(0xFF10B981);
  static const Color _sparklineColor = Color(0xFF34D399);
  static const Color _textPrimary = Color(0xFFF3F5F8);
  static const Color _textSecondary = Color(0xFF9AA3B2);

  static const List<String> _periods = ['اليوم', 'أسبوع', 'شهر', '6 أشهر'];
  static const List<String> _salesValues = [
    '1,245,000 د.ع',
    '7,890,000 د.ع',
    '31,420,000 د.ع',
    '184,650,000 د.ع',
  ];
  static const List<String> _salesLabels = [
    'مبيعات اليوم',
    'مبيعات الأسبوع',
    'مبيعات الشهر',
    'مبيعات 6 أشهر',
  ];
  static const List<List<double>> _salesSeries = [
    [0.25, 0.40, 0.35, 0.58, 0.52, 0.78, 0.85],
    [0.30, 0.45, 0.42, 0.60, 0.70, 0.66, 0.90],
    [0.20, 0.38, 0.55, 0.48, 0.72, 0.80, 0.95],
    [0.35, 0.50, 0.47, 0.68, 0.74, 0.86, 1.00],
  ];

  void _openScreen(Widget screen) {
    SoundService.instance.playTap();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _bgColor,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            onPressed: () => SoundService.instance.playTap(),
            icon: const Icon(Icons.notifications_none, color: _textPrimary),
          ),
          title: const Text(
            kStoreName,
            style: const TextStyle(
              color: _textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          actions: [
            IconButton(
              onPressed: () => _openScreen(const SettingsScreen()),
              icon: const Icon(Icons.settings_outlined, color: _textPrimary),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _buildStatsCard(),
              const SizedBox(height: 16),
              _buildDirectSaleCard(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildHalfCard(
                      title: 'إدارة الطلبات',
                      subtitle: 'مراجعة وتأكيد وتوصيل الطلبات',
                      onTap: () => _openScreen(const OrderManagementScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildHalfCard(
                      title: 'الفرز',
                      subtitle: 'توزيع الطلبات على الرفوف والوجبات',
                      onTap: () => _openScreen(const SortingScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildFullCard(
                title: 'قارئ QR',
                subtitle: 'مسح الملصقات لمعرفة تفاصيل الطلبات',
                onTap: () => _openScreen(const QrDisplayScreen()),
              ),
              const SizedBox(height: 14),
              _buildFullCard(
                title: 'العملاء',
                subtitle: 'عرض وإدارة قائمة العملاء',
                onTap: () => _openScreen(const CustomerListScreen()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    final points = _salesSeries[_selectedPeriodIndex];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _statsCardColor.withValues(alpha: 0.96),
            _bgColor.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _statsBorderColor.withValues(alpha: 0.28),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'إحصائيات المبيعات',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                '+12%',
                style: TextStyle(
                  color: _sparklineColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                  child: Text(
                    _salesValues[_selectedPeriodIndex],
                    key: ValueKey(_salesValues[_selectedPeriodIndex]),
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _salesLabels[_selectedPeriodIndex],
            textAlign: TextAlign.left,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: CustomPaint(
              painter: _SalesSparklinePainter(
                values: points,
                lineColor: _sparklineColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _bgColor.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: List.generate(_periods.length, (index) {
                final selected = index == _selectedPeriodIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedPeriodIndex = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? _activeTabColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          _periods[index],
                          style: TextStyle(
                            color: selected ? _textPrimary : _textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectSaleCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _cardColor.withValues(alpha: 0.92),
            _bgColor.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor.withValues(alpha: 0.45), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'البيع المباشر',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'تسجيل عمليات البيع والطباعة الفورية',
            style: TextStyle(
              color: _textSecondary.withValues(alpha: 0.85),
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 18),
          Material(
            color: _accentBlue,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openScreen(const QuickSaleScreen()),
              child: const SizedBox(
                height: 52,
                child: Center(
                  child: Text(
                    'بيع الآن',
                    style: TextStyle(
                      color: _textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHalfCard({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return _AnimatedPressCard(child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          height: 165,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _cardColor.withValues(alpha: 0.88),
                _bgColor.withValues(alpha: 0.82),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor.withValues(alpha: 0.45), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  color: _textSecondary.withValues(alpha: 0.85),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _buildFullCard({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return _AnimatedPressCard(child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                _cardColor.withValues(alpha: 0.86),
                _bgColor.withValues(alpha: 0.82),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor.withValues(alpha: 0.45), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: _textSecondary.withValues(alpha: 0.85),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

class _SalesSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;

  const _SalesSparklinePainter({
    required this.values,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final path = Path();
    final stepX = size.width / (values.length - 1);

    for (var i = 0; i < values.length; i++) {
      final x = i * stepX;
      final clamped = values[i].clamp(0.0, 1.0);
      final y = size.height - (clamped * (size.height - 8)) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SalesSparklinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.lineColor != lineColor;
  }
}


class _AnimatedPressCard extends StatefulWidget {
  final Widget child;
  const _AnimatedPressCard({required this.child});

  @override
  State<_AnimatedPressCard> createState() => _AnimatedPressCardState();
}

class _AnimatedPressCardState extends State<_AnimatedPressCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.98,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.reverse(),
      onTapUp: (_) => _controller.forward(),
      onTapCancel: () => _controller.forward(),
      child: ScaleTransition(
        scale: _controller,
        child: widget.child,
      ),
    );
  }
}
