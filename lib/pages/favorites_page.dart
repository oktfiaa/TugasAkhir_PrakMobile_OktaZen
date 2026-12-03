import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/restaurant.dart';
import '../props/app_colors.dart';
import '../props/app_text.dart';
import '../services/supabase_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/restaurant_image.dart';
import 'detail_page.dart';

/// Controller GetX untuk mengelola daftar restoran favorit secara reaktif (.obs)
class FavoritesController extends GetxController {
  final favorites = <Restaurant>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  StreamSubscription<Set<String>>? _favSub;

  @override
  void onInit() {
    super.onInit();
    loadFavorites();
    _favSub = SupabaseService.instance.favoritesStream.listen((_) {
      loadFavorites();
    });
  }

  @override
  void onClose() {
    _favSub?.cancel();
    super.onClose();
  }

  Future<void> loadFavorites() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final list = await SupabaseService.instance.getFavoriteRestaurants();
      favorites.assignAll(list);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> removeFavorite(Restaurant r) async {
    await SupabaseService.instance.toggleFavorite(r.id);
    favorites.removeWhere((item) => item.id == r.id);
  }
}

class FavoritesPage extends StatefulWidget {
  final bool isTab;
  final VoidCallback? onBackToHome;
  const FavoritesPage({super.key, this.isTab = false, this.onBackToHome});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final FavoritesController _ctrl = Get.put(FavoritesController());

  Future<void> _removeFavorite(Restaurant r) async {
    await _ctrl.removeFavorite(r);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${r.name} dihapus dari favorit'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _openDetail(Restaurant r) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => DetailPage(restaurant: r)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Expanded(child: _favoritesTab()),
            ],
          ),
        ),
      ),
    );
  }

  // Header Halaman & Tombol Kembali
  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.onBackToHome != null) {
                widget.onBackToHome!();
              } else if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line, width: 1),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: AppColors.charcoal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Restoran Favorit', style: AppText.display(20)),
                const Text(
                  'Daftar kuliner pilihan yang kamu simpan',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Daftar Restoran Favorit (Reaktif dengan GetX Obx)
  Widget _favoritesTab() {
    return Obx(() {
      if (_ctrl.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        );
      }
      if (_ctrl.errorMessage.value != null) {
        return _errorState(_ctrl.errorMessage.value!, _ctrl.loadFavorites);
      }
      if (_ctrl.favorites.isEmpty) {
        return _emptyState(
          Icons.favorite_border,
          'Belum ada restoran favorit',
          'Jelajahi kuliner dan ketuk ikon hati untuk menyimpannya di sini.',
        );
      }
      return RefreshIndicator(
        onRefresh: _ctrl.loadFavorites,
        color: AppColors.orange,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: _ctrl.favorites.length,
          itemBuilder: (_, i) {
            final r = _ctrl.favorites[i];
            return _FavoriteCardItem(
              restaurant: r,
              onTap: () => _openDetail(r),
              onRemove: () => _removeFavorite(r),
            );
          },
        ),
      );
    });
  }

  Widget _emptyState(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState(String error, VoidCallback onRetry) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40, color: AppColors.red),
          const SizedBox(height: 8),
          const Text('Gagal memuat data'),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _FavoriteCardItem extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _FavoriteCardItem({
    required this.restaurant,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: RestaurantImage(
                    imageUrl: r.imageUrl,
                    category: r.category,
                    dishType: r.dishType,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.address,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r.priceRange,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: AppColors.red,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

