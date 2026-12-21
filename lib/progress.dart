import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'grove.dart';

const dailyPrizes = [20, 25, 30, 35, 40, 50, 80];
const themePrices = [0, 60, 100, 150];
const guidePrice = 25;
const playtest = bool.fromEnvironment('BLOOMFLOW_PLAYTEST');

int calendarDay(DateTime date) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).difference(DateTime.utc(2000)).inDays;

typedef Milestone = ({
  String title,
  String detail,
  int count,
  int goal,
  int prize,
});

// Level order before version 2 saves. Older saves stored levels by position
// in this list; newer saves store them by name, so levels can be reordered.
const legacyOrder = [
  'First light',
  'Moon lilies',
  'Forked river',
  'Silver cascade',
  'The twin canopies',
  'Parallel springs',
  'High meadow',
  'Rain garden',
  'Lilac bend',
  'Dappled steps',
  'Honey brook',
  'Pale iris',
  'Orchid pool',
  'Low tide',
  'Dragonfly reeds',
  'The lookout',
  'Water stairs',
  'Wild mint',
  'Starfall',
  'Two lanterns',
  'Crescent path',
  'Midnight rain',
  'Firefly hollow',
  'Velvet sky',
  'Glass orchard',
  'Rosy fingers',
  'Light maze',
  'Dawn chorus',
  'The four mirrors',
  'Eternal spring',
];

class Progress {
  final SharedPreferences? _storage;
  Progress([this._storage]);
  static const key = 'garden.v1', version = 2;
  static const saveKey = playtest ? '$key.playtest' : key;
  bool canAfford(int price) => playtest || coins >= price;

  int coins = 0, theme = 0, guides = 0, day = 0, claims = 0;
  int? lastDay, active;
  // assisted: a hint or guide was used in the current attempt.
  bool sound = true, music = true, guided = false, assisted = false;
  // The player has seen the tutorial.
  bool taught = false;
  final actions = <int>[];
  final owned = {0}, collected = <int>{};
  final best = <int, int>{};
  // Levels whose best result was earned with a hint or guide.
  final hinted = <int>{};

  static Progress read(SharedPreferences storage) {
    final raw = storage.getString(saveKey);
    if (raw == null) return Progress(storage);
    try {
      return Progress(storage).._load(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Keep the unreadable save aside and start fresh instead of crashing.
      storage.setString('$saveKey.unreadable', raw);
      return Progress(storage);
    }
  }

  void _load(Map<String, dynamic> data) {
    T value<T>(String k, T fallback) => data[k] is T ? data[k] as T : fallback;
    List<int> ints(String k) =>
        value<List>(k, const []).whereType<int>().toList();
    final legacy = value<int>('version', 1) < version;
    final names = {for (final (i, g) in groves.indexed) g.name: i};
    int? level(Object? id) => legacy
        ? (id is int && id >= 0 && id < legacyOrder.length
              ? names[legacyOrder[id]]
              : null)
        : names[id];

    coins = value('coins', 0).clamp(0, 1 << 30);
    guides = value('guides', 0).clamp(0, 1 << 30);
    claims = value('claims', 0).clamp(0, 1 << 30);
    owned.addAll(ints('owned').where((i) => i >= 0 && i < themePrices.length));
    theme = value('theme', 0);
    if (!owned.contains(theme)) theme = 0;
    day = value('day', 0).clamp(0, dailyPrizes.length);
    lastDay = data['lastDay'] is int ? data['lastDay'] as int : null;
    if (day == 0) lastDay = null;
    sound = value('effects', true);
    music = value('music', true);
    taught = value('taught', false);
    collected.addAll(
      ints('collected').where((i) => i >= 0 && i < badges.length),
    );

    final scores = value<Map>('best', const {});
    scores.forEach((id, moves) {
      final i = level(legacy ? int.tryParse('$id') : id);
      if (i != null && moves is int && moves >= groves[i].par) best[i] = moves;
    });
    for (final id in value<List>('hinted', const [])) {
      final i = level(id);
      if (i != null && best.containsKey(i)) hinted.add(i);
    }

    active = level(data['active']);
    final current = active == null ? null : groves[active!];
    final moves = ints('actions');
    if (current != null &&
        moves.every((a) => a >= 0 && a < current.totalActions)) {
      actions.addAll(moves);
      guided = value('guided', false);
      assisted = value('assisted', guided);
    } else {
      active = null;
    }
  }

  Future<bool> save() async {
    if (_storage == null) return true;
    return _storage.setString(
      saveKey,
      jsonEncode({
        'version': version,
        'coins': coins,
        'guides': guides,
        'theme': theme,
        'day': day,
        'claims': claims,
        'lastDay': lastDay,
        'active': active == null ? null : groves[active!].name,
        'guided': guided,
        'assisted': assisted,
        'effects': sound,
        'music': music,
        'taught': taught,
        'actions': actions,
        'owned': owned.toList(),
        'collected': collected.toList(),
        'best': {for (final e in best.entries) groves[e.key].name: e.value},
        'hinted': [for (final i in hinted) groves[i].name],
      }),
    );
  }

  bool unlocked(int i) =>
      playtest || i < 6 || best.containsKey(i - 1) || best.containsKey(i);
  int get next {
    if (active != null) return active!;
    for (var i = 0; i < groves.length; i++) {
      if (!best.containsKey(i) && unlocked(i)) return i;
    }
    return -1;
  }

  // Three stars at par, two within two extra moves, otherwise one.
  // A hint or guide limits the result to two stars.
  static int rate(int par, int moves, {bool assisted = false}) {
    final extra = moves - par;
    final stars = extra <= 0
        ? 3
        : extra <= 2
        ? 2
        : 1;
    return assisted ? math.min(stars, 2) : stars;
  }

  int stars(int i) => best.containsKey(i)
      ? rate(groves[i].par, best[i]!, assisted: hinted.contains(i))
      : 0;

  int get totalStars => best.keys.fold(0, (n, i) => n + stars(i));
  int finish(int i, int moves) {
    final old = stars(i);
    final now = rate(groves[i].par, moves, assisted: assisted);
    if (!best.containsKey(i) || now > old || (now == old && moves < best[i]!)) {
      best[i] = moves;
      assisted ? hinted.add(i) : hinted.remove(i);
    }
    final earned = (old == 0 ? 10 : 0) + 5 * (stars(i) - old);
    coins += earned;
    active = null;
    actions.clear();
    guided = false;
    assisted = false;
    return earned;
  }

  bool available(int today) => lastDay == null || today > lastDay!;
  int dailyIndex(int today) {
    if (!available(today)) return day - 1;
    return lastDay == today - 1 ? day % dailyPrizes.length : 0;
  }

  void claimDaily(int today) {
    if (!available(today)) return;
    day = dailyIndex(today) + 1;
    coins += dailyPrizes[day - 1];
    claims++;
    lastDay = today;
  }

  List<Milestone> get badges => [
    (
      title: 'First bloom',
      detail: 'Restore a grove',
      count: best.length,
      goal: 1,
      prize: 20,
    ),
    (
      title: 'Perfect light',
      detail: 'Finish at par',
      count: best.keys.where((i) => stars(i) == 3).length,
      goal: 1,
      prize: 15,
    ),
    (
      title: 'Early bird',
      detail: 'Collect three daily prizes',
      count: claims,
      goal: 3,
      prize: 30,
    ),
    (
      title: 'Garden keeper',
      detail: 'Restore six groves',
      count: best.length,
      goal: 6,
      prize: 40,
    ),
    (
      title: 'New horizons',
      detail: 'Own two extra themes',
      count: owned.length - 1,
      goal: 2,
      prize: 35,
    ),
    (
      title: 'Starlight',
      detail: 'Collect 36 stars',
      count: totalStars,
      goal: 36,
      prize: 60,
    ),
    (
      title: 'In full bloom',
      detail: 'Restore every grove',
      count: best.length,
      goal: groves.length,
      prize: 100,
    ),
    (
      title: 'Master gardener',
      detail: 'Earn every star',
      count: totalStars,
      goal: groves.length * 3,
      prize: 150,
    ),
  ];
  bool ready(int i) =>
      !collected.contains(i) && badges[i].count >= badges[i].goal;
  void collect(int i) {
    if (!ready(i)) return;
    collected.add(i);
    coins += badges[i].prize;
  }

  void useTheme(int i) {
    if (!owned.contains(i)) {
      if (!canAfford(themePrices[i])) return;
      if (!playtest) coins -= themePrices[i];
      owned.add(i);
    }
    theme = i;
  }

  void buyGuide() {
    if (!canAfford(guidePrice)) return;
    if (!playtest) coins -= guidePrice;
    guides++;
  }
}
