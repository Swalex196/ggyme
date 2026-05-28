import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color? color;
  final bool isFullWidth;
  final bool isWhiteCapsule; // Premium pill button (White fill, Black text)

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.color,
    this.isFullWidth = true,
    this.isWhiteCapsule = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color buttonColor = isWhiteCapsule 
        ? Colors.white 
        : (color ?? AppColors.primary);
        
    final Color textColor = isWhiteCapsule 
        ? Colors.black 
        : Colors.white;

    return SizedBox(
      width: isFullWidth ? double.infinity : null,
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: textColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30), // Premium pill/capsule style
            side: isWhiteCapsule 
                ? BorderSide.none 
                : BorderSide(color: Colors.white.withValues(alpha: 0.05)),
          ),
          elevation: isWhiteCapsule ? 4 : 0,
          shadowColor: Colors.black.withValues(alpha: 0.4),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: AppTextStyles.heading2.copyWith(
            color: textColor, 
            fontSize: 16, 
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}