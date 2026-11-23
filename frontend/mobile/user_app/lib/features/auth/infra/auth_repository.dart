import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';
// auth/infra/auth_repository.dart

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:user_app/core/errors/app_exception.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // ✅ Import secure storage
import 'package:user_app/core/network/api_endpoints.dart';
import 'package:user_app/firebase_options.dart';

import '../domain/auth_model.dart';
import 'google_sign_in_error.dart';

class AuthRepository {
  final Dio _dio;
  final FlutterSecureStorage _storage;
  final bool useFirebasePhoneLogin;
  Future<FirebaseApp>? _firebaseApp;
  String? _verificationPhone;
  String? _verificationId;
  int? _resendToken;
  firebase.PhoneAuthCredential? _automaticCredential;
  Object? _phoneAttempt;
  String? _firebaseIdToken;

  // ✅ Require storage in the constructor
  AuthRepository(
    this._dio,
    this._storage, {
    this.useFirebasePhoneLogin = false,
  });

  bool hasAutomaticPhoneCredential(String phoneNumber) =>
      _verificationPhone == phoneNumber && _automaticCredential != null;

  Future<firebase.FirebaseAuth> _phoneAuth() async {
    try {
      _firebaseApp ??= Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return firebase.FirebaseAuth.instanceFor(app: await _firebaseApp!);
    } catch (_) {
      _firebaseApp = null;
      throw const AppException(
        'Phone verification could not start. Please try again.',
      );
    }
  }

  Future<Map<String, dynamic>> _sendFirebaseOtp(String phoneNumber) async {
    final auth = await _phoneAuth();
    final resendToken = _verificationPhone == phoneNumber ? _resendToken : null;
    _verificationPhone = phoneNumber;
    _verificationId = null;
    _resendToken = null;
    _automaticCredential = null;
    _firebaseIdToken = null;
    final result = Completer<Map<String, dynamic>>();
    const sent = <String, dynamic>{'data': <String, dynamic>{}};

    // Use a callback-local attempt to ignore callbacks from an earlier resend.
    final attempt = Object();
    _phoneAttempt = attempt;
    unawaited(
      auth
          .verifyPhoneNumber(
            phoneNumber: '+91$phoneNumber',
            forceResendingToken: resendToken,
            verificationCompleted: (credential) {
              if (_phoneAttempt != attempt) return;
              _automaticCredential = credential;
              if (!result.isCompleted) result.complete(sent);
            },
            verificationFailed: (error) {
              if (!result.isCompleted) {
                result.completeError(_firebasePhoneError(error));
              }
            },
            codeSent: (verificationId, token) {
              if (_phoneAttempt != attempt) return;
              _verificationId = verificationId;
              _resendToken = token;
              if (!result.isCompleted) result.complete(sent);
            },
            codeAutoRetrievalTimeout: (verificationId) {
              if (_phoneAttempt != attempt) return;
              _verificationId = verificationId;
              if (!result.isCompleted) result.complete(sent);
            },
          )
          .onError<Object>((error, stack) {
            if (!result.isCompleted) {
              result.completeError(
                error is firebase.FirebaseAuthException
                    ? _firebasePhoneError(error)
                    : error,
                stack,
              );
            }
          }),
    );
    return result.future.timeout(
      const Duration(seconds: 70),
      onTimeout: () {
        if (_phoneAttempt == attempt) _phoneAttempt = null;
        throw const AppException(
          'Phone verification timed out. Please try again.',
        );
      },
    );
  }

  AppException _firebasePhoneError(firebase.FirebaseAuthException error) =>
      switch (error.code) {
        'invalid-verification-code' => const AppException(
          'Incorrect OTP. Please try again.',
        ),
        'session-expired' => const AppException(
          'This OTP has expired. Please request another code.',
        ),
        'too-many-requests' || 'quota-exceeded' => const AppException(
          'Too many verification requests. Please try again later.',
        ),
        _ => AppException(
          'Phone verification failed (${error.code}). Please try again.',
        ),
      };

  Future<String> _verifyFirebaseOtp(String phoneNumber, String otp) async {
    final cachedToken = _firebaseIdToken;
    if (_verificationPhone == phoneNumber && cachedToken != null) {
      return cachedToken;
    }
    final verificationId = _verificationId;
    final automatic = _automaticCredential;
    if (_verificationPhone != phoneNumber ||
        (automatic == null && verificationId == null)) {
      throw const AppException('Please request a new verification code.');
    }
    final auth = await _phoneAuth();
    try {
      final credential =
          automatic ??
          firebase.PhoneAuthProvider.credential(
            verificationId: verificationId!,
            smsCode: otp,
          );
      final result = await auth.signInWithCredential(credential);
      final user = result.user;
      final idToken = await user?.getIdToken();
      await auth.signOut();
      if (user?.phoneNumber != '+91$phoneNumber' || idToken == null) {
        throw const AppException('The verified phone number did not match.');
      }
      return _firebaseIdToken = idToken;
    } on firebase.FirebaseAuthException catch (error) {
      throw _firebasePhoneError(error);
    }
  }

  void _finishFirebaseVerification() {
    _phoneAttempt = null;
    _verificationPhone = null;
    _verificationId = null;
    _resendToken = null;
    _automaticCredential = null;
    _firebaseIdToken = null;
  }

  // ── PUT /auth/mobile/complete-profile ────────────────────────────────────
  Future<AuthUser> completeProfile({
    required String fullName,
    required String email,
    required String city,
    required String address,
    required List<String> categories,
    required String businessName,
    required String workType,
  }) async {
    // ✅ FIX 1: Use FormData for multipart/form-data instead of a standard Map
    final formData = FormData.fromMap({
      'fullName': fullName,
      'email': email,
      'city': city,
      'businessName': businessName,
      'workType': workType,
      'address': address,
    });

    // ✅ FIX 2: Handle the Array for multipart form data.
    // Notice in Postman the key is exactly 'categories[]'
    for (var category in categories) {
      formData.fields.add(MapEntry('categories[]', category));
    }

    // ✅ FIX 3: Backend route is POST /auth/mobile/complete-profile
    final res = await _dio.post(ApiEndpoints.completeProfile, data: formData);

    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;

    return AuthUser.fromJson(data);
  }

  // ── POST /auth/mobile/request-otp-session ─────────────────────────────────
  Future<Map<String, dynamic>> sendOtp({required String phoneNumber}) async {
    if (useFirebasePhoneLogin) return _sendFirebaseOtp(phoneNumber);
    final res = await _dio.post(
      ApiEndpoints.requestOtp,
      data: {'phoneNumber': phoneNumber},
    );

    return res.data as Map<String, dynamic>;
  }

  // ── POST /auth/login ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> requestOtpSession({
    required String phoneNumber,
    required String token,
  }) async {
    if (useFirebasePhoneLogin) return _sendFirebaseOtp(phoneNumber);
    final res = await _dio.post(
      ApiEndpoints.requestOtpSession,
      data: {'phoneNumber': phoneNumber},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return res.data as Map<String, dynamic>;
  }

  // ── POST /auth/mobile/verify-otp (Standard Flow) ──────────────────────────
  // ── POST /auth/mobile/verify-otp (Standard Flow) ──────────────────────────
  Future<({AuthUser? user, String token, bool needsProfile})> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    final res = useFirebasePhoneLogin
        ? await _dio.post(
            ApiEndpoints.firebasePhoneLogin,
            data: {'idToken': await _verifyFirebaseOtp(phoneNumber, otp)},
            options: Options(extra: {'skipSessionAuth': true}),
          )
        : await _dio.post(
            ApiEndpoints.verifyOtp,
            data: {'phoneNumber': phoneNumber, 'otp': otp},
          );

    final body = res.data as Map<String, dynamic>;

    // 1. Save Token
    final String token = body['token'] as String;
    await _storage.write(key: 'auth_token', value: token);
    if (useFirebasePhoneLogin) _finishFirebaseVerification();

    // 2. Extract meta object
    final Map<String, dynamic>? meta = body['meta'] as Map<String, dynamic>?;

    //  Strictly use 'isNewUser' only. Default to false if missing.
    final bool isNewUser = meta?['isNewUser'] as bool? ?? false;

    // Assign it directly to needsProfile for your UI to use
    final bool needsProfile = meta?['needsProfile'] as bool? ?? isNewUser;

    // 3. Parse User Data
    AuthUser? user;
    final Map<String, dynamic>? data = body['data'] as Map<String, dynamic>?;

    if (data != null) {
      user = AuthUser.fromJson(data);
    }

    return (user: user, token: token, needsProfile: needsProfile);
  }

  // ── POST /auth/mobile/verify-otp-session (Google Flow) ────────────────────
  Future<Map<String, dynamic>> verifyOtpSession({
    required String phoneNumber,
    required String otp,
    required String token, // The Google Bearer token
  }) async {
    final res = await _dio.post(
      useFirebasePhoneLogin
          ? ApiEndpoints.firebasePhoneSession
          : ApiEndpoints.verifyOtpSession,
      data: useFirebasePhoneLogin
          ? {'idToken': await _verifyFirebaseOtp(phoneNumber, otp)}
          : {'phoneNumber': phoneNumber, 'otp': otp},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    final body = res.data as Map<String, dynamic>;

    // ✅ SAVE TOKEN IMMEDIATELY IF PRESENT
    if (body['token'] != null) {
      await _storage.write(key: 'auth_token', value: body['token'] as String);
    }
    if (useFirebasePhoneLogin) _finishFirebaseVerification();

    return body;
  }

  // ── GET /auth/google ──────────────────────────────────────────────────────
  Future<({AuthUser user, String token})> googleAuth() async {
    // 1. Trigger the native Google Sign-In UI
    final configuredClientId = dotenv.env['MOBILE_USER_GOOGLE_CLIENT_ID']
        ?.trim();
    final serverClientId =
        configuredClientId != null && configuredClientId.isNotEmpty
        ? configuredClientId
        : (dotenv.env['USER_GOOGLE_WEB_CLIENT_ID'] ??
                  dotenv.env['USER_GOOGLE_CLIENT_ID'])
              ?.trim();
    if (serverClientId == null || serverClientId.isEmpty) {
      throw const AppException(
        'Google sign-in is not configured: MOBILE_USER_GOOGLE_CLIENT_ID is missing.',
      );
    }
    final GoogleSignIn googleSignIn = GoogleSignIn(
      scopes: ['email', 'profile'],
      serverClientId: serverClientId,
    );
    GoogleSignInAccount? googleUser;
    GoogleSignInAuthentication googleAuth;
    try {
      // Explicit login must allow account selection rather than reuse the
      // native Google session left over from the previous app account.
      await googleSignIn.signOut();
      if (kDebugMode) debugPrint('[GoogleAuth] Opening Google account picker');
      googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw const AppException('Google Sign-In canceled');
      }
      googleAuth = await googleUser.authentication;
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuth] Native sign-in failed: ${error.code}; ${error.message}',
        );
      }
      throw googleSignInError(error);
    }

    // 2. Extract the secure ID Token from Google
    final String? idToken = googleAuth.idToken;

    if (idToken == null) {
      throw const AppException(
        'Google did not return an ID token. Check the Web client ID configuration.',
      );
    }

    // 3. Send the token to YOUR backend
    if (kDebugMode) {
      debugPrint(
        '[GoogleAuth] ID token received; contacting ${_dio.options.baseUrl}${ApiEndpoints.googleAuth}',
      );
    }
    late final Response<dynamic> res;
    try {
      res = await _dio.post(
        ApiEndpoints.googleAuth,
        data: {'idToken': idToken},
        options: Options(
          receiveTimeout: const Duration(seconds: 90),
          extra: {'skipSessionAuth': true},
        ),
      );
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuth] Backend request failed: ${error.type.name}; HTTP ${error.response?.statusCode ?? "no response"}',
        );
      }
      final responseData = error.response?.data;
      if (responseData is Map &&
          responseData['protection'] is Map &&
          responseData['protection']['vercel_auth_enabled'] == true) {
        throw const AppException(
          'The app is using a backend protected by Vercel Authentication. '
          'Use the public production API URL and rebuild the app.',
        );
      }
      rethrow;
    }
    if (kDebugMode) {
      debugPrint('[GoogleAuth] Backend responded: HTTP ${res.statusCode}');
    }

    final body = res.data;
    if (body is! Map<String, dynamic> ||
        body['user'] is! Map<String, dynamic> ||
        body['token'] is! String ||
        (body['token'] as String).isEmpty) {
      throw const AppException(
        'The server returned an unexpected Google login response. Check the deployed mobile authentication endpoint.',
      );
    }
    final userData = body['user'] as Map<String, dynamic>;
    final token = body['token'] as String;

    // ✅ SAVE TOKEN IMMEDIATELY TO STORAGE
    await _storage.write(key: 'auth_token', value: token);

    return (user: AuthUser.fromJson(userData), token: token);
  }

  // ── LOGOUT ────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    final res = await _dio.get(
      ApiEndpoints.logout,
      options: Options(responseType: ResponseType.plain),
    );

    // ✅ DELETE TOKEN FROM STORAGE ON LOGOUT
    await _storage.delete(key: 'auth_token');

    debugPrint("Logout response: ${res.data}");
  }

  // ── Create Razorpay Order ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> createRegistrationOrder() async {
    final res = await _dio.post(ApiEndpoints.createRegistrationOrder);
    final body = res.data as Map<String, dynamic>;
    return body['data'];
  }

  // ── Verify Razorpay Payment ────────────────────────────────────────────────
  Future<void> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    required String fullName,
    required String email,
    required String city,
    required List<String> categories,
    required String businessName,
    required String workType,
  }) async {
    final res = await _dio.post(
      ApiEndpoints.verifyRegistrationPayment,
      data: {
        'razorpayOrderId': orderId,
        'razorpayPaymentId': paymentId,
        'razorpaySignature': signature,
        'membershipOnly': true,
        'fullName': fullName,
        'email': email,
        'city': city,
        'categories': categories,
        'businessName': businessName,
        'workType': workType,
      },
    );

    // ✅ If the backend returns a refreshed token after payment/profile completion, save it!
    final body = res.data as Map<String, dynamic>?;
    if (body != null && body['token'] != null) {
      await _storage.write(key: 'auth_token', value: body['token'] as String);
    }
  }
}
