import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/provenance_badge.dart';
import '../../data/models/sign_entry.dart';
import '../../data/models/sign_language.dart';
import '../../data/models/sign_pack.dart';
import '../../data/packs/pack_repository.dart';
import '../../providers/progress_controller.dart';

class DictionaryScreen extends StatefulWidget {
  final ProgressController progressController;

  /// Repository supplying the ASL/FSL packs. Defaults to
  /// [PackRepository.instance] when null.
  final PackRepository? packRepository;

  const DictionaryScreen({
    super.key,
    required this.progressController,
    this.packRepository,
  });

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  late final PackRepository _packRepository;

  final TextEditingController _searchController = TextEditingController();
  SignLanguage _selectedLanguage = SignLanguage.asl;
  SignCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _packRepository = widget.packRepository ?? PackRepository.instance;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  SignPack? get _currentPack => _packRepository.packFor(_selectedLanguage);

  List<SignEntry> _filteredSigns() {
    final query = _searchController.text.trim().toLowerCase();
    final signs = _currentPack?.signs ?? const <SignEntry>[];

    return signs.where((sign) {
      if (_selectedCategory != null && sign.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return sign.gloss.toLowerCase().contains(query) ||
          sign.symbol.toLowerCase().contains(query) ||
          sign.description.toLowerCase().contains(query) ||
          _categoryLabel(sign.category).toLowerCase().contains(query);
    }).toList();
  }

  void _openSignDetail(SignEntry sign) {
    final isMastered = widget.progressController.masteredSigns.contains(
      sign.id,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => _SignDetailSheet(
            sign: sign,
            isMastered: isMastered,
            onMarkAsLearned: () {
              widget.progressController.markSignMastered(sign.id);
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final currentPack = _currentPack;
        final filteredSigns = _filteredSigns();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('Sign Dictionary'), elevation: 0),
          body: Column(
            children: [
              // Search & Filter header
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    // Language toggle
                    SegmentedButton<SignLanguage>(
                      segments: [
                        for (final language in SignLanguage.values)
                          ButtonSegment<SignLanguage>(
                            value: language,
                            label: Text(language.code),
                          ),
                      ],
                      selected: {_selectedLanguage},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _selectedLanguage = selection.first;
                        });
                      },
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.primaryContainer,
                        selectedForegroundColor: AppColors.primaryDark,
                        foregroundColor: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Experimental-pack warning (never for shipped packs)
                    if (currentPack != null &&
                        currentPack.status == PackStatus.experimental) ...[
                      ExperimentalPackBanner(pack: currentPack),
                      const SizedBox(height: 12),
                    ],

                    // Search Bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search letters, phrases, gestures...',
                        hintStyle: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon:
                            _searchController.text.isNotEmpty
                                ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                  ),
                                  onPressed: _searchController.clear,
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
                child:
                    filteredSigns.isEmpty
                        ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 56,
                                color: AppColors.textMuted,
                              ),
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
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 260,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                          itemCount: filteredSigns.length,
                          itemBuilder: (ctx, index) {
                            final sign = filteredSigns[index];
                            final isMastered = widget
                                .progressController
                                .masteredSigns
                                .contains(sign.id);

                            return _SignCard(
                              sign: sign,
                              isMastered: isMastered,
                              onTap: () => _openSignDetail(sign),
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

String _categoryLabel(SignCategory category) {
  switch (category) {
    case SignCategory.alphabet:
      return 'Alphabet';
    case SignCategory.numbers:
      return 'Numbers';
    case SignCategory.greetings:
      return 'Greetings';
    case SignCategory.phrases:
      return 'Phrases';
    case SignCategory.emotions:
      return 'Emotions';
    case SignCategory.needs:
      return 'Needs';
  }
}

String _difficultyLabel(int difficulty) {
  switch (difficulty) {
    case 1:
      return 'Beginner';
    case 2:
      return 'Intermediate';
    case 3:
      return 'Advanced';
    default:
      return 'Level $difficulty';
  }
}

class _SignCard extends StatelessWidget {
  const _SignCard({
    required this.sign,
    required this.isMastered,
    required this.onTap,
  });

  final SignEntry sign;
  final bool isMastered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              isMastered
                  ? AppColors.success.withValues(alpha: 0.5)
                  : AppColors.cardBorder,
          width: isMastered ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.12),
                            AppColors.secondary.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          sign.symbol,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                    if (isMastered)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                              size: 14,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Mastered',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _difficultyLabel(sign.difficulty),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  sign.gloss,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_categoryLabel(sign.category)} · ${_difficultyLabel(sign.difficulty)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                if (!sign.cameraVerifiable) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Motion / manual self-check',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentDark,
                    ),
                  ),
                ],
                const Spacer(),
                ProvenanceBadge(provenance: sign.provenance, compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignDetailSheet extends StatelessWidget {
  const _SignDetailSheet({
    required this.sign,
    required this.isMastered,
    required this.onMarkAsLearned,
  });

  final SignEntry sign;
  final bool isMastered;
  final VoidCallback onMarkAsLearned;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primaryContainer,
                        AppColors.secondaryContainer,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      sign.symbol,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sign.gloss,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_categoryLabel(sign.category)} · ${_difficultyLabel(sign.difficulty)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (isMastered) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Mastered',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                      if (!sign.cameraVerifiable) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Motion / manual self-check',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Full provenance: prototype signs always show the persistent
            // amber warning here.
            ProvenanceBadge(provenance: sign.provenance),
            const SizedBox(height: 20),

            _sectionTitle('Description'),
            const SizedBox(height: 8),
            Text(
              sign.description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            _sectionTitle('Hand Shape & Finger Steps'),
            const SizedBox(height: 12),
            ...sign.fingerSteps.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),

            _sectionTitle('Palm Orientation'),
            const SizedBox(height: 8),
            Text(
              sign.palmOrientation,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),

            if (sign.motion != null) ...[
              const SizedBox(height: 20),
              _sectionTitle('Motion'),
              const SizedBox(height: 8),
              Text(
                sign.motion!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],

            const SizedBox(height: 20),
            _sectionTitle('Tips'),
            const SizedBox(height: 8),
            Text(
              sign.tips,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  onMarkAsLearned();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Mark as Learned',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}
