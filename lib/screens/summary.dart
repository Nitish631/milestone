import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/storage/database.dart';
import 'package:milestone/DTOs/analytic.dart';

class DaySummary {
  final DateTime date;
  double totalPoint;
  double gainedPoint;
  int totalStone;
  int completedStone;

  DaySummary({
    required this.date,
    this.totalPoint = 0,
    this.gainedPoint = 0,
    this.totalStone = 0,
    this.completedStone = 0,
  });
}

class Summary extends StatefulWidget {
  const Summary({super.key});

  @override
  State<Summary> createState() => _SummaryState();
}

class _SummaryState extends State<Summary> {
  final DatabaseHelper db = DatabaseHelper.instance;

  late DateTime weekStart;
  late DateTime currentWeekStart;

  List<DaySummary> weekData = [];

  bool isLoading = true;
  String? errorMessage;

  final Color backgroundColor = const Color.fromARGB(255, 17, 28, 27);
  final Color accentColor = const Color.fromARGB(255, 0, 221, 255);

  @override
  void initState() {
    super.initState();

    currentWeekStart = getWeekStart(DateTime.now());
    weekStart = currentWeekStart;

    loadWeekData();
  }

  DateTime getWeekStart(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);

    return normalizedDate.subtract(Duration(days: normalizedDate.weekday % 7));
  }

  Future<void> loadWeekData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final List<DaySummary> newWeekData = [];

      for (int i = 0; i < 7; i++) {
        final date = weekStart.add(Duration(days: i));

        final DaySummary daySummary = DaySummary(date: date);

        final List<Analytics> analytics = await db.getAnalyticsByDate(date);

        for (final item in analytics) {
          daySummary.totalPoint += item.totalPoint;
          daySummary.gainedPoint += item.totalGainedPoint;
          daySummary.totalStone += item.totalStone;
          daySummary.completedStone += item.totalStoneCompleted;
        }

        newWeekData.add(daySummary);
      }

      if (!mounted) return;

      setState(() {
        weekData = newWeekData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Failed to load analytics';
      });
    }
  }

  void changeWeek(int amount) {
    final newWeek = weekStart.add(Duration(days: amount * 7));

    if (newWeek.isAfter(currentWeekStart)) return;

    setState(() {
      weekStart = newWeek;
    });

    loadWeekData();
  }

  double get totalGainedPoints {
    return weekData.fold(0, (sum, day) => sum + day.gainedPoint);
  }

  double get totalPossiblePoints {
    return weekData.fold(0, (sum, day) => sum + day.totalPoint);
  }

  int get totalCompletedStones {
    return weekData.fold(0, (sum, day) => sum + day.completedStone);
  }

  int get totalStones {
    return weekData.fold(0, (sum, day) => sum + day.totalStone);
  }

  String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}';
  }

  String formatPoints(double points) {
    return points == points.roundToDouble()
        ? points.toInt().toString()
        : points.toStringAsFixed(1);
  }

  String get weekLabel {
    final endDate = weekStart.add(const Duration(days: 6));

    return '${formatDate(weekStart)} - ${formatDate(endDate)}';
  }

  @override
  Widget build(BuildContext context) {
    final bool canGoNext = weekStart.isBefore(currentWeekStart);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Container(
        height: double.infinity,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 20, vertical: 0),
        child: Column(
          children: [
            Container(
              height: 100,
              width: double.infinity,
              margin: EdgeInsets.all(10),
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color.fromARGB(255, 9, 19, 19),
              ),
              child: Column(
                children: [
                  Text(
                    'Weekly Summary',
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    weekLabel,
                    style: GoogleFonts.quicksand(
                      color: Colors.white60,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // WEEKLY CHART
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 9, 19, 19),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color.fromARGB(255, 0, 221, 255),
                        ),
                      )
                    : errorMessage != null
                    ? Center(
                        child: Text(
                          errorMessage!,
                          style: GoogleFonts.quicksand(
                            color: Colors.redAccent,
                            fontSize: 15,
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Points Achieved',
                                style: GoogleFonts.quicksand(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              Text(
                                formatPoints(totalGainedPoints),
                                style: GoogleFonts.quicksand(
                                  color: accentColor,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          Expanded(
                            child: CustomPaint(
                              painter: WeeklyChartPainter(
                                data: weekData,
                                barColor: accentColor,
                                gridColor: Colors.white.withOpacity(0.10),
                                textColor: Colors.white54,
                              ),
                              child: const SizedBox(width: double.infinity),
                            ),
                          ),

                          const SizedBox(height: 12),

                          Row(
                            children: List.generate(7, (index) {
                              return Expanded(
                                child: Center(
                                  child: Text(
                                    [
                                      'Sun',
                                      'Mon',
                                      'Tue',
                                      'Wed',
                                      'Thu',
                                      'Fri',
                                      'Sat',
                                    ][index],
                                    style: GoogleFonts.quicksand(
                                      color: Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 20),

            // WEEKLY DETAILS
            Expanded(
              flex: 5,
              child: Container(
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 9, 19, 19),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Details',
                      style: GoogleFonts.quicksand(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (isLoading)
                      const Expanded(
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Colors.cyanAccent,
                          ),
                        ),
                      )
                    else if (errorMessage != null)
                      Expanded(
                        child: Center(
                          child: Text(
                            'Unable to display daily details',
                            style: GoogleFonts.quicksand(color: Colors.white70),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: weekData.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 9),
                          itemBuilder: (context, index) {
                            final day = weekData[index];

                            final percentage = day.totalPoint > 0
                                ? (day.gainedPoint / day.totalPoint) * 100
                                : 0.0;

                            final isToday = DateUtils.isSameDay(
                              day.date,
                              DateTime.now(),
                            );

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 31, 52, 46),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: isToday
                                      ? accentColor.withOpacity(0.5)
                                      : Colors.white.withOpacity(0.06),
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 52,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          [
                                            'Sun',
                                            'Mon',
                                            'Tue',
                                            'Wed',
                                            'Thu',
                                            'Fri',
                                            'Sat',
                                          ][index],
                                          style: GoogleFonts.quicksand(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${day.date.day}/${day.date.month}',
                                          style: GoogleFonts.quicksand(
                                            color: Colors.white54,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${formatPoints(day.gainedPoint)} / ${formatPoints(day.totalPoint)} pts',
                                              style: GoogleFonts.quicksand(
                                                color: const Color.fromARGB(
                                                  255,
                                                  255,
                                                  181,
                                                  150,
                                                ),
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),

                                            Text(
                                              '${percentage.toStringAsFixed(0)}%',
                                              style: GoogleFonts.quicksand(
                                                color: accentColor,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 7),

                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: (percentage / 100).clamp(
                                              0.0,
                                              1.0,
                                            ),
                                            minHeight: 5,
                                            backgroundColor: Colors.white12,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  accentColor,
                                                ),
                                          ),
                                        ),

                                        const SizedBox(height: 5),

                                        Text(
                                          '${day.completedStone} / ${day.totalStone} stones completed',
                                          style: GoogleFonts.quicksand(
                                            color: const Color.fromARGB(
                                              255,
                                              248,
                                              253,
                                              151,
                                            ),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // WEEK NAVIGATION
            Container(
              height: 70,
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 9, 19, 19),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: isLoading ? null : () => changeWeek(-1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withOpacity(0.3)),
                      minimumSize: const Size(105, 43),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Previous',
                      style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),

                  const SizedBox(width: 25),

                  OutlinedButton(
                    onPressed: isLoading || !canGoNext
                        ? null
                        : () => changeWeek(1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentColor,
                      side: BorderSide(
                        color: canGoNext ? accentColor : Colors.white24,
                      ),
                      minimumSize: const Size(85, 43),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Next',
                      style: GoogleFonts.quicksand(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeeklyChartPainter extends CustomPainter {
  final List<DaySummary> data;
  final Color barColor;
  final Color gridColor;
  final Color textColor;

  WeeklyChartPainter({
    required this.data,
    required this.barColor,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final double maxValue = data
        .map((e) => e.gainedPoint)
        .fold<double>(0, (a, b) => a > b ? a : b);

    final double chartMax = maxValue == 0 ? 10 : maxValue * 1.2;

    const double leftPadding = 8;
    const double rightPadding = 8;
    const double topPadding = 12;
    const double bottomPadding = 5;

    final chartWidth = size.width - leftPadding - rightPadding;
    final chartHeight = size.height - topPadding - bottomPadding;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Horizontal grid lines
    for (int i = 0; i <= 4; i++) {
      final y = topPadding + (chartHeight / 4) * i;

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );
    }

    final double sectionWidth = chartWidth / 7;
    final double barWidth = sectionWidth * 0.42;

    final barPaint = Paint()
      ..color = barColor
      ..style = PaintingStyle.fill;

    final valueStyle = TextStyle(
      color: textColor,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    for (int i = 0; i < data.length; i++) {
      final value = data[i].gainedPoint;

      final barHeight = (value / chartMax) * chartHeight;

      final centerX = leftPadding + sectionWidth * i + sectionWidth / 2;

      final top = topPadding + chartHeight - barHeight;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX - barWidth / 2,
          top,
          barWidth,
          barHeight > 0 ? barHeight : 2,
        ),
        const Radius.circular(6),
      );

      canvas.drawRRect(rect, barPaint);

      if (value > 0) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: value == value.roundToDouble()
                ? value.toInt().toString()
                : value.toStringAsFixed(1),
            style: valueStyle,
          ),
          textDirection: TextDirection.ltr,
        );

        textPainter.layout();

        textPainter.paint(
          canvas,
          Offset(
            centerX - textPainter.width / 2,
            (top - textPainter.height - 5).clamp(0.0, size.height),
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant WeeklyChartPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.barColor != barColor;
  }
}
