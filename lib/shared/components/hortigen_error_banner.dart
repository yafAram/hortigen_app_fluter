import 'package:material_ui/material_ui.dart';
import '../../app/theme/app_theme.dart';

class HortigenMessageBanner extends StatelessWidget {
  const HortigenMessageBanner({
    super.key,
    required this.message,
    this.requestId,
    this.isError = true,
  });

  final String message;
  final String? requestId;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final borderColor = isError ? AppColors.error : AppColors.success;
    final bgColor =
        isError ? AppColors.errorSurface : const Color(0xFFF0FDF4);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: borderColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: borderColor,
                  ),
                ),
                if (requestId != null && requestId!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    'ID de seguimiento: $requestId',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}