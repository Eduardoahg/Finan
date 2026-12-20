import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../utils/deterministic_ids.dart';
import '../utils/generated_stamp.dart';
import 'app_database.dart';

/// Inserts default settings and Spanish categories on first launch.
class Seeder {
  /// Seeds defaults. With a [userId], every row gets an id derived from that
  /// user and a stamp older than any edit, so two devices that seed the same
  /// account write the same rows and neither undoes a change.
  const Seeder({this.userId}) : _none = false;

  /// Inserts nothing (used to peek at a database without populating it).
  const Seeder.none() : userId = null, _none = true;

  final String? userId;
  final bool _none;

  /// Whether this seeder inserts anything.
  bool get seeds => !_none;

  static const int version = 1;

  Future<void> seed(AppDatabase db) async {
    if (_none) return;
    const uuid = Uuid();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final stamp = userId == null ? now : GeneratedStamp.defaults;
    final settingsId = userId == null ? uuid.v7() : DeterministicIds.userSettings(userId!);
    // Same scope as `appCategoryId`.
    String categoryId(List<String> path) =>
        userId == null ? uuid.v7() : DeterministicIds.category(settingsId, path);

    await db.transaction(() async {
      await db
          .into(db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              id: settingsId,
              userId: Value(userId),
              createdAt: now,
              updatedAt: stamp,
              baseCurrency: 'DOP',
              secondaryCurrencies: const Value('["USD"]'),
            ),
          );

      var order = 0;
      for (final entry in _expenseCategories.entries) {
        final parentId = categoryId(['expense', entry.key]);
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: parentId,
                createdAt: now,
                updatedAt: stamp,
                kind: 'expense',
                name: entry.key,
                icon: Value(entry.value.$1),
                colorToken: Value(entry.value.$2),
                sortOrder: Value(order++),
              ),
            );
        var childOrder = 0;
        for (final child in entry.value.$3) {
          await db
              .into(db.categories)
              .insert(
                CategoriesCompanion.insert(
                  id: categoryId(['expense', entry.key, child]),
                  createdAt: now,
                  updatedAt: stamp,
                  parentId: Value(parentId),
                  kind: 'expense',
                  name: child,
                  icon: Value(entry.value.$1),
                  colorToken: Value(entry.value.$2),
                  sortOrder: Value(childOrder++),
                ),
              );
        }
      }

      order = 0;
      for (final entry in _incomeCategories) {
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: categoryId(['income', entry.$1]),
                createdAt: now,
                updatedAt: stamp,
                kind: 'income',
                name: entry.$1,
                icon: Value(entry.$2),
                colorToken: const Value('forest'),
                sortOrder: Value(order++),
              ),
            );
      }

      await db
          .into(db.appMeta)
          .insert(AppMetaCompanion.insert(key: 'seed_version', value: '$version'));
    });
  }

  /// name → (icon, colorToken, subcategories)
  static const Map<String, (String, String, List<String>)> _expenseCategories = {
    'Comida': ('restaurant', 'terracotta', ['Supermercado', 'Restaurantes', 'Delivery']),
    'Vivienda': ('home', 'sand', ['Alquiler', 'Hipoteca', 'Mantenimiento']),
    'Servicios': ('bolt', 'amber', ['Electricidad', 'Agua', 'Internet', 'Teléfono', 'Gas']),
    'Transporte': (
      'car',
      'slate',
      ['Combustible', 'Transporte público', 'Taxi y apps', 'Mantenimiento vehículo'],
    ),
    'Salud': ('health', 'teal', ['Médico', 'Farmacia', 'Seguro médico']),
    'Educación': ('school', 'plum', ['Colegiatura', 'Cursos', 'Libros']),
    'Ocio': ('leisure', 'plum', ['Salidas', 'Viajes', 'Suscripciones']),
    'Compras': ('shopping', 'terracotta', ['Ropa', 'Hogar', 'Electrónica']),
    'Finanzas': ('bank', 'graphite', ['Intereses', 'Comisiones bancarias', 'Impuestos']),
    'Otros gastos': ('more', 'graphite', []),
  };

  static const List<(String, String)> _incomeCategories = [
    ('Trabajo', 'work'),
    ('Negocios', 'store'),
    ('Inversiones', 'trending'),
    ('Alquileres', 'home'),
    ('Reembolsos', 'refund'),
    ('Regalos', 'gift'),
    ('Otros ingresos', 'more'),
  ];
}
