import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

/// A whole page with a sidebar.
class KitchenPage extends StatefulWidget {
  const KitchenPage({super.key});

  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends State<KitchenPage> {
  String _place = 'Recipes';
  bool _floating = false;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return Scaffold(
      body: SquishSidebar(
        value: _place,
        onChanged: (place) => setState(() => _place = place),
        floating: _floating,
        header: Row(
          spacing: 12,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.primary.color,
                borderRadius: BorderRadius.circular(theme.radius * 0.8),
              ),
              child: Icon(
                Icons.soup_kitchen_rounded,
                color: colors.primary.foreground,
                size: 28,
              ),
            ),
            Expanded(
              child: Text(
                'Our kitchen',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.text(
                  size: 18,
                  lineHeight: 24,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        groups: const [
          SquishSidebarGroup(
            label: 'Cooking',
            items: [
              SquishNavItem(
                value: 'Recipes',
                label: 'Recipes',
                icon: Icon(Icons.menu_book_outlined),
                chosenIcon: Icon(Icons.menu_book_rounded),
              ),
              SquishNavItem(
                value: 'Shopping list',
                label: 'Shopping list',
                icon: Icon(Icons.shopping_basket_outlined),
                chosenIcon: Icon(Icons.shopping_basket_rounded),
                badge: '4',
              ),
              SquishNavItem(
                value: 'This week',
                label: 'This week',
                icon: Icon(Icons.calendar_today_outlined),
                chosenIcon: Icon(Icons.calendar_today_rounded),
              ),
            ],
          ),
          SquishSidebarGroup(
            label: 'Together',
            items: [
              SquishNavItem(
                value: 'Family',
                label: 'Family',
                icon: Icon(Icons.group_outlined),
                chosenIcon: Icon(Icons.group_rounded),
              ),
              SquishNavItem(
                value: 'Settings',
                label: 'Settings',
                icon: Icon(Icons.settings_outlined),
                chosenIcon: Icon(Icons.settings_rounded),
              ),
            ],
          ),
        ],
        footer: const Row(
          spacing: 12,
          children: [
            SquishAvatar(name: 'Sari Dewi'),
            Expanded(
              child: Text(
                'Sari Dewi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                spacing: 14,
                children: [
                  const SquishSidebarTrigger(),
                  Expanded(
                    child: Text(
                      _place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.text(
                        size: 24,
                        lineHeight: 32,
                        weight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SquishCard(
                title: const Text('Your own look'),
                description: const Text('On a large screen it can float.'),
                child: SquishSwitch(
                  label: 'Floating',
                  value: _floating,
                  onChanged: (value) => setState(() => _floating = value),
                ),
              ),
              const SizedBox(height: 24),
              SquishButton(
                variant: SquishButtonVariant.outline,
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to the gallery'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
