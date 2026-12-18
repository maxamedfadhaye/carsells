import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/car_card.dart';
import 'car_form_page.dart';

const _categories = [
  'All',
  'Sedan',
  'SUV',
  'Pickup',
  'Hatchback',
  'Luxury',
  'Sports Cars',
  'Electric Cars',
  'Trucks',
];

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onExplore});
  final ValueChanged<String> onExplore;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final available = state.cars
        .where((car) => car.status == 'Available')
        .toList();
    final featured = available.isNotEmpty ? available.first : null;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'GOOD DAY',
                                style: TextStyle(
                                  color: Color(0xFF667085),
                                  fontSize: 11,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Hello, ${state.user?.name.split(' ').first ?? 'driver'}',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Notifications',
                          onPressed: () => ScaffoldMessenger.of(context)
                              .showSnackBar(
                                const SnackBar(
                                  content: Text('You are all caught up.'),
                                ),
                              ),
                          icon: const Icon(Icons.notifications_none_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onSubmitted: widget.onExplore,
                      decoration: InputDecoration(
                        hintText: 'Search make, model, or keyword',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          onPressed: () => widget.onExplore(_search.text),
                          icon: const Icon(Icons.tune_rounded),
                          tooltip: 'Explore cars',
                        ),
                      ),
                    ),
                    const SizedBox(height: 23),
                    _sectionHeading(
                      context,
                      'Browse by category',
                      'See all',
                      () => widget.onExplore(''),
                    ),
                    const SizedBox(height: 13),
                    SizedBox(
                      height: 83,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length - 1,
                        separatorBuilder: (_, _) => const SizedBox(width: 11),
                        itemBuilder: (context, index) {
                          final category = _categories[index + 1];
                          final icons = [
                            Icons.directions_car_outlined,
                            Icons.directions_car_filled_outlined,
                            Icons.local_shipping_outlined,
                            Icons.directions_car_outlined,
                            Icons.diamond_outlined,
                            Icons.speed_outlined,
                            Icons.electric_car_outlined,
                            Icons.fire_truck_outlined,
                          ];
                          return InkWell(
                            onTap: () => widget.onExplore(category),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 82,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0C101828),
                                    blurRadius: 16,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    icons[index],
                                    color: const Color(0xFF2563EB),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionHeading(
                      context,
                      'Featured vehicle',
                      'Explore',
                      () => widget.onExplore(''),
                    ),
                    const SizedBox(height: 12),
                    if (featured != null)
                      _FeaturedCar(
                        car: featured,
                        onTap: () => _openCar(context, featured),
                      )
                    else
                      const _EmptyCard(
                        title: 'New arrivals coming soon',
                        subtitle: 'Check back for the latest listings.',
                      ),
                    const SizedBox(height: 24),
                    _sectionHeading(
                      context,
                      'Recently added',
                      'View all',
                      () => widget.onExplore(''),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            if (available.isEmpty)
              const SliverToBoxAdapter(
                child: _EmptyCard(
                  title: 'No cars available yet',
                  subtitle: 'Your next great find is just around the corner.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final width = MediaQuery.sizeOf(context).width;
                    final count = width > 1050
                        ? 3
                        : width > 680
                        ? 2
                        : 1;
                    return SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => CarCard(
                          car: available[index],
                          onTap: () => _openCar(context, available[index]),
                        ),
                        childCount: available.length > 6 ? 6 : available.length,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: count,
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        mainAxisExtent: 295,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCar extends StatelessWidget {
  const _FeaturedCar({required this.car, required this.onTap});
  final Car car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: Stack(
      alignment: Alignment.bottomLeft,
      children: [
        SizedBox(
          height: 220,
          width: double.infinity,
          child: CarImage(path: car.image),
        ),
        Container(
          height: 220,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xE6000000)],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EDITOR’S PICK',
                      style: TextStyle(
                        color: Color(0xFFFFC857),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      car.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '\$${car.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  late final TextEditingController _search = TextEditingController(
    text: widget.initialQuery,
  );
  String _category = 'All';
  String _sort = 'Newest';
  String _brand = 'Any brand';
  String _minPrice = '';
  String _maxPrice = '';
  String _minYear = '';
  String _maxYear = '';
  Future<List<Car>>? _results;

  @override
  void initState() {
    super.initState();
    if (_categories.contains(widget.initialQuery)) {
      _category = widget.initialQuery;
    }
    _load();
  }

  void _load() {
    _results = context.read<AppState>().browse(
      query: _search.text,
      category: _category,
      sort: _sort,
      brand: _brand,
      minPrice: double.tryParse(_minPrice),
      maxPrice: double.tryParse(_maxPrice),
      minYear: int.tryParse(_minYear),
      maxYear: int.tryParse(_maxYear),
      availableOnly: true,
    );
  }

  Future<void> _openFilters() async {
    final brands = {
      'Any brand',
      ...context.read<AppState>().cars.map((car) => car.brand),
    }.toList()..sort();
    final minPrice = TextEditingController(text: _minPrice);
    final maxPrice = TextEditingController(text: _maxPrice);
    final minYear = TextEditingController(text: _minYear);
    final maxYear = TextEditingController(text: _maxYear);
    var selectedBrand = brands.contains(_brand) ? _brand : 'Any brand';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('More filters'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedBrand,
                  decoration: const InputDecoration(labelText: 'Brand'),
                  items: brands
                      .map(
                        (brand) =>
                            DropdownMenuItem(value: brand, child: Text(brand)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      updateDialog(() => selectedBrand = value ?? 'Any brand'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minPrice,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min price',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: maxPrice,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max price',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minYear,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'From year',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: maxYear,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'To year'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Clear'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        if (result) {
          _brand = selectedBrand;
          _minPrice = minPrice.text;
          _maxPrice = maxPrice.text;
          _minYear = minYear.text;
          _maxYear = maxYear.text;
        } else {
          _brand = 'Any brand';
          _minPrice = '';
          _maxPrice = '';
          _minYear = '';
          _maxYear = '';
        }
        _load();
      });
    }
    minPrice.dispose();
    maxPrice.dispose();
    minYear.dispose();
    maxYear.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Explore vehicles')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(_load),
                  decoration: InputDecoration(
                    hintText: 'Search make or model',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(_load);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          isDense: true,
                        ),
                        items: _categories
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() {
                          _category = value ?? 'All';
                          _load();
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sort,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sort by',
                          isDense: true,
                        ),
                        items:
                            const [
                                  'Newest',
                                  'Price: low to high',
                                  'Price: high to low',
                                ]
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item,
                                    child: Text(item),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) => setState(() {
                          _sort = value ?? 'Newest';
                          _load();
                        }),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Brand, price & year'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Car>>(
              future: _results,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _FailureState(
                    message: 'Could not load vehicles: ${snapshot.error}',
                    retry: () => setState(_load),
                  );
                }
                final cars = snapshot.data ?? [];
                if (cars.isEmpty) {
                  return const _EmptyCard(
                    title: 'No matching vehicles',
                    subtitle: 'Try adjusting your search or filters.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(_load),
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                    itemCount: cars.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.sizeOf(context).width > 720
                          ? 2
                          : 1,
                      mainAxisSpacing: 15,
                      crossAxisSpacing: 15,
                      mainAxisExtent: 295,
                    ),
                    itemBuilder: (context, index) => CarCard(
                      car: cars[index],
                      onTap: () => _openCar(context, cars[index]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: state.user?.role == 'seller'
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const CarFormPage()),
              ).then((_) => state.refresh()),
              icon: const Icon(Icons.add),
              label: const Text('List a car'),
            )
          : null,
    );
  }
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cars = state.cars
        .where((car) => state.favoriteIds.contains(car.id))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Your favorites')),
      body: cars.isEmpty
          ? const _EmptyCard(
              title: 'Your shortlist starts here',
              subtitle: 'Tap the heart on a car to save it for later.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: cars.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) => SizedBox(
                height: 295,
                child: CarCard(
                  car: cars[index],
                  onTap: () => _openCar(context, cars[index]),
                ),
              ),
            ),
    );
  }
}

class ListingManagementPage extends StatelessWidget {
  const ListingManagementPage({super.key, this.admin = false});
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cars = admin || state.user?.role == 'seller' ? state.cars : <Car>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(admin ? 'Manage vehicles' : 'My listings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: cars.isEmpty
          ? _EmptyCard(
              title: admin ? 'No vehicles listed' : 'Your garage is waiting',
              subtitle: admin
                  ? 'Create a listing to get started.'
                  : 'Add your first vehicle and reach interested buyers.',
              action: !admin
                  ? FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const CarFormPage(),
                        ),
                      ).then((_) => state.refresh()),
                      icon: const Icon(Icons.add),
                      label: const Text('Add a vehicle'),
                    )
                  : null,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
              itemCount: cars.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final car = cars[index];
                return Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: SizedBox(
                            width: 92,
                            height: 84,
                            child: CarImage(path: car.image),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                car.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '\$${car.price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              _StatusChip(car.status),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              await Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => CarFormPage(car: car),
                                ),
                              );
                              await state.refresh();
                            } else if (value == 'delete') {
                              final confirm = await _confirm(
                                context,
                                'Delete ${car.title}?',
                              );
                              if (confirm) {
                                await state.deleteCar(car.id);
                              }
                            } else {
                              await state.setCarStatus(car.id, value);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit listing'),
                            ),
                            if (car.status != 'Available')
                              const PopupMenuItem(
                                value: 'Available',
                                child: Text('Activate / approve'),
                              ),
                            if (admin && car.status == 'Pending')
                              const PopupMenuItem(
                                value: 'Rejected',
                                child: Text('Reject listing'),
                              ),
                            if (car.status != 'Inactive')
                              const PopupMenuItem(
                                value: 'Inactive',
                                child: Text('Deactivate'),
                              ),
                            if (car.status != 'Sold')
                              const PopupMenuItem(
                                value: 'Sold',
                                child: Text('Mark as sold'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete listing'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: !admin
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const CarFormPage()),
              ).then((_) => state.refresh()),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cards = [
      (
        'Total users',
        state.stats['users'] ?? 0,
        Icons.people_alt_outlined,
        const Color(0xFF2563EB),
      ),
      (
        'Total listings',
        state.stats['cars'] ?? 0,
        Icons.directions_car_outlined,
        const Color(0xFF7C3AED),
      ),
      (
        'Available',
        state.stats['available'] ?? 0,
        Icons.check_circle_outline,
        const Color(0xFF039855),
      ),
      (
        'Reserved',
        state.stats['reserved'] ?? 0,
        Icons.bookmark_border,
        const Color(0xFFF59E0B),
      ),
      (
        'Sold',
        state.stats['sold'] ?? 0,
        Icons.sell_outlined,
        const Color(0xFFEF4444),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Admin dashboard')),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Good to see you, ${state.user?.name.split(' ').first}.',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            const Text(
              'Here’s what’s happening across AutoHub.',
              style: TextStyle(color: Color(0xFF667085)),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cards.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.sizeOf(context).width > 720 ? 3 : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 120,
              ),
              itemBuilder: (context, index) {
                final item = cards[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(item.$3, color: item.$4),
                        Row(
                          children: [
                            Text(
                              '${item.$2}',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                item.$1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF667085),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            _sectionHeading(
              context,
              'Recent listings',
              'Manage cars',
              () => onNavigate(1),
            ),
            const SizedBox(height: 10),
            ...state.cars
                .take(4)
                .map(
                  (car) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundImage: car.image.startsWith('http')
                          ? NetworkImage(car.image)
                          : null,
                      child: car.image.startsWith('http')
                          ? null
                          : const Icon(Icons.directions_car),
                    ),
                    title: Text(
                      car.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${car.year} · ${car.location}'),
                    trailing: _StatusChip(car.status),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class SellerDashboardPage extends StatelessWidget {
  const SellerDashboardPage({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final active = state.cars.where((car) => car.status == 'Available').length;
    final sold = state.cars.where((car) => car.status == 'Sold').length;
    final pending = state.cars.where((car) => car.status == 'Pending').length;
    return Scaffold(
      appBar: AppBar(title: const Text('Seller dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome back, ${state.user?.name.split(' ').first}!',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 7),
          const Text(
            'Your vehicle business, at a glance.',
            style: TextStyle(color: Color(0xFF667085)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _MetricCard(label: 'Active cars', value: '$active'),
              const SizedBox(width: 10),
              _MetricCard(label: 'Sold', value: '$sold'),
              const SizedBox(width: 10),
              _MetricCard(label: 'In review', value: '$pending'),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => onNavigate(2),
            icon: const Icon(Icons.add),
            label: const Text('Add a vehicle'),
          ),
          const SizedBox(height: 22),
          _sectionHeading(
            context,
            'Your recent listings',
            'My listings',
            () => onNavigate(1),
          ),
          const SizedBox(height: 8),
          if (state.cars.isEmpty)
            const _EmptyCard(
              title: 'No listings yet',
              subtitle: 'Add your first car to get started.',
            )
          else
            ...state.cars
                .take(5)
                .map(
                  (car) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(car.title),
                    subtitle: Text(
                      '${car.year} · \$${car.price.toStringAsFixed(0)}',
                    ),
                    trailing: _StatusChip(car.status),
                    onTap: () => _openCar(context, car),
                  ),
                ),
        ],
      ),
    );
  }
}

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final users = context.watch<AppState>().users;
    return Scaffold(
      appBar: AppBar(title: const Text('Marketplace users')),
      body: ListView.separated(
        padding: const EdgeInsets.all(18),
        itemCount: users.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final user = users[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                ),
              ),
              title: Text(
                user.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${user.email}\n${user.phone}'),
              isThreeLine: true,
              trailing: user.role == 'admin'
                  ? const _StatusChip('ADMIN')
                  : PopupMenuButton<String>(
                      tooltip: 'Change account role',
                      onSelected: (role) =>
                          context.read<AppState>().setUserRole(user.id, role),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'customer',
                          child: Text('Set as customer'),
                        ),
                        PopupMenuItem(
                          value: 'seller',
                          child: Text('Set as seller'),
                        ),
                      ],
                      child: _StatusChip(user.role.toUpperCase()),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key, this.admin = false});
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<AppState>().purchaseRequests;
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase requests')),
      body: requests.isEmpty
          ? const _EmptyCard(
              title: 'No requests yet',
              subtitle: 'Purchase inquiries will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final item = requests[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.directions_car_outlined),
                    ),
                    title: Text(item['title'] as String),
                    subtitle: Text(
                      '${item['buyer'] as String} · ${(item['created_at'] as String).split('T').first}',
                    ),
                    trailing:
                        item['status'] == 'Pending' &&
                            (admin ||
                                context.read<AppState>().user?.role == 'seller')
                        ? PopupMenuButton<String>(
                            onSelected: (status) => context
                                .read<AppState>()
                                .updateRequestStatus(item['id'] as int, status),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'Approved',
                                child: Text('Approve'),
                              ),
                              PopupMenuItem(
                                value: 'Declined',
                                child: Text('Decline'),
                              ),
                            ],
                          )
                        : _StatusChip(item['status'] as String),
                  ),
                );
              },
            ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 43,
                  backgroundColor: const Color(0xFFEAF0FF),
                  backgroundImage: user.photoPath == null
                      ? null
                      : FileImage(File(user.photoPath!)),
                  child: user.photoPath == null
                      ? Text(
                          user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2563EB),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(color: Color(0xFF667085)),
                ),
                const SizedBox(height: 9),
                _StatusChip(user.role.toUpperCase()),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: state.isDark,
                  onChanged: state.setDarkMode,
                  title: const Text('Dark appearance'),
                  secondary: const Icon(Icons.dark_mode_outlined),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit profile'),
                  onTap: () => _editProfile(context, user.name, user.phone),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.password_outlined),
                  title: const Text('Change password'),
                  onTap: () => _changePassword(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications'),
                  subtitle: const Text('You’re all caught up'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications.')),
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('About AutoHub'),
                  subtitle: Text('A trusted place to find your next drive.'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.privacy_tip_outlined),
                  title: Text('Privacy policy'),
                  subtitle: Text('Your account data is stored on this device.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () async {
              if (!await _confirm(context, 'Sign out of your account?')) return;
              await state.logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

Future<void> _editProfile(
  BuildContext context,
  String currentName,
  String currentPhone,
) async {
  final name = TextEditingController(text: currentName);
  final phone = TextEditingController(text: currentPhone);
  final formKey = GlobalKey<FormState>();
  final shouldSave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Edit profile'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: phone,
              decoration: const InputDecoration(labelText: 'Phone'),
              validator: (value) =>
                  (value?.replaceAll(RegExp(r'\D'), '').length ?? 0) < 7
                  ? 'Enter a valid phone'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(context, true);
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (shouldSave == true && context.mounted) {
    try {
      await context.read<AppState>().updateProfile(name.text, phone.text);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not update profile: $e')));
      }
    }
  }
  name.dispose();
  phone.dispose();
}

Future<void> _changePassword(BuildContext context) async {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final shouldChange = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Change password'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: current,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
              validator: (value) =>
                  value == null || value.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: next,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
              validator: (value) =>
                  (value?.length ?? 0) < 8 ? 'Use at least 8 characters' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: confirm,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
              validator: (value) =>
                  value != next.text ? 'Passwords do not match' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(context, true);
            }
          },
          child: const Text('Update'),
        ),
      ],
    ),
  );
  if (shouldChange == true && context.mounted) {
    try {
      await context.read<AppState>().changePassword(current.text, next.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Password updated.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
  current.dispose();
  next.dispose();
  confirm.dispose();
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = label == 'Available' || label == 'APPROVED'
        ? const Color(0xFF039855)
        : label == 'Sold'
        ? const Color(0xFF667085)
        : const Color(0xFFF59E0B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.title, required this.subtitle, this.action});
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.directions_car_outlined,
            size: 43,
            color: Color(0xFF98A2B3),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF667085)),
          ),
          if (action != null) ...[const SizedBox(height: 15), action!],
        ],
      ),
    ),
  );
}

class _FailureState extends StatelessWidget {
  const _FailureState({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

Widget _sectionHeading(
  BuildContext context,
  String title,
  String action,
  VoidCallback onTap,
) {
  return Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      TextButton(onPressed: onTap, child: Text(action)),
    ],
  );
}

Future<bool> _confirm(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

void _openCar(BuildContext context, Car car) {
  final state = context.read<AppState>();
  Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => CarDetailPage(car: car)),
  ).then((_) => state.refresh());
}

class CarDetailPage extends StatelessWidget {
  const CarDetailPage({super.key, required this.car});
  final Car car;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final canBuy = car.status == 'Available' && state.user?.role != 'seller';
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 290,
            pinned: true,
            actions: [
              IconButton(
                onPressed: () => state.toggleFavorite(car),
                icon: Icon(
                  state.favoriteIds.contains(car.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: PageView(
                children: (car.images.isEmpty ? [car.image] : car.images)
                    .map((image) => CarImage(path: image))
                    .toList(),
              ),
              title: Text(
                car.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              titlePadding: const EdgeInsetsDirectional.fromSTEB(60, 0, 16, 16),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '\$${car.price.toStringAsFixed(0)}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: const Color(0xFF2563EB),
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ),
                      _StatusChip(car.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${car.year} ${car.brand} ${car.model}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      _SpecPill(Icons.speed, '${car.mileage} mi'),
                      _SpecPill(Icons.settings, car.transmission),
                      _SpecPill(Icons.local_gas_station, car.fuel),
                      _SpecPill(Icons.engineering_outlined, car.engine),
                      _SpecPill(Icons.location_on_outlined, car.location),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'About this vehicle',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    car.description,
                    style: const TextStyle(
                      height: 1.6,
                      color: Color(0xFF667085),
                    ),
                  ),
                  const SizedBox(height: 23),
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.storefront_outlined),
                      ),
                      title: const Text(
                        'Seller contact',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(car.sellerPhone),
                      trailing: IconButton(
                        tooltip: 'Call seller',
                        onPressed: () => _contact(
                          context,
                          Uri(scheme: 'tel', path: car.sellerPhone),
                        ),
                        icon: const Icon(
                          Icons.call_outlined,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (canBuy)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () async {
                          try {
                            await state.requestPurchase(car.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Request sent. The vehicle is now reserved.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: const Text('Request to purchase'),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => _contact(
                          context,
                          Uri.https(
                            'wa.me',
                            '/${car.sellerPhone.replaceAll(RegExp(r'\D'), '')}',
                          ),
                        ),
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Contact on WhatsApp'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecPill extends StatelessWidget {
  const _SpecPill(this.icon, this.value);
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF2563EB)),
        const SizedBox(width: 6),
        Text(value, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}

Future<void> _contact(BuildContext context, Uri uri) async {
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
      context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to open the contact app.')),
    );
  }
}
