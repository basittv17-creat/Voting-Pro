import 'package:flutter/material.dart';

import '../app_language.dart';

class VotingDetailsDialog extends StatefulWidget {
  const VotingDetailsDialog({super.key});

  @override
  State<VotingDetailsDialog> createState() => _VotingDetailsDialogState();
}

class _VotingDetailsDialogState extends State<VotingDetailsDialog> {
  static const _labels = ['Voting date', 'Voting hours', 'Voting location'];
  final _details = <String, String>{};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppLanguage.tr('Voting details')),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final label in _labels)
            TextField(
              textDirection: AppLanguage.direction,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: AppLanguage.tr(label)),
              onChanged: (value) => setState(() {
                final text = value.trim();
                if (text.isEmpty) {
                  _details.remove(label);
                } else {
                  _details[label] = text;
                }
              }),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLanguage.tr('Cancel')),
        ),
        FilledButton(
          onPressed: _details.isEmpty
              ? null
              : () => Navigator.pop(
                    context,
                    [
                      for (final label in _labels)
                        if (_details.containsKey(label))
                          '${AppLanguage.tr(label)}: ${_details[label]}',
                    ].join('\n'),
                  ),
          child: Text(AppLanguage.tr('Add')),
        ),
      ],
    );
  }
}
