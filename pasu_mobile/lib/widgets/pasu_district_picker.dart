import 'package:material_ui/material_ui.dart';

import '../config/sri_lanka_constants.dart';
import '../theme/pasu_spacing.dart';
import 'pasu_overlays.dart';

/// Material 3 searchable picker field that opens an animated modal bottom sheet.
class PasuSearchablePickerField extends StatelessWidget {
  const PasuSearchablePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.hintText = 'Tap to select',
    this.prefixIcon = Icons.location_on_outlined,
    this.validator,
    this.enabled = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelected;
  final String hintText;
  final IconData prefixIcon;
  final String? Function(String?)? validator;
  final bool enabled;

  factory PasuSearchablePickerField.district({
    Key? key,
    required String value,
    required ValueChanged<String> onSelected,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return PasuSearchablePickerField(
      key: key,
      label: 'District',
      value: value,
      options: SriLankaConstants.districts,
      hintText: 'Select Sri Lankan district',
      prefixIcon: Icons.map_outlined,
      onSelected: onSelected,
      validator: validator,
      enabled: enabled,
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final chosen = await showPasuBottomSheet<String>(
      context: context,
      builder: (context) => _SearchablePickerSheet(
        title: 'Select $label',
        options: options,
        selectedValue: value,
      ),
    );
    if (chosen != null) {
      onSelected(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: value,
      validator: (_) => validator?.call(value),
      builder: (fieldState) {
        final scheme = Theme.of(context).colorScheme;
        return InkWell(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          onTap: enabled ? () => _openSheet(context) : null,
          child: InputDecorator(
            isEmpty: value.isEmpty,
            decoration: InputDecoration(
              labelText: label,
              hintText: hintText,
              errorText: fieldState.errorText,
              prefixIcon: Icon(prefixIcon, size: 20),
              suffixIcon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ),
            child: Text(
              value.isEmpty ? hintText : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: value.isEmpty
                    ? scheme.onSurfaceVariant
                    : scheme.onSurface,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchablePickerSheet extends StatefulWidget {
  const _SearchablePickerSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
  });

  final String title;
  final List<String> options;
  final String selectedValue;

  @override
  State<_SearchablePickerSheet> createState() => _SearchablePickerSheetState();
}

class _SearchablePickerSheetState extends State<_SearchablePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = widget.options
        .where((opt) => opt.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: PasuSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: PasuSpacing.sm),
              TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  hintText: 'Search...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: PasuSpacing.sm),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No matching options',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, index) {
                          final option = filtered[index];
                          final selected = option == widget.selectedValue;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                PasuSpacing.radiusMd,
                              ),
                            ),
                            selected: selected,
                            selectedTileColor: scheme.primaryContainer
                                .withValues(alpha: 0.55),
                            title: Text(
                              option,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                            ),
                            trailing: selected
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: scheme.primary,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(option),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
