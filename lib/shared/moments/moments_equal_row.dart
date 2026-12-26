import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:golden_moments/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Children side by side, equally wide and all as tall as the tallest.
///
/// Like a stretched `Row` in an `IntrinsicHeight`, but it lays the children
/// out instead of asking for intrinsic sizes, which the carer texts (they
/// measure their room) cannot give. [columns] keeps the width of a full row
/// when there are fewer children.
class MomentsEqualRow extends MultiChildRenderObjectWidget {
  const new({
    required super.children,
    required this.columns,
    required this.spacing,
    super.key,
  });

  final int columns;
  final double spacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualRow(columns, spacing, Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    // The render object is private to this file.
    // ignore: library_private_types_in_public_api
    _RenderEqualRow renderObject,
  ) => renderObject.update(columns, spacing, Directionality.of(context));
}

class _Slot extends ContainerBoxParentData<RenderBox>;

class _RenderEqualRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  new(this._columns, this._spacing, this._direction);

  int _columns;
  double _spacing;
  TextDirection _direction;

  void update(int columns, double spacing, TextDirection direction) {
    if (columns == _columns && spacing == _spacing && direction == _direction) {
      return;
    }
    _columns = columns;
    _spacing = spacing;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  double _childWidth(double width) =>
      (width - (_columns - 1) * _spacing) / _columns;

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final childWidth = _childWidth(width);
    final children = getChildrenAsList();
    var height = 0.0;
    for (final child in children) {
      child.layout(
        BoxConstraints.tightFor(width: childWidth),
        parentUsesSize: true,
      );
      height = math.max(height, child.size.height);
    }
    for (final (i, child) in children.indexed) {
      child.layout(
        BoxConstraints.tightFor(width: childWidth, height: height),
        parentUsesSize: true,
      );
      final start = i * (childWidth + _spacing);
      (child.parentData! as _Slot).offset = Offset(
        _direction == TextDirection.ltr ? start : width - start - childWidth,
        0,
      );
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Two cards to a row, three on a wide page and one at large text. The cards
/// of a row are equally tall.
class MomentsCardGrid extends StatelessWidget {
  const new(this.cards, {super.key});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
        gmMCarerStackedScale;
    return LayoutBuilder(
      builder: (context, box) {
        final perRow = large
            ? 1
            : box.maxWidth >= gmMCarerThreeCardWidth
            ? 3
            : 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gmMTileGap,
          children: [
            for (var first = 0; first < cards.length; first += perRow)
              if (perRow == 1)
                cards[first]
              else
                MomentsEqualRow(
                  columns: perRow,
                  spacing: gmMTileGap,
                  children: cards.skip(first).take(perRow).toList(),
                ),
          ],
        );
      },
    );
  }
}
