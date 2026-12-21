import 'package:flutter/material.dart';
import 'touch_interaction.dart';

class PumpIngredientOption {
  const PumpIngredientOption({
    required this.id,
    required this.name,
    this.enabled = true,
    this.subtitle,
  });

  final String? id;
  final String name;
  final bool enabled;
  final String? subtitle;
}

// A null ID clears the assignment; a null dialog result means cancellation.
class PumpIngredientSelection {
  const PumpIngredientSelection(this.id);
  final String? id;
}

Future<PumpIngredientSelection?> choosePumpIngredient({
  required BuildContext context,
  required List<PumpIngredientOption> options,
  required String? selectedId,
  required String Function(String) translate,
  String? title,
}) => showDialog<PumpIngredientSelection>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _PumpIngredientDialog(
    options: options,
    selectedId: selectedId,
    translate: translate,
    title: title,
  ),
);

class _PumpIngredientDialog extends StatefulWidget {
  const _PumpIngredientDialog({
    required this.options,
    required this.selectedId,
    required this.translate,
    this.title,
  });

  final List<PumpIngredientOption> options;
  final String? selectedId;
  final String Function(String) translate;
  final String? title;

  @override
  State<_PumpIngredientDialog> createState() => _PumpIngredientDialogState();
}

class _PumpIngredientDialogState extends State<_PumpIngredientDialog> {
  final _scroll = ScrollController();
  String _query = '';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.options
        .where((option) => option.name.toLowerCase().contains(_query))
        .toList();
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 560,
        height: 560,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title ?? widget.translate('Zutat'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('pump-ingredient-search'),
                decoration: InputDecoration(
                  labelText: widget.translate('Suchen'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() => _query = value.trim().toLowerCase());
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: visible.isEmpty
                    ? Center(child: Text(widget.translate('Keine Ergebnisse')))
                    : Scrollbar(
                        controller: _scroll,
                        thumbVisibility: true,
                        child: ListView.builder(
                          key: const ValueKey('pump-ingredient-list'),
                          controller: _scroll,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: visible.length,
                          itemBuilder: (_, index) {
                            final option = visible[index];
                            return DeliberateTap(
                              onTap: option.enabled
                                  ? () => Navigator.pop(
                                      context,
                                      PumpIngredientSelection(option.id),
                                    )
                                  : null,
                              child: ListTile(
                                key: ValueKey(
                                  'pump-ingredient-option-${option.id}',
                                ),
                                title: Text(option.name),
                                subtitle: option.subtitle == null
                                    ? null
                                    : Text(option.subtitle!),
                                selected: option.id == widget.selectedId,
                                enabled: option.enabled,
                                trailing: option.id == widget.selectedId
                                    ? const Icon(Icons.check)
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
              ),
              const Divider(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(widget.translate('Abbrechen')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
