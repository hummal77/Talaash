import 'dart:math';

/// Builds an analysis result in exactly the shape the AI API returns.
/// Used only for demo data and the offline demo.

const _info = {
  'elbow': ['Elbow action', 'کہنی کا ایکشن', 'How much the bowling arm straightens during delivery. The ICC legal limit is 15°.', 0.20],
  'knee': ['Front-knee brace', 'اگلے گھٹنے کی مضبوطی', 'A straight, firm front knee at release turns run-up speed into ball speed.', 0.20],
  'separation': ['Hip–shoulder separation', 'کولہے اور کندھے کا فرق', 'The twist between hips and shoulders at landing. More twist stores more energy.', 0.15],
  'runup': ['Run-up rhythm', 'رن اپ کی روانی', 'A smooth, straight run-up that builds speed into the crease.', 0.15],
  'balance': ['Balance at release', 'ریلیز پر توازن', 'Head staying over the front foot when the ball is released.', 0.15],
  'arm_speed': ['Arm speed', 'بازو کی رفتار', 'How fast the bowling arm rotates. Relative to other players, not ball speed in km/h.', 0.15],
};

const _faults = {
  'elbow': 'Your elbow straightens by about 14°, close to the 15° limit.',
  'knee': 'Your front knee bends at release instead of staying braced near 170°.',
  'separation': 'Your hips and shoulders turn together, so you lose stored energy.',
  'runup': 'Your run-up loses rhythm or slows down before the crease.',
  'balance': 'Your head falls away from your front foot at release.',
  'arm_speed': 'Your arm speed is below the level of strong fast bowlers.',
};

const _drills = {
  'elbow': ['Wall bowling', 'دیوار کے ساتھ بولنگ', 'Stand side-on 1 m from a wall and bowl without the ball, keeping the arm straight past the wall.', '3 sets × 10'],
  'knee': ['Front-leg block', 'اگلی ٹانگ کا بلاک', 'Walk two steps, plant the front leg straight and hold for 2 seconds before releasing.', '3 sets × 8'],
  'separation': ['Medicine-ball throws', 'میڈیسن بال تھرو', 'Side-on throws, leading with the hips and letting the shoulders follow. A water bottle works too.', '3 sets × 8'],
  'runup': ['Marked run-up', 'نشان والا رن اپ', 'Place stones or cones at every 4th step and hit them on each run-up.', '10 run-ups'],
  'balance': ['Freeze at release', 'ریلیز پر رکیں', 'Bowl at half pace and freeze at release. Your head should be above your front foot.', '2 sets × 10'],
  'arm_speed': ['Fast-arm shadow bowling', 'تیز بازو شیڈو بولنگ', 'Bowl without a ball, focusing only on whipping the arm over as fast as possible.', '3 sets × 10'],
};

String _display(String k, int s, Random r) => switch (k) {
      'elbow' => '${(18 - s / 7).clamp(2, 25).round()}°',
      'knee' => '${(130 + s * 0.45).round()}°',
      'separation' => '${(8 + s * 0.3).round()}°',
      'runup' => '${(60 + s * 0.4).round()}%',
      'balance' => '${(0.45 - s * 0.004).clamp(0.03, 0.5).toStringAsFixed(2)}× height',
      _ => '${(500 + s * 13).round()}°/s',
    };

Map<String, dynamic> sampleResult(int seed, String name, {int? target}) {
  final r = Random(seed);
  final base = target ?? 45 + r.nextInt(50);
  final scores = <String, int>{};
  for (final k in _info.keys) {
    scores[k] = (base + r.nextInt(31) - 15).clamp(20, 99).toInt();
  }
  var total = 0.0;
  scores.forEach((k, v) => total += v * (_info[k]![3] as double));
  final t = total.round();
  String status(int s) => s >= 75 ? 'good' : (s >= 50 ? 'ok' : 'work');
  final sub = [
    for (final k in _info.keys)
      {
        'key': k,
        'name': _info[k]![0],
        'name_ur': _info[k]![1],
        'what': _info[k]![2],
        'score': scores[k],
        'status': status(scores[k]!),
        'display': _display(k, scores[k]!, r),
        'weight': _info[k]![3],
      }
  ];
  final weak = scores.keys.where((k) => scores[k]! < 75).toList()..sort((a, b) => scores[a]!.compareTo(scores[b]!));
  final faults = [
    for (final k in weak) {'key': k, 'text': _faults[k], 'severity': scores[k]! < 50 ? 'high' : 'medium'}
  ];
  final drills = [
    for (final k in (weak.isEmpty ? ['arm_speed', 'balance'] : weak.take(3)))
      {'title': _drills[k]![0], 'title_ur': _drills[k]![1], 'how': _drills[k]![2], 'reps': _drills[k]![3]}
  ];
  final best = scores.keys.reduce((a, b) => scores[a]! >= scores[b]! ? a : b);
  final tier = t >= 85
      ? ['Exceptional', 'غیر معمولی']
      : t >= 70
          ? ['High potential', 'زبردست صلاحیت']
          : t >= 55
              ? ['Promising', 'امید افزا']
              : ['Developing', 'سیکھ رہے ہیں'];
  final first = name.split(' ').first;
  return {
    'talent_score': t,
    'tier': {'label': tier[0], 'label_ur': tier[1]},
    'confidence': 82 + r.nextInt(17),
    'sub_scores': sub,
    'faults': faults,
    'drills': drills,
    'coach': {
      'summary_en': 'Well done, $first! Your talent score is $t/100: ${tier[0]}. '
          'Your strongest area is ${(_info[best]![0] as String).toLowerCase()}.',
      'summary_ur': 'شاباش $first! آپ کا ٹیلنٹ اسکور $t/100 ہے: ${tier[1]}۔ آپ کی سب سے مضبوط چیز ${_info[best]![1]} ہے۔',
      'tips_en': [for (final k in weak.take(3)) _faults[k]],
      'tips_ur': [for (final k in weak.take(3)) '${_info[k]![1]} پر کام کریں۔ نیچے دی گئی مشقیں روزانہ کریں۔'],
      'source': 'sample',
    },
    'warnings': <String>[],
    'events': {'bowling_arm': r.nextInt(5) == 0 ? 'left' : 'right'},
  };
}
