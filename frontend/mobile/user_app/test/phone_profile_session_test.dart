import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:user_app/core/network/api_endpoints.dart';
import 'package:user_app/core/network/auth_interceptor.dart';
import 'package:user_app/core/network/dio_provider.dart';
import 'package:user_app/features/auth/shared/auth_providers.dart';
import 'package:user_app/features/profile/shared/edit_profile_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'phone OTP activates the session used to read and edit the profile',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      const phone = '9876543210';
      const token = 'phone-session';
      final profile = {
        '_id': 'phone-user',
        'firstname': 'Phone',
        'lastname': 'User',
        'phoneNumber': phone,
      };

      final dio = Dio();
      addTearDown(dio.close);
      dio.interceptors.add(AuthInterceptor(storage));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            final Object data;
            switch (request.path) {
              case ApiEndpoints.verifyOtp:
                data = {
                  'token': token,
                  'data': profile,
                  'meta': {'needsProfile': false},
                };
              case ApiEndpoints.fetchProfile:
                expect(request.headers['Authorization'], 'Bearer $token');
                data = {'data': profile};
              case ApiEndpoints.editProfile:
                expect(request.headers['Authorization'], 'Bearer $token');
                expect(request.data['phoneNumber'], phone);
                profile['firstname'] = request.data['firstname'] as String;
                data = {'success': true};
              default:
                fail('Unexpected request: ${request.path}');
            }
            handler.resolve(Response(requestOptions: request, data: data));
          },
        ),
      );

      final container = ProviderContainer(
        overrides: [dioProvider.overrideWithValue(dio)],
      );
      addTearDown(container.dispose);
      expect(container.read(isLoggedInProvider), isFalse);

      bool? needsProfile;
      await container
          .read(authControllerProvider.notifier)
          .verifyOtp(
            phoneNumber: phone,
            otp: '1234',
            onSuccess: (value) => needsProfile = value,
          );
      expect(needsProfile, isFalse);
      expect(container.read(isLoggedInProvider), isTrue);
      expect(await storage.read(key: 'auth_token'), token);

      final editor = container.read(editProfileControllerProvider.notifier);
      await editor.loadProfile();
      final loaded = container.read(editProfileDataProvider)!;
      expect(loaded.phone, phone);
      editor.updateField(loaded.copyWith(firstName: 'Updated'));
      var saved = false;
      await editor.submitUpdate(() => saved = true);
      expect(saved, isTrue);
      expect(profile['firstname'], 'Updated');
      expect(container.read(isLoggedInProvider), isTrue);
    },
  );
}
