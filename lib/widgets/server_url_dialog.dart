import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../state/app_state.dart';

Future<void> showServerUrlDialog(BuildContext context, AppState app) async {
  final ctrl = TextEditingController(text: app.apiBaseUrl);
  final saved = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Server API URL'),
      content: TextField(
        controller: ctrl,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          labelText: 'Backend Base URL',
          hintText: AppConfig.defaultApiBaseUrl,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(AppConfig.defaultApiBaseUrl),
          child: const Text('Reset Default'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  if (saved != null && saved.isNotEmpty) {
    await app.setServerUrl(saved);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('API URL updated to ${app.apiBaseUrl}')),
      );
    }
  }
}
