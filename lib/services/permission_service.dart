import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<void> requestCriticalAlarmPermissions(BuildContext context) async {
    if (!Platform.isAndroid) return;

    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
    if (exactAlarmStatus.isDenied || exactAlarmStatus.isRestricted) {
      if (context.mounted) {
        final shouldOpen = await _showPermissionDialog(
          context,
          title: 'PERMISSÃO DE ALARME EXATO',
          description:
              'Para despertar no segundo exato sem atrasos do Android, ative a permissão de "Alarmes e lembretes".',
        );
        if (shouldOpen) {
          await Permission.scheduleExactAlarm.request();
        }
      }
    }

    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  static Future<bool> _showPermissionDialog(
    BuildContext context, {
    required String title,
    required String description,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF070A0F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF00F0FF), width: 1),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            letterSpacing: 2,
            color: Color(0xFF00F0FF),
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          description,
          style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'DEPOIS',
              style: TextStyle(color: Colors.white38, letterSpacing: 1.5),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00F0FF),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'ATIVAR',
              style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.5),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
