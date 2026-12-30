import '../domain/workshop.dart';
import '../game/simulation.dart';
import 'companion_care.dart';

/// A suggestion opens the same panel as the menu. Viewing it never spends
/// resources, changes an assignment or completes the lesson.
class FieldLesson {
  const FieldLesson(
    this.id,
    this.title,
    this.detail,
    this.icon,
    this.route, {
    this.resident,
  });

  final String id, title, detail, icon, route;
  final Settler? resident;
}

extension FieldLessons on Simulation {
  List<FieldLesson> get fieldLessons {
    // canManageVillage also excludes nighttime, interiors and choices.
    if (!canManageVillage ||
        hp <= 0 ||
        altarHp <= 0 ||
        message.isNotEmpty ||
        gathering ||
        threatened) {
      return const [];
    }
    final lessons = <FieldLesson>[];
    final companion = _companionLesson();
    if (companion != null) lessons.add(companion);
    if (extra['folk'] != null) _postLessons(lessons);
    if (extra['lesson:forge'] != true) {
      final workshop = Workshop(this);
      final price = workshop.recipe(1);
      if (!workshop.bagFull &&
          price.entries.every((e) => stock(e.key) >= e.value)) {
        lessons.add(
          FieldLesson(
            'forge',
            'Forja una espada',
            '${price['wood']} madera · ${price['iron']} hierro',
            'tools',
            'forge',
          ),
        );
      }
    }
    return lessons;
  }

  FieldLesson? _companionLesson() {
    final allies = pets;
    if (allies.isNotEmpty) {
      // Newly recruited allies either follow or enter the garrison. Only
      // an explicit order (or a changed active order on old saves) counts.
      if (extra['lesson:orders'] == true ||
          allies.any((p) => p.active && p.order != 'Seguir'))
        return null;
      return const FieldLesson(
        'orders',
        'Da una orden',
        'Abre Compañeros',
        'paw',
        'pets',
      );
    }
    if (shrines == 0 || (extra['bonds'] ?? 0) > 0 || challengeActive)
      return null;
    if (!trusted) {
      return FieldLesson(
        'rescue',
        'Gana su confianza',
        stock('herb') >= 2 ? 'Rescata con 2 hierbas' : 'Desafía a la criatura',
        'paw',
        'pets',
      );
    }
    final (key, amount, label) = offering;
    if (stock(key) < amount) return null;
    return FieldLesson(
      'tame',
      'Domesticar · ${Unit.names[wildKind]}',
      key == 'void' ? 'Fragmento del Vacío ×$amount' : 'Ofrece $amount $label',
      'paw',
      'pets',
    );
  }

  void _postLessons(List<FieldLesson> lessons) {
    var guard =
        day >= villagePlans['barracks']!.day &&
        extra['lesson:barracks'] != true;
    var job = extra['lesson:job'] != true;
    if (!guard && !job) return;

    final employed = <String>{};
    final open = <String>{};
    for (final post in structures) {
      if (post.hp <= 0 || !workplaces.containsKey(post.type)) continue;
      final worker = post.worker;
      if (worker != null) {
        employed.add(worker);
        // Assignments made before these lessons are evidence too.
        if (post.type == 'barracks') {
          guard = false;
        } else {
          job = false;
        }
      } else if (post.wear < 1) {
        open.add(post.type);
      }
    }
    if (open.isEmpty || (!guard && !job)) return;
    final free = residents
        .where(
          (who) =>
              !employed.contains(who.name) && nourished(who) && sheltered(who),
        )
        .toList();
    if (free.isEmpty) return;

    if (open.remove('barracks') && guard) {
      final who =
          free.where((w) => w.specialties.contains('barracks')).firstOrNull ??
          free.first;
      lessons.add(
        FieldLesson(
          'barracks',
          'Guardia nocturna',
          '${who.title} al cuartel',
          'shield',
          'settlement',
          resident: who,
        ),
      );
    }
    if (job && open.isNotEmpty) {
      final who =
          free.where((w) => w.specialties.any(open.contains)).firstOrNull ??
          free.first;
      final type =
          who.specialties.where(open.contains).firstOrNull ?? open.first;
      lessons.add(
        FieldLesson(
          'job',
          'Asigna un oficio',
          '${who.title} · ${workplaces[type]}',
          'mill',
          'settlement',
          resident: who,
        ),
      );
    }
  }
}
