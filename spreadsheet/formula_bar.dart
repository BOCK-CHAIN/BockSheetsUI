import 'package:flutter/material.dart';
import 'package:sheets_new/Frontend/sheet_model.dart';
import '../responsive_helper.dart';

class FormulaBar extends StatefulWidget {
  final SheetModel sheet;
  final int selectedRow;
  final int selectedCol;
  final ValueChanged<String> onSubmit;

  const FormulaBar({
    super.key,
    required this.sheet,
    required this.selectedRow,
    required this.selectedCol,
    required this.onSubmit,
  });

  @override
  State<FormulaBar> createState() => _FormulaBarState();
}

class _FormulaBarState extends State<FormulaBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.sheet.get(widget.selectedRow, widget.selectedCol),
    );
  }

  @override
  void didUpdateWidget(FormulaBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRow != widget.selectedRow ||
        oldWidget.selectedCol != widget.selectedCol ||
        oldWidget.sheet != widget.sheet) {
      _controller.text =
          widget.sheet.get(widget.selectedRow, widget.selectedCol);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F1B2A) : Colors.white;
    final border = isDark ? const Color(0xFF3D3158) : const Color(0xffe0e0e0);
    final label = isDark ? const Color(0xFFBDA8E5) : const Color(0xff5f6368);
    final text = isDark ? const Color(0xFFF4EEFF) : const Color(0xff202124);

    String cellName =
        "${String.fromCharCode(65 + widget.selectedCol)}${widget.selectedRow + 1}";

    final isCompact = ResponsiveHelper.isCompactLayout(context);
    final cellNameWidth = isCompact ? 50 : 60;
    final fxWidth = isCompact ? 32 : 40;

    return Container(
      height: ResponsiveHelper.getFormulaBarHeight(context),
      color: bg,
      child: Row(
        children: [
          Container(
            width: cellNameWidth.toDouble(),
            alignment: Alignment.center,
            child: Text(
              cellName,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: label,
                fontSize: isCompact ? 12 : 13,
              ),
            ),
          ),
          VerticalDivider(width: 1, color: border, thickness: 1),
          Container(
            width: fxWidth.toDouble(),
            alignment: Alignment.center,
            child: Text(
              "fx",
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontStyle: FontStyle.italic,
                fontSize: isCompact ? 12 : 14,
                color: label,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextField(
                controller: _controller,
                style: TextStyle(fontSize: isCompact ? 12 : 13, color: text),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: "Enter value or formula",
                  hintStyle: TextStyle(color: isDark ? const Color(0xFF8F81AE) : const Color(0xff9aa0a6)),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: widget.onSubmit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
