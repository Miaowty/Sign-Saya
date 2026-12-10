import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/sign_item.dart';
import '../../data/signs_dataset.dart';
import '../../providers/progress_controller.dart';
import '../../widgets/sign_visual_card.dart';
import '../../widgets/sign_detail_sheet.dart';
import '../camera_test/camera_test_screen.dart';

class DictionaryScreen extends StatefulWidget {
  final ProgressController progressController;

  const DictionaryScreen({
    super.key,
    required this.progressController,
  });

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  SignCategory? _selectedCategory;
  List<SignItem> _filteredSigns = [];

  @override
  void initState() {
    super.initState();
    _applyFilter();
    _searchController.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final query = _searchController.text.trim();
    var results = SignsDataset.search(query);

    if (_selectedCategory != null) {
      results = results.where((s) => s.category == _selectedCategory).toList();
    }

    setState(() {
      _filteredSigns = results;
    });
  }

  void _openSignDetail(SignItem sign) {
    final isMastered = widget.progressController.masteredSigns.contains(sign.id);
    SignDetailSheet.show(
      context,
      sign: sign,
      isMastered: isMastered,
      onToggleMastered: () {
        widget.progressController.markSignMastered(sign.id);
      },
      onTestInCamera: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CameraTestScreen(
              initialSign: sign,
              progressController: widget.progressController,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Sign Dictionary'),
            elevation: 0,
          ),
          body: Column(
            children: [
              // Search & Filter header
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search letters, phrases, gestures...',
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('All Signs', null),
                          _buildFilterChip('Alphabet', SignCategory.alphabet),
                          _buildFilterChip('Numbers', SignCategory.numbers),
                          _buildFilterChip('Greetings', SignCategory.greetings),
                          _buildFilterChip('Phrases', SignCategory.phrases),
                          _buildFilterChip('Emotions', SignCategory.emotions),
                          _buildFilterChip('Needs', SignCategory.needs),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Sign Results Grid
              Expanded(
                child: _filteredSigns.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_off_rounded, size: 56, color: AppColors.textMuted),
                            const SizedBox(height: 12),
                            const Text(
                              'No signs found',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Try searching with a different keyword or category.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.78,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: _filteredSigns.length,
                        itemBuilder: (ctx, index) {
                          final sign = _filteredSigns[index];
                          final isMastered = widget.progressController.masteredSigns.contains(sign.id);

                          return SignVisualCard(
                            sign: sign,
                            isMastered: isMastered,
                            onTap: () => _openSignDetail(sign),
                            onTestCamera: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CameraTestScreen(
                                    initialSign: sign,
                                    progressController: widget.progressController,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, SignCategory? category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = selected ? category : null;
          });
          _applyFilter();
        },
        selectedColor: AppColors.primaryContainer,
        backgroundColor: AppColors.surfaceVariant,
        labelStyle: TextStyle(
          color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? AppColors.primary : Colors.transparent,
          ),
        ),
      ),
    );
  }
}

