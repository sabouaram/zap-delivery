import 'package:flutter/material.dart';
import '../utils/colors.dart';

class ExpandableDescription extends StatelessWidget {
  final String text;
  final int maxChars;
  final TextStyle? style;

  const ExpandableDescription({
    Key? key,
    required this.text,
    this.maxChars = 200,
    this.style,
  }) : super(key: key);

  bool get _isLong => text.length > maxChars;

  String get _truncatedText =>
      _isLong ? '${text.substring(0, maxChars)}…' : text;

  void _showFullDescription(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: SizedBox(
                  width: 40,
                  height: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Description',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                text,
                style:
                    style ??
                    const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          _truncatedText,
          style:
              style ??
              const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        if (_isLong)
          GestureDetector(
            onTap: () => _showFullDescription(context),
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Show more',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
