import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_backdrop.dart';

class PinAuthScreen extends StatefulWidget {
  const PinAuthScreen({super.key});

  @override
  State<PinAuthScreen> createState() => _PinAuthScreenState();
}

class _PinAuthScreenState extends State<PinAuthScreen> {
  static const _pinKey = 'guardian_parent_pin';
  String _savedPin = '';
  
  String _enteredPin = '';
  String _firstEntry = '';
  
  bool _isLoading = true;
  bool _isSettingPin = false;
  String _message = '';

  @override
  void initState() {
    super.initState();
    _checkPinState();
  }

  Future<void> _checkPinState() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString(_pinKey) ?? '';
    
    setState(() {
      _savedPin = pin;
      _isSettingPin = pin.isEmpty;
      _message = _isSettingPin ? 'Set a 4-digit PIN to protect the dashboard' : 'Enter your 4-digit PIN';
      _isLoading = false;
    });
  }
  
  void _onDigitPressed(String digit) {
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin += digit;
      });
      
      if (_enteredPin.length == 4) {
        _processPinComplete();
      }
    }
  }
  
  void _onDeletePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }
  
  Future<void> _processPinComplete() async {
    // Small delay for UX so user sees the last dot fill
    await Future.delayed(const Duration(milliseconds: 300));
    
    if (_isSettingPin) {
      if (_firstEntry.isEmpty) {
        setState(() {
          _firstEntry = _enteredPin;
          _enteredPin = '';
          _message = 'Confirm your 4-digit PIN';
        });
      } else {
        if (_firstEntry == _enteredPin) {
          // Save and proceed
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_pinKey, _enteredPin);
          if (mounted) context.go('/home');
        } else {
          // Mismatch
          setState(() {
            _firstEntry = '';
            _enteredPin = '';
            _message = 'PINs did not match. Try again.';
          });
        }
      }
    } else {
      // Authenticating
      if (_enteredPin == _savedPin) {
        if (mounted) context.go('/home');
      } else {
        setState(() {
          _enteredPin = '';
          _message = 'Incorrect PIN. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.bgDeep,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    return Scaffold(
      body: AmbientBackdrop(
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 48, color: AppColors.accent)
                  .animate().fadeIn(duration: 500.ms).scale(),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'ScamShield',
                style: AppTheme.display(context).copyWith(fontSize: 24),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
              const SizedBox(height: 8),
              Text(
                _message,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 300.ms),
              
              const SizedBox(height: 40),
              
              // PIN Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final isFilled = index < _enteredPin.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? AppColors.accent : Colors.transparent,
                      border: Border.all(
                        color: isFilled ? AppColors.accent : AppColors.border,
                        width: 2,
                      ),
                      boxShadow: isFilled
                          ? [
                              BoxShadow(
                                color: AppColors.accent.withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              )
                            ]
                          : [],
                    ),
                  );
                }),
              ).animate().fadeIn(delay: 400.ms),
              
              const SizedBox(height: 60),
              
              // Keypad
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    const SizedBox(height: 20),
                    _buildKeypadRow(['4', '5', '6']),
                    const SizedBox(height: 20),
                    _buildKeypadRow(['7', '8', '9']),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildKeypadButton('', isBlank: true),
                        _buildKeypadButton('0'),
                        _buildKeypadButton('<', isDelete: true),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildKeypadButton(d)).toList(),
    );
  }
  
  Widget _buildKeypadButton(String label, {bool isDelete = false, bool isBlank = false}) {
    if (isBlank) {
      return const SizedBox(width: 70, height: 70);
    }
    
    return GestureDetector(
      onTap: () {
        if (isDelete) {
          _onDeletePressed();
        } else {
          _onDigitPressed(label);
        }
      },
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.bgElev.withOpacity(0.5),
          border: Border.all(color: AppColors.border.withOpacity(0.5)),
        ),
        alignment: Alignment.center,
        child: isDelete 
            ? const Icon(Icons.backspace_outlined, color: AppColors.textPrimary)
            : Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w400,
                ),
              ),
      ),
    );
  }
}
