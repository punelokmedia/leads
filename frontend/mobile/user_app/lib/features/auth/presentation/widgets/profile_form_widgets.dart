// features/auth/presentation/widgets/profile_form_widgets.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:user_app/core/theme/app_text_styles.dart';

class CustomProfileTextField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final Color? floatingLabelColor;

  const CustomProfileTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.floatingLabelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── External Label ──
        Padding(
          padding: EdgeInsets.only(left: 12.w, bottom: 6.h),
          child: Text(
            label,
            style: AppTextStyles.poppins(
              fontSize: 16.sp,
              color:
                  floatingLabelColor ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
              height: 20 / 16,
              letterSpacing: 0.01,
            ),
          ),
        ),
        // ── Input Box ──
        _buildContainer(
          context,
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            style: AppTextStyles.poppins(
              fontSize: 16.sp,
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant, // Darker text for input value
              fontWeight: FontWeight.w500,
            ),
            decoration: _buildInputDecoration(context, hintText),
          ),
        ),
      ],
    );
  }
}

class CustomProfileDropdown extends StatelessWidget {
  final String label;
  final String hintText;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const CustomProfileDropdown({
    super.key,
    required this.label,
    required this.hintText,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── External Label ──
        Padding(
          padding: EdgeInsets.only(left: 12.w, bottom: 6.h),
          child: Text(
            label,
            style: AppTextStyles.poppins(
              fontSize: 14.sp,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // ── Input Box ──
        _buildContainer(
          context,
          child: DropdownButtonFormField<String>(
            key: ValueKey('${value ?? ''}-${items.join('|')}'),
            initialValue: (value != null && items.contains(value))
                ? value
                : null,
            isExpanded: true,
            dropdownColor: Theme.of(context).colorScheme.surface,
            icon: Icon(
              Icons.keyboard_arrow_down,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              size: 24.r,
            ),
            style: AppTextStyles.poppins(
              fontSize: 16.sp,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
            decoration: _buildInputDecoration(context, hintText),
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(
                  item,
                  style: AppTextStyles.poppins(
                    fontSize: 15.sp,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

// ── Shared UI Helpers ──
Widget _buildContainer(BuildContext context, {required Widget child}) {
  return Container(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20.r),
      border: Border.all(
        color: Theme.of(context).colorScheme.outlineVariant,
        width: 1,
      ), // Distinct light grey border
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(
            0,
            0,
            0,
            0.25,
          ), // Very soft, smooth shadow from design
          blurRadius: 4,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

InputDecoration _buildInputDecoration(BuildContext context, String hint) {
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.transparent,
    enabledBorder: InputBorder.none,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20.r),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
    ),
    hintStyle: AppTextStyles.poppins(
      fontSize: 15.sp,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w400,
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
    border: InputBorder
        .none, // Hide default border since we use the Container's border
  );
}
