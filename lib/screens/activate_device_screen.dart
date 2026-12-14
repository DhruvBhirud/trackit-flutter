import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'auth_screens.dart';

class ActivateDeviceScreen extends StatefulWidget {
  final String? initialCode;

  const ActivateDeviceScreen({super.key, this.initialCode});

  @override
  State<ActivateDeviceScreen> createState() => _ActivateDeviceScreenState();
}

class _ActivateDeviceScreenState extends State<ActivateDeviceScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _submitting = false;
  String? _message;
  bool? _success;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null) {
      _codeController.text = widget.initialCode!;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool approved}) async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _message = 'Enter the device activation code.';
        _success = false;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await AppStateScope.of(context).api.activateDevice(
            userCode: code,
            approved: approved,
          );
      if (mounted) {
        setState(() {
          _message = approved
              ? 'Device authorized! You can return to your app.'
              : 'Device authorization denied.';
          _success = approved;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = ApiException.readable(e);
          _success = false;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Activate Device')),
      body: !app.isLoggedIn
          ? Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text('Sign In to Activate Device'),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Enter the code shown on your TV or media client:',
                    style: TextStyle(fontSize: 14, color: context.palette.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                    ),
                    decoration: const InputDecoration(hintText: 'ABCD-1234'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: _success == true
                            ? context.palette.emeraldAccent
                            : context.palette.roseAccent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _submitting ? null : () => _submit(approved: true),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.emerald),
                          child: const Text('Authorize Device'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _submitting ? null : () => _submit(approved: false),
                          child: const Text('Deny'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
