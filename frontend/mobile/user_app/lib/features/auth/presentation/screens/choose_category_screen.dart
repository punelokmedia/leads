// features/auth/presentation/screens/choose_category_screen.dart

import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ✅ Import flutter_svg
import 'package:user_app/app/app_router.dart';
import 'package:user_app/core/theme/app_colors.dart';
import 'package:user_app/core/theme/app_text_styles.dart';
import 'package:user_app/core/utils/media_url.dart';
import 'package:user_app/core/utils/snackbar_helper.dart';
import 'package:user_app/core/network/dio_provider.dart';
import 'package:user_app/core/errors/error_handler.dart';
import 'package:user_app/core/errors/app_exception.dart';
import 'package:user_app/features/auth/infra/category_repository.dart';
import 'package:user_app/features/auth/presentation/widgets/auth_common_widgets.dart';

import '../../shared/auth_providers.dart';
import '../../shared/profile_draft_provider.dart';

class ChooseCategoryScreen extends ConsumerStatefulWidget {
  const ChooseCategoryScreen({super.key});

  @override
  ConsumerState<ChooseCategoryScreen> createState() =>
      _ChooseCategoryScreenState();
}

class _ChooseCategoryScreenState extends ConsumerState<ChooseCategoryScreen> {
  final Set<String> _selectedCategoryIds = {};
  bool _hasPreselected = false;
  final _referralCode = TextEditingController();
  bool _applyingReferral = false;

  @override
  void initState() {
    super.initState();
    _referralCode.text = ref.read(profileDraftProvider).referralCode;
  }

  @override
  void dispose() {
    _referralCode.dispose();
    super.dispose();
  }

  final List<Color> _uiColors = [
    const Color(0xFF4522C2),
    const Color(0xFFE65100),
    const Color(0xFFE91E63),
    const Color(0xFF1976D2),
    const Color(0xFFFBC02D),
    const Color(0xFF795548),
    const Color(0xFF8D6E63),
    const Color(0xFFE040FB),
    const Color(0xFFC2185B),
    const Color(0xFF388E3C),
    const Color(0xFF03A9F4),
  ];

  Future<void> _onContinue() async {
    if (_applyingReferral || ref.read(authControllerProvider).isLoading) return;
    if (_selectedCategoryIds.isEmpty) {
      SnackbarHelper.showWarning(
        context,
        'Please select at least one category',
      );
      return;
    }

    final code = _referralCode.text.trim().toUpperCase();
    if (code.isNotEmpty) {
      setState(() => _applyingReferral = true);
      try {
        final response = await ref
            .read(dioProvider)
            .post('api/v1/referrals/apply', data: {'referralCode': code});
        if (response.data['success'] != true) {
          throw AppException(
            response.data['message']?.toString() ??
                'Unable to apply referral code.',
          );
        }
      } catch (error) {
        if (mounted) {
          SnackbarHelper.showError(context, ErrorHandler.handle(error).message);
        }
        return;
      } finally {
        if (mounted) setState(() => _applyingReferral = false);
      }
      if (!mounted) return;
    }

    final draft = ref.read(profileDraftProvider);

    ref
        .read(profileDraftProvider.notifier)
        .updateCategories(_selectedCategoryIds.toList());

    await ref
        .read(authControllerProvider.notifier)
        .completeProfile(
          fullName: draft.fullName,
          email: draft.email,
          businessName: draft.businessName,
          workType: draft.workType,
          city: draft.cityId.isNotEmpty ? draft.cityId : draft.city,
          categories: _selectedCategoryIds.toList(),
          address: draft.address,
          onSuccess: () {
            if (!mounted) return;
            ref.read(authControllerProvider.notifier).clearError();
            context.go(AppRouter.accountCreatedPath);
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading =
        ref.watch(authControllerProvider).isLoading || _applyingReferral;
    final categoriesAsync = ref.watch(categoriesProvider);
    ref.listen(authErrorProvider, (previous, next) {
      if (next != null && next != previous) {
        SnackbarHelper.showError(context, next);
      }
    });

    if (categoriesAsync.hasValue && !_hasPreselected) {
      final draftWorkType = ref.read(profileDraftProvider).workType;
      for (var category in categoriesAsync.value!) {
        if (category.name == draftWorkType) {
          _selectedCategoryIds.add(category.id);
          break;
        }
      }
      _hasPreselected = true;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Theme.of(context).colorScheme.onSurface,
            size: 20.r,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Select Categories',
          style: AppTextStyles.poppins(
            fontSize: 22.sp,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: 10.h),
                    Center(
                      child: Text(
                        'Choose categories you want\nto receive leads for',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.poppins(
                          fontSize: 14.sp,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                          height: 1.4,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: TextField(
                        controller: _referralCode,
                        enabled: !isLoading,
                        maxLength: 26,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Referral code (optional)',
                          helperText:
                              'Have an invite code? Enter it before continuing.',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),

                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: categoriesAsync.when(
                        data: (categories) {
                          if (categories.isEmpty) {
                            return const Center(
                              child: Text("No categories found."),
                            );
                          }
                          return Column(
                            children: List.generate(categories.length, (index) {
                              final category = categories[index];
                              final color = _uiColors[index % _uiColors.length];

                              // ✅ Pass the icon URL to the builder
                              return _buildCategoryItem(
                                id: category.id,
                                name: category.name,
                                iconUrl: category.icon,
                                iconColor: color,
                              );
                            }),
                          );
                        },
                        loading: () => Padding(
                          padding: EdgeInsets.only(top: 40.h),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (err, stack) => Padding(
                          padding: EdgeInsets.only(top: 40.h),
                          child: Column(
                            children: [
                              Text(
                                'Could not load categories. Please try again.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.poppins(
                                  fontSize: 14.sp,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              TextButton(
                                onPressed: () =>
                                    ref.invalidate(categoriesProvider),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 100.h),
                  ],
                ),
              ),
            ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 30.h),
                color: Theme.of(context).colorScheme.surface,
                child: AuthPrimaryButton(
                  label: 'Continue',
                  isLoading: isLoading,
                  onTap: _onContinue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Custom List Item ──
  Widget _buildCategoryItem({
    required String id,
    required String name,
    required String iconUrl, // ✅ Added iconUrl
    required Color iconColor,
  }) {
    final isSelected = _selectedCategoryIds.contains(id);

    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedCategoryIds.remove(id);
              } else {
                _selectedCategoryIds.add(id);
              }
            });
          },
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: Row(
              children: [
                _buildCategoryIcon(iconUrl, iconColor),

                SizedBox(width: 16.w),
                Expanded(
                  child: Text(
                    name,
                    style: AppTextStyles.poppins(
                      fontSize: 15.sp,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Container(
                  width: 22.r,
                  height: 22.r,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.purple73 : Colors.transparent,
                    borderRadius: BorderRadius.circular(4.r),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.purple73
                          : Theme.of(context).colorScheme.outlineVariant,
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? Icon(Icons.check, color: Colors.white, size: 16.r)
                      : null,
                ),
              ],
            ),
          ),
        ),
        Divider(
          height: 1,
          thickness: 1,
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ],
    );
  }

  Widget _buildCategoryIcon(String iconUrl, Color iconColor) {
    final fallback = Icon(Icons.category_rounded, color: iconColor, size: 24.r);
    final resolved = MediaUrl.resolve(iconUrl);
    if (resolved == null) return fallback;

    if (MediaUrl.isSvg(resolved)) {
      return SvgPicture.network(
        resolved,
        width: 24.r,
        height: 24.r,
        colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
        placeholderBuilder: (_) => Icon(
          Icons.category_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 24.r,
        ),
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.network(
      resolved,
      width: 24.r,
      height: 24.r,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
