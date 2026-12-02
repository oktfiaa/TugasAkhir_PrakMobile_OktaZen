import 'package:flutter/material.dart';

import '../models/user_ai_profile.dart';
import '../props/app_colors.dart';
import '../props/app_text.dart';
import '../services/ai_recommendation_service.dart';
import '../services/location_service.dart';

/// Halaman form sederhana untuk mengatur preferensi & personalisasi kuliner.
class AiProfilePage extends StatefulWidget {
  const AiProfilePage({super.key});

  @override
  State<AiProfilePage> createState() => _AiProfilePageState();
}

class _AiProfilePageState extends State<AiProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();

  // Warna field & aksen (mudah diubah jika diperlukan)
  static const Color _fieldColor = Color(0xFFF4F5F7);
  static const Color _accentColor = AppColors.orange;

  String? _occupation;
  String? _mealBudget;
  String _dietaryPreference = 'Semua Makanan';
  final List<String> _favoriteTastes = [];
  final List<String> _preferredPlaces = [];

  bool _loading = true;
  bool _saving = false;
  bool _hasSavedProfile = false;

  static const _occupations = [
    'Mahasiswa / Pelajar',
    'Karyawan Swasta',
    'PNS / ASN / BUMN',
    'Wirausaha / Bisnis',
    'Freelancer / Kreatif',
    'Lainnya',
  ];

  static const _budgetOptions = [
    'Hemat (< Rp 20.000)',
    'Menengah (Rp 20.000 - Rp 45.000)',
    'Santai (Rp 45.000 - Rp 80.000)',
    'Eksklusif (> Rp 80.000)',
  ];

  static const _tasteOptions = [
    'Pedas',
    'Manis',
    'Gurih / Asin',
    'Asam Segar',
    'Rempah Nusantara',
  ];

  static const _placeTypeOptions = [
    'Restoran',
    'Cafe',
    'Fast Food',
    'Food Court',
    'Warung Tradisional',
    'Angkringan',
  ];

  static const _dietOptions = [
    'Semua Makanan',
    'Halal',
    'Bebas Santan',
    'Vegetarian',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final p = await AiRecommendationService.instance.getProfile();
    if (p != null) {
      _hasSavedProfile = p.isCompleted;
      _occupation = p.occupation;
      _addressCtrl.text = p.address ?? '';
      _mealBudget = p.mealBudget;
      _dietaryPreference = p.dietaryPreference ?? 'Semua Makanan';
      _favoriteTastes
        ..clear()
        ..addAll(p.favoriteTastes);
      _preferredPlaces
        ..clear()
        ..addAll(p.preferredPlaces);
    }

    if (_addressCtrl.text.trim().isEmpty) {
      final loc = LocationService.instance.currentLocation.value;
      if (loc != null) {
        final autoAddr = loc.address.trim().isNotEmpty ? loc.address : loc.city;
        _addressCtrl.text = autoAddr;
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _deleteProfile() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Personalisasi?'),
        content: const Text(
          'Preferensi selera kamu akan dihapus dan rekomendasi di beranda akan kembali ke tampilan awal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await AiRecommendationService.instance.clearProfile();
    if (!mounted) return;
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Personalisasi selera telah dihapus.'),
        backgroundColor: AppColors.charcoal,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_favoriteTastes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu rasa kesukaan'),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final existing = await AiRecommendationService.instance.getProfile();
      final profile = UserAiProfile(
        gender: existing?.gender,
        age: existing?.age,
        monthlyIncome: existing?.monthlyIncome,
        housingType: existing?.housingType,
        preferredVibe: existing?.preferredVibe,
        occupation: _occupation,
        address: _addressCtrl.text.trim(),
        mealBudget: _mealBudget,
        dietaryPreference: _dietaryPreference,
        favoriteTastes: List.from(_favoriteTastes),
        preferredPlaces: List.from(_preferredPlaces),
      );

      await AiRecommendationService.instance.saveProfile(profile);
      if (!mounted) return;

      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preferensi kuliner berhasil disimpan.'),
          backgroundColor: AppColors.greenDark,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      filled: true,
      fillColor: _fieldColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _accentColor, width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.charcoal,
        ),
      ),
    );
  }

  Widget _chipGroup({
    required List<String> options,
    required List<String> selectedList,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((item) {
        final selected = selectedList.contains(item);
        return FilterChip(
          label: Text(item),
          selected: selected,
          showCheckmark: false,
          backgroundColor: _fieldColor,
          selectedColor: _accentColor,
          labelStyle: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.charcoal,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide.none,
          ),
          onSelected: (val) {
            setState(() {
              val ? selectedList.add(item) : selectedList.remove(item);
            });
          },
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text('Personalisasi Selera', style: AppText.display(18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accentColor))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // Pilihan Pekerjaan
                  _fieldLabel('Pekerjaan / Aktivitas'),
                  DropdownButtonFormField<String>(
                    initialValue: _occupations.contains(_occupation) ? _occupation : null,
                    isExpanded: true,
                    decoration: _fieldDecoration('Pilih pekerjaan'),
                    items: _occupations
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _occupation = v),
                  ),
                  const SizedBox(height: 16),

                  // Input Area / Domisili (otomatis dari GPS)
                  _fieldLabel('Area / Domisili'),
                  TextFormField(
                    controller: _addressCtrl,
                    decoration: _fieldDecoration('Contoh: Sleman, Yogyakarta'),
                  ),
                  const SizedBox(height: 16),

                  // Pilihan Budget Makan
                  _fieldLabel('Budget Sekali Makan *'),
                  DropdownButtonFormField<String>(
                    initialValue: _budgetOptions.contains(_mealBudget) ? _mealBudget : null,
                    isExpanded: true,
                    decoration: _fieldDecoration('Pilih budget makan'),
                    items: _budgetOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    validator: (v) => v == null ? 'Pilih budget makan terlebih dahulu' : null,
                    onChanged: (v) => setState(() => _mealBudget = v),
                  ),
                  const SizedBox(height: 16),

                  // Pilihan Rasa Kesukaan
                  _fieldLabel('Rasa Kesukaan *'),
                  _chipGroup(options: _tasteOptions, selectedList: _favoriteTastes),
                  const SizedBox(height: 16),

                  // Pilihan Tipe Tempat Favorit
                  _fieldLabel('Tipe Tempat Favorit'),
                  _chipGroup(options: _placeTypeOptions, selectedList: _preferredPlaces),
                  const SizedBox(height: 16),

                  // Pilihan Preferensi Diet
                  _fieldLabel('Preferensi Diet'),
                  DropdownButtonFormField<String>(
                    initialValue: _dietOptions.contains(_dietaryPreference)
                        ? _dietaryPreference
                        : 'Semua Makanan',
                    isExpanded: true,
                    decoration: _fieldDecoration('Pilih preferensi diet'),
                    items: _dietOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(
                      () => _dietaryPreference = v ?? 'Semua Makanan',
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Tombol Simpan Preferensi
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Simpan Preferensi',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  if (_hasSavedProfile) ...[
                    const SizedBox(height: 12),
                    // Tombol Hapus Personalisasi
                    SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: _saving ? null : _deleteProfile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.red,
                          side: const BorderSide(color: AppColors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Hapus Personalisasi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
