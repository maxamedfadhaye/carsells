import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';

class CarImage extends StatelessWidget {
  const CarImage({super.key, required this.path, this.fit = BoxFit.cover});
  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (_, _, _) => const _ImagePlaceholder(),
      );
    }
    if (path.startsWith('data:image/')) {
      final separator = path.indexOf(',');
      if (separator > 0) {
        return Image.memory(
          base64Decode(path.substring(separator + 1)),
          fit: fit,
          errorBuilder: (_, _, _) => const _ImagePlaceholder(),
        );
      }
    }
    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: fit,
        errorBuilder: (_, _, _) => const _ImagePlaceholder(),
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const _ImagePlaceholder(),
      );
    }
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (_, _, _) => const _ImagePlaceholder(),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFE7ECF3),
        alignment: Alignment.center,
        child: const Icon(Icons.directions_car_filled_rounded,
            size: 56, color: Color(0xFF9AA7B8)),
      );
}

class CarCard extends StatelessWidget {
  const CarCard({super.key, required this.car, required this.onTap});
  final Car car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 156,
                  width: double.infinity,
                  child: CarImage(path: car.image),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _Tag(label: car.status),
                ),
                Positioned(
                  right: 10,
                  top: 8,
                  child: Consumer<AppState>(
                    builder: (_, state, _) => Material(
                      color: Colors.white.withValues(alpha: .93),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Save to favorites',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => state.toggleFavorite(car),
                        icon: Icon(
                          state.favoriteIds.contains(car.id)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: state.favoriteIds.contains(car.id)
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF475467),
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${car.year}  ·  ${car.brand}',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: const Color(0xFF667085))),
                  const SizedBox(height: 4),
                  Text(car.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      const Icon(Icons.speed_rounded,
                          size: 15, color: Color(0xFF667085)),
                      const SizedBox(width: 4),
                      Text('${_mileage(car.mileage)} mi',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(width: 12),
                      const Icon(Icons.settings_rounded,
                          size: 15, color: Color(0xFF667085)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(car.transmission,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '\$${_money(car.price)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: const Color(0xFF2563EB),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: Color(0xFF667085)),
                      Flexible(
                        child: Text(car.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: label == 'Available'
              ? const Color(0xFFECFDF3)
              : const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(label,
              style: TextStyle(
                  color: label == 'Available'
                      ? const Color(0xFF027A48)
                      : const Color(0xFFB54708),
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ),
      );
}

String _money(double value) => value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

String _mileage(int value) => value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
