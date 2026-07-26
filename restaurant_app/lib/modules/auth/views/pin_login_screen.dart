import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/extensions/context_extensions.dart';
import '../viewmodel/auth_viewmodel.dart';

/// PIN-based quick login screen.
class PinLoginScreen extends ConsumerStatefulWidget {
  const PinLoginScreen({super.key});

  @override
  ConsumerState<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends ConsumerState<PinLoginScreen> {
  final List<String> _pin = [];
  bool _hasError = false;
  int _attempts = 0;

  void _onKeyPress(String digit) {
    if (_pin.length >= AppConfig.pinLength) return;

    setState(() {
      _pin.add(digit);
      _hasError = false;
    });

    // Auto-submit when PIN is complete
    if (_pin.length == AppConfig.pinLength) {
      _verifyPin();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin.removeLast();
      _hasError = false;
    });
  }

  void _clearPin() {
    setState(() {
      _pin.clear();
      _hasError = false;
    });
  }

  Future<void> _verifyPin() async {
    final pinString = _pin.join();

    await ref.read(authViewModelProvider.notifier).signInWithPin(pinString);

    final authState = ref.read(authViewModelProvider);
    if (!authState.isAuthenticated) {
      setState(() {
        _hasError = true;
        _attempts++;
        _pin.clear();
      });

      if (_attempts >= AppConfig.maxPinAttempts) {
        if (mounted) {
          context.showErrorSnackBar(
            'Too many failed attempts. Please sign in with email.',
          );
        }
      }

      // Haptic feedback for error
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PIN Login'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // PIN indicator dots
                Icon(
                  Icons.lock_outlined,
                  size: 48,
                  color: context.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'Enter your PIN',
                  style: context.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (_hasError)
                  Text(
                    'Incorrect PIN. Try again.',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 32),

                // PIN dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    AppConfig.pinLength,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < _pin.length
                            ? (_hasError
                                ? context.colorScheme.error
                                : context.colorScheme.primary)
                            : Colors.transparent,
                        border: Border.all(
                          color: _hasError
                              ? context.colorScheme.error
                              : context.colorScheme.outline,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),

                // Number pad
                if (authState.isLoading)
                  const CircularProgressIndicator()
                else
                  _buildNumberPad(),

                const SizedBox(height: 24),

                // Switch to email login
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Sign in with email instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberPad() {
    return Column(
      children: [
        _buildRow(['1', '2', '3']),
        const SizedBox(height: 12),
        _buildRow(['4', '5', '6']),
        const SizedBox(height: 12),
        _buildRow(['7', '8', '9']),
        const SizedBox(height: 12),
        _buildRow(['C', '0', '⌫']),
      ],
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((key) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: _buildKey(key),
        );
      }).toList(),
    );
  }

  Widget _buildKey(String key) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            if (key == '⌫') {
              _onBackspace();
            } else if (key == 'C') {
              _clearPin();
            } else {
              _onKeyPress(key);
            }
          },
          borderRadius: BorderRadius.circular(36),
          child: Center(
            child: key == '⌫'
                ? const Icon(Icons.backspace_outlined, size: 24)
                : Text(
                    key,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
