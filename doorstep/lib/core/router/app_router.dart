import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/providers/auth_state.dart';

// Screens placeholder declarations - we'll build these screens in the presentation package next
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/customer/presentation/screens/home_screen.dart';
import '../../features/customer/presentation/screens/service_listing_screen.dart';
import '../../features/customer/presentation/screens/service_detail_screen.dart';
import '../../features/customer/presentation/screens/schedule_service_screen.dart';
import '../../features/customer/presentation/screens/track_booking_screen.dart';
import '../../features/customer/presentation/screens/booking_history_screen.dart';
import '../../features/profile/presentation/screens/user_profile_screen.dart';
import '../../features/provider/presentation/screens/provider_dashboard_screen.dart';
import '../../features/provider/presentation/screens/booking_requests_screen.dart';
import '../../features/provider/presentation/screens/accept_reject_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final currentLoc = state.uri.path;
      
      // If we are checking initial auth, let user stay on splash screen
      if (authState is AuthInitial) {
        return '/splash';
      }

      // If unauthenticated, redirect to /login (unless already going to /login or /otp)
      if (authState is AuthUnauthenticated) {
        if (currentLoc == '/login' || currentLoc == '/otp') return null;
        return '/login';
      }

      // If OTP is sent, redirect to /otp
      if (authState is AuthVerificationSent) {
        return '/otp';
      }

      // If authenticated
      if (authState is AuthAuthenticated) {
        final role = authState.user.role;

        // 1. Role is none -> must select role
        if (role == 'none') {
          if (currentLoc == '/role-selection') return null;
          return '/role-selection';
        }

        // 2. Role is customer -> route to customer pages
        if (role == 'customer') {
          if (currentLoc.startsWith('/customer') || currentLoc == '/profile') return null;
          // Redirect to customer home if they were trying to access auth/provider pages
          return '/customer/home';
        }

        // 3. Role is provider -> route to provider pages
        if (role == 'provider') {
          if (currentLoc.startsWith('/provider') || currentLoc == '/profile') return null;
          // Redirect to provider dashboard
          return '/provider/dashboard';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) => const OtpScreen(),
      ),
      GoRoute(
        path: '/role-selection',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      
      // Customer Routes
      GoRoute(
        path: '/customer/home',
        builder: (context, state) => const CustomerHomeScreen(),
      ),
      GoRoute(
        path: '/customer/services/:categoryId',
        builder: (context, state) {
          final categoryId = state.pathParameters['categoryId'] ?? '1';
          final categoryName = state.uri.queryParameters['name'] ?? 'Services';
          return ServiceListingScreen(categoryId: categoryId, categoryName: categoryName);
        },
      ),
      GoRoute(
        path: '/customer/services/detail/:serviceId',
        builder: (context, state) {
          final serviceId = state.pathParameters['serviceId'] ?? '1';
          return ServiceDetailScreen(serviceId: serviceId);
        },
      ),
      GoRoute(
        path: '/customer/schedule/:serviceId',
        builder: (context, state) {
          final serviceId = state.pathParameters['serviceId'] ?? '1';
          return ScheduleServiceScreen(serviceId: serviceId);
        },
      ),
      GoRoute(
        path: '/customer/track/:bookingId',
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId'] ?? '';
          return TrackBookingScreen(bookingId: bookingId);
        },
      ),
      GoRoute(
        path: '/customer/bookings',
        builder: (context, state) => const BookingHistoryScreen(),
      ),
      
      // Provider Routes
      GoRoute(
        path: '/provider/dashboard',
        builder: (context, state) => const ProviderDashboardScreen(),
      ),
      GoRoute(
        path: '/provider/requests',
        builder: (context, state) => const BookingRequestsScreen(),
      ),
      GoRoute(
        path: '/provider/accept-reject/:bookingId',
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId'] ?? '';
          return AcceptRejectScreen(bookingId: bookingId);
        },
      ),
      
      // Common Route
      GoRoute(
        path: '/profile',
        builder: (context, state) => const UserProfileScreen(),
      ),
    ],
  );
});
