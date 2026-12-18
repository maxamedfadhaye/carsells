import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/image_storage.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../widgets/car_card.dart';

class CarFormPage extends StatefulWidget {
  const CarFormPage({super.key, this.car, this.embedded = false});
  final Car? car;
  final bool embedded;

  @override
  State<CarFormPage> createState() => _CarFormPageState();
}

class _CarFormPageState extends State<CarFormPage> {
  final _key = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late String _category;
  late String _transmission;
  late String _fuel;
  late String _status;
  late List<String> _images;
  bool _saving = false;

  final _categories = const [
    'Sedan',
    'SUV',
    'Pickup',
    'Hatchback',
    'Luxury',
    'Sports Cars',
    'Electric Cars',
    'Trucks',
  ];

  @override
  void initState() {
    super.initState();
    final car = widget.car;
    _fields = {
      'title': TextEditingController(text: car?.title ?? ''),
      'brand': TextEditingController(text: car?.brand ?? ''),
      'model': TextEditingController(text: car?.model ?? ''),
      'year': TextEditingController(text: car?.year.toString() ?? ''),
      'price': TextEditingController(text: car?.price.toStringAsFixed(0) ?? ''),
      'mileage': TextEditingController(text: car?.mileage.toString() ?? ''),
      'engine': TextEditingController(text: car?.engine ?? ''),
      'description': TextEditingController(text: car?.description ?? ''),
      'location': TextEditingController(text: car?.location ?? ''),
      'phone': TextEditingController(text: car?.sellerPhone ?? ''),
    };
    _category = car?.category ?? 'SUV';
    _transmission = car?.transmission ?? 'Automatic';
    _fuel = car?.fuel ?? 'Petrol';
    _status = car?.status ?? 'Pending';
    _images = car == null
        ? []
        : [
            ...(car.images.isEmpty ? [car.image] : car.images),
          ];
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  Future<void> _pickImages() async {
    try {
      final results = await ImagePicker().pickMultiImage(imageQuality: 82);
      if (results.isNotEmpty) {
        final paths = await Future.wait(
          results.map((item) => ImageStorage.persist(item, 'vehicle')),
        );
        if (mounted) setState(() => _images = paths);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select vehicle photos: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one vehicle photo.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      final isAdmin = state.user?.role == 'admin';
      await state.saveCar({
        'title': _fields['title']!.text.trim(),
        'brand': _fields['brand']!.text.trim(),
        'model': _fields['model']!.text.trim(),
        'year': int.parse(_fields['year']!.text),
        'price': double.parse(_fields['price']!.text),
        'mileage': int.parse(_fields['mileage']!.text),
        'transmission': _transmission,
        'fuel': _fuel,
        'engine': _fields['engine']!.text.trim(),
        'description': _fields['description']!.text.trim(),
        'location': _fields['location']!.text.trim(),
        'seller_phone': _fields['phone']!.text.trim(),
        'seller_id': widget.car?.sellerId ?? state.user!.id,
        'status': isAdmin ? _status : (widget.car?.status ?? 'Pending'),
        'category': _category,
        'image': _images.first,
        'image_paths': _images,
        'created_at': widget.car?.createdAt ?? DateTime.now().toIso8601String(),
      }, id: widget.car?.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.car == null
                ? (isAdmin
                      ? 'Vehicle added to marketplace.'
                      : 'Listing submitted for approval.')
                : 'Vehicle listing updated.',
          ),
        ),
      );
      if (!widget.embedded) Navigator.pop(context);
      if (widget.embedded && widget.car == null) {
        for (final field in _fields.values) {
          field.clear();
        }
        setState(() {
          _images = [];
          _status = 'Pending';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save listing: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppState>().user?.role == 'admin';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.car == null ? 'Add a vehicle' : 'Edit listing'),
      ),
      body: Form(
        key: _key,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            Text(
              'Vehicle details',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 13),
            _field('title', 'Listing title', validator: _required),
            _twoFields(
              _field('brand', 'Brand', validator: _required),
              _field('model', 'Model', validator: _required),
            ),
            _twoFields(
              _field('year', 'Year', numeric: true, validator: _yearValidator),
              _field(
                'price',
                'Price (USD)',
                numeric: true,
                validator: _positiveValidator,
              ),
            ),
            _twoFields(
              _field(
                'mileage',
                'Mileage (mi)',
                numeric: true,
                validator: _positiveValidator,
              ),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _category = value ?? _categories.first),
              ),
            ),
            _twoFields(
              DropdownButtonFormField<String>(
                initialValue: _transmission,
                decoration: const InputDecoration(labelText: 'Transmission'),
                items: const ['Automatic', 'Manual', 'CVT']
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _transmission = value ?? 'Automatic'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _fuel,
                decoration: const InputDecoration(labelText: 'Fuel type'),
                items: const ['Petrol', 'Diesel', 'Hybrid', 'Electric']
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _fuel = value ?? 'Petrol'),
              ),
            ),
            _twoFields(
              _field('engine', 'Engine', validator: _required),
              _field('location', 'Location', validator: _required),
            ),
            _field(
              'phone',
              'Seller phone',
              numeric: false,
              validator: _phoneValidator,
            ),
            if (isAdmin)
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Listing status'),
                items:
                    const [
                          'Available',
                          'Reserved',
                          'Sold',
                          'Inactive',
                          'Pending',
                          'Rejected',
                        ]
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? 'Available'),
              ),
            _field(
              'description',
              'Description',
              validator: _required,
              maxLines: 4,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Vehicle photos',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(_images.isEmpty ? 'Add photos' : 'Change photos'),
                ),
              ],
            ),
            if (_images.isEmpty)
              InkWell(
                onTap: _pickImages,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD0D5DD)),
                  ),
                  child: const Center(
                    child: Text('Select one or more photos from your gallery'),
                  ),
                ),
              )
            else
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, index) => const SizedBox(width: 9),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: SizedBox(
                      width: 130,
                      height: 100,
                      child: CarImage(path: _images[index]),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.car == null
                            ? (isAdmin
                                  ? 'Publish vehicle'
                                  : 'Submit for approval')
                            : 'Save changes',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String key,
    String label, {
    bool numeric = false,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _fields[key],
      validator: validator,
      maxLines: maxLines,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Widget _twoFields(Widget first, Widget second) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 10),
        Expanded(child: second),
      ],
    ),
  );

  String? _positiveValidator(String? value) {
    final number = double.tryParse(value ?? '');
    return number == null || number <= 0 ? 'Enter a positive number' : null;
  }

  String? _yearValidator(String? value) {
    final year = int.tryParse(value ?? '');
    return year == null || year < 1950 || year > DateTime.now().year + 1
        ? 'Enter a valid year'
        : null;
  }

  String? _phoneValidator(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length < 7 ? 'Enter a valid phone number' : null;
  }
}
