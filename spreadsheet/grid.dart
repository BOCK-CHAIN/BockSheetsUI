import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sheets_new/Frontend/sheet_model.dart';

class SpreadsheetGrid extends StatefulWidget {
  final SheetModel sheet;
  final int selectedRow;
  final int selectedCol;
  final int rangeStartRow;
  final int rangeStartCol;
  final int rangeEndRow;
  final int rangeEndCol;
  final Function(int, int) onCellTap;
  final Function(int, int, String) onCellChanged;
  final Function(int, int, int, int) onRangeChanged;
  final VoidCallback onNeedMoreRows;
  final String Function(int, int) displayValue;
  final bool bold;
  final bool italic;
  final bool underline;
  final String fontFamily;
  final double fontSize;
  final double zoomLevel;
  final bool showGridlines;
  final bool wrapText;
  final double textRotation;
  final bool conditionalFormattingOn;
  final bool freezeTopRow;
  final bool freezeLeftColumn;
  final TextAlign cellAlignment;
  final Color textColor;
  final Color fillColor;
  final bool readOnly;

  const SpreadsheetGrid({
    super.key,
    required this.sheet,
    required this.selectedRow,
    required this.selectedCol,
    required this.rangeStartRow,
    required this.rangeStartCol,
    required this.rangeEndRow,
    required this.rangeEndCol,
    required this.onCellTap,
    required this.onCellChanged,
    required this.onRangeChanged,
    required this.onNeedMoreRows,
    required this.displayValue,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.fontFamily,
    required this.fontSize,
    required this.zoomLevel,
    required this.showGridlines,
    required this.wrapText,
    required this.textRotation,
    required this.conditionalFormattingOn,
    required this.freezeTopRow,
    required this.freezeLeftColumn,
    required this.cellAlignment,
    required this.textColor,
    required this.fillColor,
    this.readOnly = false,
  });

  @override
  State<SpreadsheetGrid> createState() => _SpreadsheetGridState();
}

class _SpreadsheetGridState extends State<SpreadsheetGrid> {
  final ScrollController _verticalController = ScrollController();
  bool _draggingSelection = false;

  @override
  void initState() {
    super.initState();
    _verticalController.addListener(_maybeGrowRows);
  }

  @override
  void dispose() {
    _verticalController.removeListener(_maybeGrowRows);
    _verticalController.dispose();
    super.dispose();
  }

  void _maybeGrowRows() {
    if (!_verticalController.hasClients) return;
    final position = _verticalController.position;
    if (position.pixels > position.maxScrollExtent - 320) {
      widget.onNeedMoreRows();
    }
  }

  String columnName(int c) {
    var index = c;
    var name = '';
    do {
      name = String.fromCharCode(65 + (index % 26)) + name;
      index = (index ~/ 26) - 1;
    } while (index >= 0);
    return name;
  }

  bool _inSelectedRange(int r, int c) {
    final minRow = math.min(widget.rangeStartRow, widget.rangeEndRow);
    final maxRow = math.max(widget.rangeStartRow, widget.rangeEndRow);
    final minCol = math.min(widget.rangeStartCol, widget.rangeEndCol);
    final maxCol = math.max(widget.rangeStartCol, widget.rangeEndCol);
    return r >= minRow && r <= maxRow && c >= minCol && c <= maxCol;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scale = widget.zoomLevel / 100;
    final borderColor = widget.showGridlines
        ? (isDark ? const Color(0xFF3A2F54) : const Color(0xffdadce0))
        : Colors.transparent;
    final cellWidth = 118 * scale;
    final cellHeight = 40 * scale;
    final rowHeaderWidth = 52 * scale;
    final colCount = widget.sheet.cols;

    Widget headerCell(String text, {required double width}) {
      return Container(
        width: width,
        height: cellHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1730) : const Color(0xfff8f9fa),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isDark ? const Color(0xFFBCAEE0) : const Color(0xff5f6368),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    Widget dataCell(int r, int c) {
      final selected = r == widget.selectedRow && c == widget.selectedCol;
      final inRange = _inSelectedRange(r, c);
      final rawValue = widget.sheet.get(r, c);
      final numericValue = double.tryParse(rawValue);
      final format = widget.sheet.format(r, c);
      final hasBorder = format['border'] == true;
      final bold = format['bold'] as bool? ?? widget.bold;
      final italic = format['italic'] as bool? ?? widget.italic;
      final underline = format['underline'] as bool? ?? widget.underline;
      final fontFamily = format['fontFamily'] as String? ?? widget.fontFamily;
      final fontSize =
          (format['fontSize'] as num?)?.toDouble() ?? widget.fontSize;
      final alignmentName = format['alignment'] as String?;
      final alignment = alignmentName == 'center'
          ? TextAlign.center
          : alignmentName == 'right'
              ? TextAlign.right
              : widget.cellAlignment;
      final textColor = format['textColor'] is int
          ? Color(format['textColor'] as int)
          : widget.textColor;
      final fillColor = format['fillColor'] is int
          ? Color(format['fillColor'] as int)
          : widget.fillColor;

      final baseColor = widget.conditionalFormattingOn && numericValue != null
          ? (numericValue > 0
              ? const Color(0xffe6f4ea)
              : numericValue < 0
                  ? const Color(0xffffebee)
                  : fillColor)
          : fillColor;
      final cellColor = selected
          ? (isDark ? const Color(0xFF32274A) : const Color(0xffe8f0fe))
          : inRange
              ? (isDark ? const Color(0xFF261E38) : const Color(0xffedf4ff))
              : baseColor;

      final style = TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        decoration: underline ? TextDecoration.underline : TextDecoration.none,
        fontFamily: fontFamily,
        fontSize: fontSize.clamp(10, 30).toDouble(),
        color: textColor,
      );

      Widget readOnlyContent() {
        if (rawValue.startsWith('[IMAGE] ')) {
          final url = rawValue.replaceFirst('[IMAGE] ', '').trim();
          return Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_not_supported, size: 16, color: textColor),
                const SizedBox(width: 4),
                Flexible(
                    child: Text('Image',
                        style: style, overflow: TextOverflow.ellipsis)),
              ],
            ),
          );
        }
        if (rawValue.startsWith('[DRAWING] ')) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.draw, size: 16, color: textColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  rawValue.replaceFirst('[DRAWING] ', ''),
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        }
        if (rawValue.startsWith('[DROPDOWN] ')) {
          final options = rawValue.replaceFirst('[DROPDOWN] ', '').split(' | ');
          return DropdownButton<String>(
            value: options.isEmpty ? null : options.first,
            isExpanded: true,
            underline: const SizedBox(),
            items: options
                .map((option) => DropdownMenuItem(
                    value: option, child: Text(option, style: style)))
                .toList(),
            onChanged: widget.readOnly
                ? null
                : (value) {
                    if (value == null) return;
                    final reordered = [
                      value,
                      ...options.where((option) => option != value),
                    ];
                    widget.onCellChanged(
                        r, c, '[DROPDOWN] ${reordered.join(' | ')}');
                  },
          );
        }
        if (rawValue == 'TRUE' || rawValue == 'FALSE') {
          return Checkbox(
            value: rawValue == 'TRUE',
            onChanged: widget.readOnly
                ? null
                : (value) => widget.onCellChanged(
                    r, c, value == true ? 'TRUE' : 'FALSE'),
          );
        }
        return Transform.rotate(
          angle: widget.textRotation * math.pi / 180,
          child: Text(
            widget.displayValue(r, c),
            textAlign: alignment,
            softWrap: widget.wrapText,
            maxLines: widget.wrapText ? null : 1,
            overflow:
                widget.wrapText ? TextOverflow.visible : TextOverflow.ellipsis,
            style: style,
          ),
        );
      }

      return MouseRegion(
        onEnter: (_) {
          if (_draggingSelection) {
            widget.onRangeChanged(
                widget.rangeStartRow, widget.rangeStartCol, r, c);
          }
        },
        child: GestureDetector(
          onTap: () {
            widget.onCellTap(r, c);
            widget.onRangeChanged(r, c, r, c);
          },
          onPanStart: (_) {
            _draggingSelection = true;
            widget.onCellTap(r, c);
            widget.onRangeChanged(r, c, r, c);
          },
          onPanUpdate: (_) => widget.onRangeChanged(
              widget.rangeStartRow, widget.rangeStartCol, r, c),
          onPanEnd: (_) => _draggingSelection = false,
          onPanCancel: () => _draggingSelection = false,
          child: Container(
            width: cellWidth,
            height: cellHeight,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cellColor,
              border: Border.all(
                color: selected
                    ? (isDark
                        ? const Color(0xFFD8C2FF)
                        : const Color(0xff1a73e8))
                    : hasBorder
                        ? (isDark ? const Color(0xFFF4EEFF) : Colors.black87)
                        : borderColor,
                width: selected ? 2.0 : (hasBorder ? 1.5 : 1.0),
              ),
            ),
            child: selected && !widget.readOnly
                ? _EditableCell(
                    value: rawValue,
                    style: style,
                    textAlign: alignment,
                    onCommitted: (value) => widget.onCellChanged(r, c, value),
                  )
                : readOnlyContent(),
          ),
        ),
      );
    }

    Widget row(int r) {
      return Row(
        children: [
          headerCell('${r + 1}', width: rowHeaderWidth),
          for (int c = 0; c < colCount; c++) dataCell(r, c),
        ],
      );
    }

    final header = Row(
      children: [
        headerCell('', width: rowHeaderWidth),
        for (int c = 0; c < colCount; c++)
          headerCell(columnName(c), width: cellWidth),
      ],
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: rowHeaderWidth + (colCount * cellWidth),
        child: Column(
          children: [
            header,
            Expanded(
              child: ListView.builder(
                controller: _verticalController,
                itemCount: widget.sheet.rows,
                itemBuilder: (context, index) => row(index),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableCell extends StatefulWidget {
  final String value;
  final TextStyle style;
  final TextAlign textAlign;
  final ValueChanged<String> onCommitted;

  const _EditableCell({
    required this.value,
    required this.style,
    required this.textAlign,
    required this.onCommitted,
  });

  @override
  State<_EditableCell> createState() => _EditableCellState();
}

class _EditableCellState extends State<_EditableCell> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  String _lastCommitted = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
    _lastCommitted = widget.value;
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _commit();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _EditableCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
      _lastCommitted = widget.value;
    }
  }

  @override
  void dispose() {
    _commit();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    final value = _controller.text;
    if (value == _lastCommitted) return;
    _lastCommitted = value;
    widget.onCommitted(value);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: true,
      style: widget.style,
      textAlign: widget.textAlign,
      decoration: const InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
      onSubmitted: (_) => _commit(),
      onTapOutside: (_) => _focusNode.unfocus(),
    );
  }
}
