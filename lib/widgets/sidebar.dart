import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/category.dart' as cat;
import '../services/category_service.dart';
import 'category_modal.dart';

const _uncategorizedId = '__none__';
const _holidaysId = '__holidays__';

class CalendarSidebar extends StatelessWidget {
  final AppUser user;
  final List<cat.Category> categories;
  final Set<String> hiddenCategoryIds;
  final void Function(String) onToggleCategory;
  final CategoryService categoryService;
  final bool isOpen;
  final VoidCallback onClose;

  const CalendarSidebar({
    super.key,
    required this.user,
    required this.categories,
    required this.hiddenCategoryIds,
    required this.onToggleCategory,
    required this.categoryService,
    required this.isOpen,
    required this.onClose,
  });

  Color _parseColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  void _openCategoryModal(BuildContext context, {cat.Category? category}) {
    showDialog(
      context: context,
      builder: (_) => CategoryModal(
        category: category,
        onSave: (name, color) => categoryService.addCategory(user.uid, name, color),
        onUpdate: category != null
            ? (changes) => categoryService.updateCategory(user.uid, category.id, changes)
            : null,
        onDelete: category != null
            ? () => categoryService.deleteCategory(user.uid, category.id)
            : null,
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.primary,
          ),
          alignment: Alignment.center,
          child: Text(
            (user.displayName.isNotEmpty ? user.displayName : user.email)[0].toUpperCase(),
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        if (user.displayName.isNotEmpty)
          Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        Text(user.email, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const SizedBox(height: 24),

        Row(
          children: [
            Text('CATEGORIES',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.add, size: 20),
              onPressed: () => _openCategoryModal(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 4),

        _CategoryRow(
          color: const Color(0xFF3880FF),
          name: 'Uncategorized',
          hidden: hiddenCategoryIds.contains(_uncategorizedId),
          onToggle: () => onToggleCategory(_uncategorizedId),
        ),

        _CategoryRow(
          color: const Color(0xFF2E7D32),
          name: 'US Holidays',
          hidden: hiddenCategoryIds.contains(_holidaysId),
          onToggle: () => onToggleCategory(_holidaysId),
        ),

        ...categories.map((c) => _CategoryRow(
              color: _parseColor(c.color),
              name: c.name,
              hidden: hiddenCategoryIds.contains(c.id),
              onToggle: () => onToggleCategory(c.id),
              onEdit: () => _openCategoryModal(context, category: c),
            )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 768;

    if (isWide) {
      return Container(
        width: 260,
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: Colors.grey.shade300)),
        ),
        padding: const EdgeInsets.all(16),
        child: _buildContent(context),
      );
    }

    return Stack(
      children: [
        if (isOpen)
          GestureDetector(
            onTap: onClose,
            child: Container(color: Colors.black38),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 250),
          left: isOpen ? 0 : -260,
          top: 0,
          bottom: 0,
          width: 260,
          child: Material(
            elevation: 8,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: _buildContent(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final Color color;
  final String name;
  final bool hidden;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;

  const _CategoryRow({
    required this.color,
    required this.name,
    required this.hidden,
    required this.onToggle,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  decoration: hidden ? TextDecoration.lineThrough : null,
                  color: hidden ? Colors.grey : null,
                ),
              ),
            ),
            if (onEdit != null)
              IconButton(
                icon: Icon(Icons.edit, size: 16, color: Colors.grey.shade500),
                onPressed: onEdit,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            const SizedBox(width: 4),
            Icon(hidden ? Icons.visibility_off : Icons.visibility,
                size: 16, color: Colors.grey.shade500),
          ],
        ),
      ),
    );
  }
}
