import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/app_router.dart';
import 'package:user_app/features/profile/presentation/widgets/live_referral_section.dart';
import 'package:user_app/core/network/dio_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:user_app/core/theme/app_text_styles.dart';
import 'package:user_app/features/profile/infra/profile_repository.dart';
import 'package:user_app/features/profile/presentation/widgets/profile_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileControllerProvider);
    final profile = state.profile;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      body: SafeArea(
        child: Column(
          children: [
            const ProfileAppBar(),

            Expanded(
              child: state.isLoading
                  // ✅ Shimmer is added here
                  ? const ProfileShimmerLoading()
                  : state.errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.errorMessage!,
                            textAlign: TextAlign.center,
                          ),
                          FilledButton(
                            onPressed: () => ref
                                .read(profileControllerProvider.notifier)
                                .loadProfile(),
                            child: const Text('Retry'),
                          ),
                          TextButton(
                            onPressed: () => context.go(AppRouter.login),
                            child: const Text('Sign in again'),
                          ),
                        ],
                      ),
                    )
                  : profile == null
                  ? const SizedBox()
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 10.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24.w),
                            child: AvatarHeader(profile: profile),
                          ),
                          SizedBox(height: 24.h),
                          Divider(
                            height: 2.h,
                            thickness: 2.h,
                            color: const Color.fromRGBO(224, 224, 224, 1),
                          ),
                          SizedBox(height: 24.h),

                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Business Details',
                                        style: AppTextStyles.roboto(
                                          fontSize: 20.sp,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                          height: 1,
                                          letterSpacing: 0.01,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12.w),
                                    const EditButton(),
                                  ],
                                ),
                                SizedBox(height: 20.h),
                                LabeledCard(
                                  label: 'Business Name',
                                  value: profile.businessName,
                                ),
                                SizedBox(height: 16.h),
                                LabeledCard(
                                  label: 'Address',
                                  value: profile.cityName.isNotEmpty
                                      ? profile.cityName
                                      : profile.address,
                                ),
                                SizedBox(height: 16.h),
                                LabeledCard(
                                  label: 'GST Number',
                                  value: profile.gstNumber,
                                ),
                                SizedBox(height: 30.h),
                                LiveReferralSection(
                                  dio: ref.watch(dioProvider),
                                ),
                                SizedBox(height: 24.h),
                                LogoutTile(
                                  onTap: () {
                                    showDialog(
                                      context: context,
                                      barrierDismissible: true,
                                      builder: (context) =>
                                          const LogoutConfirmationDialog(),
                                    );
                                  },
                                ),
                                SizedBox(height: 40.h),
                                const ProfileIllustration(),
                                SizedBox(height: 40.h),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
