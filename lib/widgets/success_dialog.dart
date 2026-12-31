import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SuccessDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onConfirm;

  const SuccessDialog({
    super.key,
    this.title = "Success!",
    required this.message,
    this.onConfirm,
  });

  static void show(BuildContext context,
      {String title = "Success!",
      required String message,
      VoidCallback? onConfirm}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SuccessDialog(
        title: title,
        message: message,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.of(context).surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.of(context).radius),
          border:
              Border.all(color: AppTheme.of(context).primaryColor.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.of(context).primaryColor.withValues(alpha: 0.1),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
              ),
              child: Icon(
                Icons.check_circle_outline,
                color: AppTheme.of(context).primaryColor,
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: AppTheme.display(context, fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.of(context).textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTheme.body(context, fontSize: 16,
                color: AppTheme.of(context).textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (onConfirm != null) onConfirm!();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.of(context).primaryColor,
                  foregroundColor: AppTheme.of(context).primaryForeground,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.of(context).buttonRadius),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  "CONTINUE",
                  style: AppTheme.display(context, fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,color:AppTheme.of(context).primaryForeground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
