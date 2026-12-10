import 'package:material_ui/material_ui.dart';

/// Fixed icon catalog. Icons are stored in the DB by key, never as code
/// points, so icon tree-shaking keeps working.
abstract final class AppIcons {
  static const Map<String, IconData> byKey = {
    'restaurant': Icons.restaurant_outlined,
    'home': Icons.home_outlined,
    'bolt': Icons.bolt_outlined,
    'car': Icons.directions_car_outlined,
    'health': Icons.favorite_border,
    'school': Icons.school_outlined,
    'leisure': Icons.local_activity_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'bank': Icons.account_balance_outlined,
    'more': Icons.more_horiz,
    'work': Icons.work_outline,
    'store': Icons.storefront_outlined,
    'trending': Icons.trending_up,
    'refund': Icons.replay,
    'gift': Icons.card_giftcard_outlined,
    'pets': Icons.pets_outlined,
    'family': Icons.family_restroom_outlined,
    'travel': Icons.flight_outlined,
    'phone': Icons.smartphone_outlined,
    'sport': Icons.fitness_center_outlined,
  };

  static IconData of(String? key, {IconData fallback = Icons.label_outline}) =>
      byKey[key] ?? fallback;
}
