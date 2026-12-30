import 'dart:convert';

import 'package:car_rental_system/screens/Auth/boarding_screen.dart';
import 'package:car_rental_system/screens/Auth/login_screen.dart';
import 'package:car_rental_system/screens/Auth/splash_screen.dart';
import 'package:car_rental_system/screens/main_nav_wrapper.dart';
import 'package:car_rental_system/services/api_client.dart';
import 'package:car_rental_system/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const user = {
  'id': 7,
  'first_name': 'Sara',
  'email': 'sara@example.com',
  'phone_number': '0300',
};
const password = 'Str0ng!Pass';

/// Answers like the Django API and records every request.
class FakeServer {
  final requests = <String, Map<String, dynamic>>{};
  bool verified = false;
  bool offline = false;
  int refreshStatus = 200;

  Future<http.Response> handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');
    final path = request.url.path.replaceFirst('/api/accounts/', '');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    requests[path] = {
      ...body,
      'authorization': request.headers['Authorization'],
    };

    http.Response reply(int status, Object data) =>
        http.Response(jsonEncode(data), status);

    switch (path) {
      case 'register/':
        if (body['email'] == 'taken@example.com') {
          return reply(400, {
            'email': ['A user with this email already exists.'],
          });
        }
        return reply(201, user);
      case 'verify-email/':
        if (body['otp'] != '123456') {
          return reply(400, {'detail': 'Invalid or expired code.'});
        }
        verified = true;
        return reply(200, {'detail': 'ok'});
      case 'login/':
        if (body['password'] != password) {
          return reply(401, {'detail': 'Incorrect email or password.'});
        }
        if (!verified) {
          return reply(403, {
            'detail': 'Verify your email before logging in.',
            'code': 'email_not_verified',
          });
        }
        return reply(200, {
          'access': 'access-1',
          'refresh': 'refresh-1',
          'user': user,
        });
      case 'token/refresh/':
        return reply(refreshStatus, {'access': 'access-2'});
      default:
        return reply(200, {'detail': 'ok'});
    }
  }
}

void main() {
  late FakeServer server;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer();
    ApiClient.client = MockClient(server.handle);
    await AuthService.signOut();
    server.requests.clear();
  });

  Finder field(String hint) => find.widgetWithText(TextField, hint);

  Future<void> openLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> enterLogin(WidgetTester tester, [String pass = password]) async {
    await tester.enterText(field('Email Address'), 'sara@example.com');
    await tester.enterText(field('Password'), pass);
    await tapText(tester, 'LOGIN');
  }

  testWidgets('sign up, verify the code and land on home', (tester) async {
    await openLogin(tester);
    await tapText(tester, 'Sign Up');
    await tester.enterText(field('Full Name'), 'Sara');
    await tester.enterText(field('Email Address'), 'sara@example.com');
    await tester.enterText(field('Phone Number'), '0300');
    await tester.enterText(field('Password'), password);
    await tester.enterText(field('Confirm Password'), password);
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tapText(tester, 'CREATE ACCOUNT');

    expect(server.requests['register/'], {
      'first_name': 'Sara',
      'email': 'sara@example.com',
      'phone_number': '0300',
      'password': password,
      'confirm_password': password,
      'authorization': null,
    });
    expect(find.text('Verify Your Email'), findsOneWidget);

    await tester.enterText(field('6-digit code'), '999999');
    await tapText(tester, 'VERIFY');
    expect(find.text('Invalid or expired code.'), findsOneWidget);

    await tester.enterText(field('6-digit code'), '123456');
    await tapText(tester, 'VERIFY');
    expect(find.byType(MainNavWrapper), findsOneWidget);
    expect(AuthService.currentUser?.name, 'Sara');
  });

  testWidgets('sign up shows the server error', (tester) async {
    await openLogin(tester);
    await tapText(tester, 'Sign Up');
    await tester.enterText(field('Full Name'), 'Sara');
    await tester.enterText(field('Email Address'), 'taken@example.com');
    await tester.enterText(field('Phone Number'), '0300');
    await tester.enterText(field('Password'), password);
    await tester.enterText(field('Confirm Password'), password);
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tapText(tester, 'CREATE ACCOUNT');
    expect(find.text('A user with this email already exists.'), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('login with a wrong password shows an error', (tester) async {
    await openLogin(tester);
    await enterLogin(tester, 'wrong');
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(AuthService.isLoggedIn, isFalse);
  });

  testWidgets('unverified login sends a new code first', (tester) async {
    await openLogin(tester);
    await enterLogin(tester);
    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(server.requests, contains('resend-otp/'));
  });

  testWidgets('login reports an unreachable server', (tester) async {
    server.offline = true;
    await openLogin(tester);
    await enterLogin(tester);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
  });

  testWidgets('forgot password resets through a code', (tester) async {
    await openLogin(tester);
    await tester.enterText(field('Email Address'), 'sara@example.com');
    await tapText(tester, 'Forgot Password?');
    await tapText(tester, 'SEND CODE');
    expect(server.requests['forgot-password/']?['email'], 'sara@example.com');

    await tester.enterText(field('6-digit code'), '123456');
    await tester.enterText(field('New Password'), 'N3w!Secret#');
    await tester.enterText(field('Confirm New Password'), 'N3w!Secret#');
    await tapText(tester, 'RESET PASSWORD');
    expect(server.requests['reset-password/']?['otp'], '123456');
    expect(server.requests['reset-password/']?['new_password'], 'N3w!Secret#');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Password changed. Please log in.'), findsOneWidget);
  });

  group('saved login', () {
    Future<void> start(WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'session': jsonEncode({'refresh': 'refresh-1', 'user': user}),
      });
      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      await tester.pump(const Duration(milliseconds: 2100));
      await tester.pumpAndSettle();
    }

    testWidgets('opens home when it is still valid', (tester) async {
      await start(tester);
      expect(find.byType(MainNavWrapper), findsOneWidget);
    });

    testWidgets('opens home when the server is offline', (tester) async {
      server.offline = true;
      await start(tester);
      expect(find.byType(MainNavWrapper), findsOneWidget);
    });

    testWidgets('is removed when the server rejects it', (tester) async {
      server.refreshStatus = 401;
      await start(tester);
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(
        await const FlutterSecureStorage().read(key: 'session'),
        isNull,
      );
    });
  });

  test('logout cancels the token on the server and clears it here', () async {
    server.verified = true;
    await AuthService.signIn(email: 'sara@example.com', password: password);
    expect(AuthService.isLoggedIn, isTrue);

    await AuthService.signOut();
    expect(server.requests['logout/'], {
      'refresh': 'refresh-1',
      'authorization': 'Bearer access-2',
    });
    expect(AuthService.isLoggedIn, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'session'), isNull);
  });
}
