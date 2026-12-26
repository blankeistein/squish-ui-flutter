import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';

/// Cut, copy, paste and so on, as a small card.
class TextMenu extends StatelessWidget {
  /// Creates a menu for [editable].
  const TextMenu(this.editable, this.theme, {super.key});

  /// Where the text is.
  final EditableTextState editable;

  /// The look. The menu itself is not below a theme.
  final SquishThemeData theme;

  @override
  Widget build(BuildContext context) {
    // On newer iPhones the menu of the phone itself, which can paste without
    // asking first.
    if (SystemContextMenu.isSupported(context)) {
      return SystemContextMenu.editableText(editableTextState: editable);
    }
    final words = WidgetsLocalizations.of(context);
    final colors = theme.colors;
    final buttons = [
      for (final item in editable.contextMenuButtonItems)
        if (item.label ??
                switch (item.type) {
                  ContextMenuButtonType.cut => words.cutButtonLabel,
                  ContextMenuButtonType.copy => words.copyButtonLabel,
                  ContextMenuButtonType.paste => words.pasteButtonLabel,
                  ContextMenuButtonType.selectAll => words.selectAllButtonLabel,
                  ContextMenuButtonType.lookUp => words.lookUpButtonLabel,
                  ContextMenuButtonType.searchWeb => words.searchWebButtonLabel,
                  ContextMenuButtonType.share => words.shareButtonLabel,
                  _ => null,
                }
            case final label?)
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: item.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Text(
                  label,
                  style: theme.text(
                    size: 14,
                    lineHeight: 20,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    final anchors = editable.contextMenuAnchors;
    final top = MediaQuery.paddingOf(context).top + 8;
    final height = 48 + theme.smallDepth;
    // The handles hang below the text.
    final above = anchors.primaryAnchor - Offset(8, top + 8);
    final below =
        (anchors.secondaryAnchor ?? anchors.primaryAnchor) -
        Offset(8, top - 26);

    return Padding(
      padding: EdgeInsets.fromLTRB(8, top, 8, 8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: above,
          anchorBelow: below,
          fitsAbove: above.dy >= height,
        ),
        child: SquishSurface(
          color: colors.card,
          edgeColor: colors.border,
          borderColor: colors.border,
          radius: theme.radius * 0.8,
          depth: theme.smallDepth,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: buttons),
          ),
        ),
      ),
    );
  }
}
