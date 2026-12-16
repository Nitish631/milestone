
import 'package:milestone/DTOs/stone.dart';

class Routine {
  final int routineId;
  final List<StoneItem> stones;
  final String day;

  const Routine({
    required this.routineId,
    required this.stones,
    required this.day,
  });
}
