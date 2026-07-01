import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import 'package:poultry_ai/l10n/app_localizations.dart';
import '../../../core/constants/colors.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/neon_text_field.dart';
import '../../settings/providers/locale_provider.dart';

class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  ConsumerState<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends ConsumerState<LanguageSelectionScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _allLanguages = [
    {'title': 'English', 'subtitle': 'English', 'localeCode': 'en'},
    {'title': 'हिंदी', 'subtitle': 'Hindi', 'localeCode': 'hi'},
    {'title': 'मराठी', 'subtitle': 'Marathi', 'localeCode': 'mr'},
    {'title': 'বাংলা', 'subtitle': 'Bengali', 'localeCode': 'bn'},
    {'title': 'తెలుగు', 'subtitle': 'Telugu', 'localeCode': 'te'},
    {'title': 'தமிழ்', 'subtitle': 'Tamil', 'localeCode': 'ta'},
    {'title': 'ગુજરાતી', 'subtitle': 'Gujarati', 'localeCode': 'gu'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(localeProvider);
    final l10n = AppLocalizations.of(context)!;

    final filteredLanguages = _allLanguages.where((lang) {
      final query = _searchQuery.toLowerCase();
      return lang['title']!.toLowerCase().contains(query) ||
             lang['subtitle']!.toLowerCase().contains(query);
    }).toList();

    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: keyboardVisible ? 16.0 : 40.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: keyboardVisible ? 8 : 20),
                FadeInDown(
                  child: Text(
                    l10n.selectLanguage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: keyboardVisible ? 24 : 32,
                      fontWeight: FontWeight.bold,
                      shadows: const [
                        Shadow(color: Color(0x6600FF88), blurRadius: 15),
                      ],
                    ),
                  ),
                ),
                if (!keyboardVisible) ...[
                  const SizedBox(height: 12),
                  FadeInDown(
                    delay: const Duration(milliseconds: 200),
                    child: const Text(
                      'Choose your preferred language / अपनी पसंदीदा भाषा चुनें / तुमची पसंतीची भाषा निवडा',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: keyboardVisible ? 12 : 24),
                // Search Bar
                FadeInDown(
                  delay: const Duration(milliseconds: 300),
                  child: NeonTextField(
                    hintText: 'Search language...',
                    prefixIcon: Icons.search,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
                SizedBox(height: keyboardVisible ? 12 : 24),
                Expanded(
                  child: filteredLanguages.isEmpty
                      ? const Center(
                          child: Text(
                            'No languages found',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredLanguages.length,
                          itemBuilder: (context, index) {
                            final lang = filteredLanguages[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: FadeInUp(
                                delay: Duration(milliseconds: 350 + (index * 50)),
                                child: _buildLanguageOption(
                                  title: lang['title']!,
                                  subtitle: lang['subtitle']!,
                                  localeCode: lang['localeCode']!,
                                  isSelected: currentLocale.languageCode == lang['localeCode'],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                FadeInUp(
                  delay: const Duration(milliseconds: 800),
                  child: GestureDetector(
                    onTap: () => context.go('/login'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.45),
                            blurRadius: 20,
                            spreadRadius: 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n.next,
                            style: const TextStyle(
                              color: AppColors.background,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, color: AppColors.background, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageOption({
    required String title,
    required String subtitle,
    required String localeCode,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        ref.read(localeProvider.notifier).setLocale(Locale(localeCode));
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.card.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 15,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  title.substring(0, 1),
                  style: TextStyle(
                    color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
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
                    title,
                    style: TextStyle(
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }
}
