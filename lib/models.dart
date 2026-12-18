class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.photoPath,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String? photoPath;

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id'] as int,
        name: map['name'] as String,
        email: map['email'] as String,
        phone: map['phone'] as String,
        role: map['role'] as String,
        photoPath: map['photo_path'] as String?,
      );
}

class Car {
  const Car({
    required this.id,
    required this.title,
    required this.brand,
    required this.model,
    required this.year,
    required this.price,
    required this.mileage,
    required this.transmission,
    required this.fuel,
    required this.engine,
    required this.description,
    required this.location,
    required this.sellerPhone,
    required this.sellerId,
    required this.status,
    required this.category,
    required this.image,
    required this.createdAt,
    this.images = const [],
  });

  final int id;
  final String title;
  final String brand;
  final String model;
  final int year;
  final double price;
  final int mileage;
  final String transmission;
  final String fuel;
  final String engine;
  final String description;
  final String location;
  final String sellerPhone;
  final int sellerId;
  final String status;
  final String category;
  final String image;
  final String createdAt;
  final List<String> images;

  factory Car.fromMap(Map<String, Object?> map) => Car(
        id: map['id'] as int,
        title: map['title'] as String,
        brand: map['brand'] as String,
        model: map['model'] as String,
        year: map['year'] as int,
        price: (map['price'] as num).toDouble(),
        mileage: map['mileage'] as int,
        transmission: map['transmission'] as String,
        fuel: map['fuel'] as String,
        engine: map['engine'] as String,
        description: map['description'] as String,
        location: map['location'] as String,
        sellerPhone: map['seller_phone'] as String,
        sellerId: map['seller_id'] as int,
        status: map['status'] as String,
        category: map['category'] as String,
        image: map['image'] as String,
        createdAt: map['created_at'] as String,
        images: (map['images'] as List<String>?) ?? const [],
      );
}
