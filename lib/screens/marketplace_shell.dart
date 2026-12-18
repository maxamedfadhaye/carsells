import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'car_form_page.dart';
import 'marketplace_pages.dart';

class MarketplaceShell extends StatefulWidget {
  const MarketplaceShell({super.key});

  @override
  State<MarketplaceShell> createState() => _MarketplaceShellState();
}

class _MarketplaceShellState extends State<MarketplaceShell> {
  int _index = 0;
  final _search = ValueNotifier<String>('');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;
    final role = user.role;
    final labels = role == 'admin'
        ? ['Dashboard', 'Cars', 'Users', 'Listings', 'Settings']
        : role == 'seller'
            ? ['Dashboard', 'My Listings', 'Add Car', 'Requests', 'Profile']
            : ['Home', 'Explore', 'Favorites', 'My Cars', 'Profile'];
    final icons = role == 'admin'
        ? [
            Icons.dashboard_outlined,
            Icons.directions_car_outlined,
            Icons.people_outline,
            Icons.fact_check_outlined,
            Icons.settings_outlined,
          ]
        : role == 'seller'
            ? [
                Icons.dashboard_outlined,
                Icons.directions_car_outlined,
                Icons.add_circle_outline,
                Icons.inbox_outlined,
                Icons.person_outline,
              ]
            : [
                Icons.home_outlined,
                Icons.search_rounded,
                Icons.favorite_border,
                Icons.garage_outlined,
                Icons.person_outline,
              ];
    final pages = role == 'admin'
        ? [
            AdminDashboardPage(onNavigate: (index) => setState(() => _index = index)),
            const ListingManagementPage(admin: true),
            const UsersPage(),
            const RequestsPage(admin: true),
            const ProfilePage(),
          ]
        : role == 'seller'
            ? [
                SellerDashboardPage(onNavigate: (index) => setState(() => _index = index)),
                const ListingManagementPage(),
                const CarFormPage(embedded: true),
                const RequestsPage(),
                const ProfilePage(),
              ]
            : [
                HomePage(onExplore: (query) {
                  _search.value = query;
                  setState(() => _index = 1);
                }),
                ExplorePage(
                  key: ValueKey(_search.value),
                  initialQuery: _search.value,
                ),
                const FavoritesPage(),
                const RequestsPage(),
                const ProfilePage(),
              ];
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          setState(() => _index = index);
        },
        destinations: List.generate(
          labels.length,
          (index) => NavigationDestination(
            icon: Icon(icons[index]),
            label: labels[index],
          ),
        ),
      ),
    );
  }
}
