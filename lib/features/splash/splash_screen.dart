import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../auth/providers/auth_providers.dart';

/// Startup splash screen: shows logo for 2 seconds then navigates to dashboard or login.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Color _splashBackground = Color(0xFFF9FAFB);
  static const _minSplashDuration = Duration(milliseconds: 1500);

  bool _minTimeElapsed = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(_minSplashDuration, () {
      if (!mounted) return;
      setState(() => _minTimeElapsed = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _navigateWhenReady();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ref.watch(currentAuthUserProvider);
    _navigateWhenReady();
  }

  void _navigateWhenReady() {
    if (_hasNavigated || !mounted || !_minTimeElapsed) return;
    final user = ref.read(currentAuthUserProvider);
    _hasNavigated = true;
    context.go(user != null ? AppRoutes.dashboard : AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: _splashBackground,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                AppConstants.logoAsset,
                width: 140,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.work_rounded,
                  size: 100,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'FieldOps',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
