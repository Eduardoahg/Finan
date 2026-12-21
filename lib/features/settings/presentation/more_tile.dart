import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One navigation row of the More menus.
class MoreTile extends StatelessWidget {
  const MoreTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  /// Shown as a badge before the chevron when above zero.
  final int badgeCount;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badgeCount > 0) Badge(label: Text('$badgeCount')),
        const Icon(Icons.chevron_right),
      ],
    ),
    onTap: () => context.push(route),
  );
}
