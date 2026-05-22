import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/documents_api.dart';
import '../../api/api_config.dart';
import '../../api/auth_api.dart';
import '../../api/token_store.dart';
import 'package:sheets_new/Frontend/sheet_model.dart';
import '../responsive_helper.dart';
import '../menu_bar.dart';
import '../menu_models.dart';
import '../open_external_link.dart';

import 'grid.dart';
import 'toolbar.dart';
import 'formula_bar.dart';
import 'sheets_tab.dart';

class SpreadsheetEditor extends StatefulWidget {
  final SheetModel? initialData;
  final String? documentId;
  final String? initialTitle;

  const SpreadsheetEditor({
    super.key,
    this.initialData,
    this.documentId,
    this.initialTitle,
  });

  @override
  State<SpreadsheetEditor> createState() => _SpreadsheetEditorState();
}

class _SpreadsheetEditorState extends State<SpreadsheetEditor> {
  WorkbookModel? workbook;
  String? _backendDocumentId;
  String? _shareToken;
  String _documentTitle = 'Untitled Spreadsheet';
  bool _starred = false;
  String saveStatus = "All changes saved";
  Timer? _autosaveTimer;
  bool _isSaving = false;
  DateTime? lastEdited;
  int activeSheet = 0;

  SheetModel? get sheet => workbook?.sheets[activeSheet];
  List<String> get sheets => workbook?.names ?? ['Sheet1'];

  late List<MenuSection> menuSections;

  int selectedRow = 0;
  int selectedCol = 0;
  int rangeStartRow = 0;
  int rangeStartCol = 0;
  int rangeEndRow = 0;
  int rangeEndCol = 0;
  double zoomLevel = 100;

  String fontFamily = "Arial";
  double fontSize = 14;

  bool bold = false;
  bool italic = false;
  bool underline = false;

  TextAlign cellAlignment = TextAlign.left;
  Color textColor = Colors.black;
  Color fillColor = Colors.white;
  bool _userPickedTextColor = false;
  bool _userPickedFillColor = false;
  bool paintActive = false;
  bool wrapText = false;
  double textRotation = 0;
  String numberFormat = 'Plain';
  bool conditionalFormattingOn = false;

  bool showGridlines = true;
  bool showBorders = true;
  bool showFormulaBar = true;
  bool isFullScreen = false;
  bool freezeTopRow = false;
  bool freezeLeftColumn = false;
  final List<Map<String, String>> _undoStack = <Map<String, String>>[];
  final List<Map<String, String>> _redoStack = <Map<String, String>>[];
  static const int _historyLimit = 75;

  @override
  void initState() {
    super.initState();
    _documentTitle = widget.initialTitle ?? 'Untitled Spreadsheet';
    _backendDocumentId = widget.documentId;
    loadSheet();

    /// GOOGLE SHEETS STYLE MENUS
    menuSections = [
      /// FILE
      MenuSection("File", [
        MenuItemModel("New", icon: Icons.insert_drive_file, action: newSheet),
        MenuItemModel("Open", icon: Icons.folder_open, action: openSheet),
        MenuItemModel("Save", icon: Icons.save, action: saveSheet),
        MenuItemModel("Rename",
            icon: Icons.drive_file_rename_outline, action: renameSheet),
        MenuItemModel("Share", icon: Icons.share, action: shareSheet),
        MenuItemModel("Download PDF",
            icon: Icons.picture_as_pdf, action: downloadSheet),
        MenuItemModel("Download Excel",
            icon: Icons.table_view, action: downloadExcel),
        MenuItemModel("Log out", icon: Icons.logout, action: logout),
      ]),

      /// EDIT
      MenuSection("Edit", [
        MenuItemModel("Undo", icon: Icons.undo, action: undo),
        MenuItemModel("Redo", icon: Icons.redo, action: redo),
        MenuItemModel("Cut", icon: Icons.content_cut, action: cut),
        MenuItemModel("Copy", icon: Icons.content_copy, action: copy),
        MenuItemModel("Paste", icon: Icons.content_paste, action: paste),
        MenuItemModel("Paste special", icon: Icons.paste, action: pasteSpecial),
        MenuItemModel("Find and replace",
            icon: Icons.search, action: findAndReplace),
      ]),

      /// VIEW
      MenuSection("View", [
        MenuItemModel("Zoom", icon: Icons.zoom_in, action: zoom),
        MenuItemModel("Freeze", icon: Icons.ac_unit, action: freeze),
        MenuItemModel("Gridlines",
            icon: Icons.grid_on, action: toggleGridlines),
        MenuItemModel("Formula bar",
            icon: Icons.functions, action: toggleFormulaBar),
        MenuItemModel("Full screen",
            icon: Icons.fullscreen, action: fullScreen),
      ]),

      /// INSERT
      MenuSection("Insert", [
        MenuItemModel("Row", icon: Icons.table_rows, action: insertRow),
        MenuItemModel("Column", icon: Icons.view_column, action: insertColumn),
        MenuItemModel("Function",
            icon: Icons.functions, action: insertFunction),
        MenuItemModel("Image", icon: Icons.image, action: insertImage),
        MenuItemModel("Drawing", icon: Icons.draw, action: insertDrawing),
        MenuItemModel("Checkbox",
            icon: Icons.check_box, action: insertCheckbox),
        MenuItemModel("Dropdown",
            icon: Icons.arrow_drop_down_circle, action: insertDropdown),
      ]),

      /// FORMAT
      MenuSection("Format", [
        MenuItemModel("Bold", icon: Icons.format_bold, action: toggleBold),
        MenuItemModel("Italic",
            icon: Icons.format_italic, action: toggleItalic),
        MenuItemModel("Underline",
            icon: Icons.format_underline, action: toggleUnderline),
        MenuItemModel("Text wrapping",
            icon: Icons.wrap_text, action: textWrapping),
        MenuItemModel("Text rotation",
            icon: Icons.rotate_right, action: textRotationDialog),
        MenuItemModel("Number", icon: Icons.numbers, action: formatNumber),
        MenuItemModel("Alignment",
            icon: Icons.format_align_left, action: alignmentDialog),
        MenuItemModel("Conditional formatting",
            icon: Icons.rule, action: conditionalFormatting),
      ]),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!_userPickedTextColor) {
      textColor = isDark ? Colors.white : Colors.black;
    }
    if (!_userPickedFillColor) {
      fillColor = isDark ? const Color(0xFF17141F) : Colors.white;
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    super.dispose();
  }

  /// LOAD SHEET
  Future<void> loadSheet() async {
    if (widget.initialData != null) {
      setState(() {
        workbook = WorkbookModel(
          sheets: [widget.initialData!],
          activeSheet: 0,
          names: ['Sheet1'],
        );
        activeSheet = 0;
      });
      return;
    }

    if (widget.documentId != null) {
      setState(() => saveStatus = 'Loading...');
      final token = await TokenStore.getToken();
      if (token == null) {
        setState(() {
          workbook = WorkbookModel();
          activeSheet = 0;
          saveStatus = 'All changes saved';
        });
        return;
      }
      try {
        final data = await DocumentsApi.getDoc(widget.documentId!);
        final raw = data['sheet_data'];
        final map = Map<String, dynamic>.from(raw as Map);
        final loadedWorkbook = WorkbookModel.fromJson(map);
        setState(() {
          workbook = loadedWorkbook;
          activeSheet = loadedWorkbook.activeSheet;
          _backendDocumentId = data['id'] as String;
          _documentTitle = data['title'] as String? ?? _documentTitle;
          _starred = data['starred'] as bool? ?? false;
          _shareToken = data['share_token'] as String?;
          saveStatus = 'All changes saved';
        });
      } catch (_) {
        setState(() {
          workbook = WorkbookModel();
          activeSheet = 0;
          saveStatus = 'All changes saved';
        });
      }
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString("sheet");

    setState(() {
      workbook = data == null ? WorkbookModel() : WorkbookModel.decode(data);
      activeSheet = workbook?.activeSheet ?? 0;
    });
  }

  /// SAVE SHEET
  Future<void> saveSheet() async {
    if (workbook == null) return;
    if (sheet == null) return;
    while (_isSaving) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }

    _autosaveTimer?.cancel();
    _isSaving = true;
    setState(() {
      saveStatus = "Saving...";
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("sheet", workbook!.encode());

    final token = await TokenStore.getToken();
    if (token != null) {
      try {
        if (_backendDocumentId != null) {
          final updated = await DocumentsApi.update(
            _backendDocumentId!,
            title: _documentTitle,
            sheet: workbook!,
            starred: _starred,
          );
          _shareToken = updated['share_token'] as String?;
        } else {
          final created = await DocumentsApi.create(
            title: _documentTitle,
            sheet: workbook!,
            starred: _starred,
          );
          _backendDocumentId = created['id'] as String;
          _shareToken = created['share_token'] as String?;
          final t = created['title'] as String?;
          if (t != null) _documentTitle = t;
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            saveStatus = 'Cloud save failed (saved locally)';
            lastEdited = DateTime.now();
          });
        }
        _isSaving = false;
        return;
      }
    }

    if (mounted) {
      setState(() {
        lastEdited = DateTime.now();
        saveStatus = "All changes saved";
      });
    }
    _isSaving = false;
  }

  Widget buildDocStatus() {
    return Row(
      children: [
        /// SAVE STATUS ICON
        Icon(
          saveStatus == "Saving..." ? Icons.sync : Icons.cloud_done,
          size: 18,
          color: const Color(0xFFC9BBE7),
        ),

        const SizedBox(width: 6),

        /// SAVE TEXT
        Text(
          saveStatus,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFFD5C8E8),
          ),
        ),

        const SizedBox(width: 12),

        /// LAST EDITED
        if (lastEdited != null)
          Text(
            "Last edit: ${lastEdited!.hour}:${lastEdited!.minute.toString().padLeft(2, '0')}",
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFA999C5),
            ),
          ),
      ],
    );
  }

  void newSheet() {
    setState(() {
      workbook = WorkbookModel();
      activeSheet = 0;
      _documentTitle = 'Untitled Spreadsheet';
      _backendDocumentId = null;
      _shareToken = null;
      saveStatus = "All changes saved";
      lastEdited = null;
      _starred = false;
    });
  }

  Future<void> renameSheet() async {
    final controller = TextEditingController(text: _documentTitle);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename spreadsheet'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'File name',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(controller.text.trim());
              },
              child: const Text('Rename'),
            ),
          ],
        );
      },
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        _documentTitle = newName;
        saveStatus = 'Unsaved changes';
      });
      await saveSheet();
    }
  }

  Future<void> toggleStarred() async {
    setState(() {
      _starred = !_starred;
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    if (_backendDocumentId != null) {
      await saveSheet();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(_starred
              ? 'Starred this spreadsheet.'
              : 'Unstarred this spreadsheet.')),
    );
  }

  void openSheet() {
    Navigator.of(context).pushReplacementNamed('/home');
  }

  Future<void> logout() async {
    await AuthApi.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  Future<void> shareSheet() async {
    await saveSheet();
    if (!mounted) return;

    if (_backendDocumentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please save this sheet before sharing.')),
      );
      return;
    }

    final shareToken = _shareToken;
    if (shareToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Share link is not available yet. Try saving again.')),
      );
      return;
    }

    final shareLink = _buildViewOnlyLink(shareToken);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share (View only)'),
        content: SelectableText(shareLink),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.of(context).pushNamed('/view/$shareToken');
              });
            },
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Open in app'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: shareLink));
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('View-only link copied')),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy link'),
          ),
        ],
      ),
    );
  }

  Future<void> importSheet() async {
    final controller = TextEditingController();
    final csv = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import CSV'),
        content: SizedBox(
          width: 620,
          child: TextField(
            controller: controller,
            minLines: 10,
            maxLines: 16,
            decoration: const InputDecoration(
              hintText: 'Paste CSV data here',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (csv == null || csv.trim().isEmpty) return;
    final rows = _parseCsv(csv);
    if (rows.isEmpty) return;

    final next = SheetModel(
      rows: rows.length < 100 ? 100 : rows.length + 25,
      cols:
          rows.fold<int>(1, (max, row) => row.length > max ? row.length : max),
      cells: {},
    );
    for (int r = 0; r < rows.length; r++) {
      for (int c = 0; c < rows[r].length; c++) {
        if (rows[r][c].isNotEmpty) next.set(r, c, rows[r][c]);
      }
    }
    setState(() {
      if (workbook != null) {
        workbook!.sheets[activeSheet] = next;
      }
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('CSV imported');
  }

  void makeCopy() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Make a copy feature is not available yet.')),
    );
  }

  void emailSheet() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Email is not available yet.')),
    );
  }

  Future<void> downloadSheet() async {
    if (sheet == null) return;
    final pdf = pw.Document();

    final rowsForPdf = _rowsForPdf();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) => [
          pw.Text(
            _documentTitle,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: rowsForPdf.first,
            data: rowsForPdf.skip(1).toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue700),
            cellAlignment: pw.Alignment.centerLeft,
            cellStyle: const pw.TextStyle(fontSize: 10),
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.4),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 3,
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: '${_documentTitle.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.pdf',
      onLayout: (format) async => pdf.save(),
    );
  }

  Future<void> downloadExcel() async {
    if (sheet == null) return;
    await saveSheet();
    if (_shareToken == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Save this spreadsheet first to download the Excel file.'),
        ),
      );
      return;
    }

    final xlsxUrl = _buildXlsxDownloadUrl(_shareToken!);
    await openExternalLink(xlsxUrl);
  }

  String _buildExcelDownloadUrl(String shareToken) {
    final apiBase = Uri.parse(ApiConfig.baseUrl);
    final origin =
        '${apiBase.scheme}://${apiBase.host}${apiBase.hasPort ? ':${apiBase.port}' : ''}';
    return '$origin/documents/public/$shareToken/download/excel';
  }

  String _buildXlsxDownloadUrl(String shareToken) {
    final apiBase = Uri.parse(ApiConfig.baseUrl);
    final origin =
        '${apiBase.scheme}://${apiBase.host}${apiBase.hasPort ? ':${apiBase.port}' : ''}';
    return '$origin/view/$shareToken/download/xlsx';
  }

  String _buildViewOnlyLink(String shareToken) {
    if (kIsWeb) {
      return '${Uri.base.origin}/#/view/$shareToken';
    }

    final apiBase = Uri.parse(ApiConfig.baseUrl);
    final origin =
        '${apiBase.scheme}://${apiBase.host}${apiBase.hasPort ? ':${apiBase.port}' : ''}';
    return '$origin/view/$shareToken';
  }

  Future<void> downloadCsv() async {
    if (sheet == null) return;
    final csv = _toCsv();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download CSV'),
        content: SizedBox(
          width: 620,
          child: SelectableText(csv),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CSV copied')),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy CSV'),
          ),
        ],
      ),
    );
  }

  String _toCsv() {
    final usedBounds = _usedRange();
    final rows = <String>[];
    for (int r = 0; r <= usedBounds.$1; r++) {
      final values = <String>[];
      for (int c = 0; c <= usedBounds.$2; c++) {
        values.add(_escapeCsv(sheet!.get(r, c)));
      }
      rows.add(values.join(','));
    }
    return rows.join('\n');
  }

  String _escapeCsv(String value) {
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    final escaped = value.replaceAll('"', '""');
    return needsQuotes ? '"$escaped"' : escaped;
  }

  List<List<String>> _parseCsv(String input) {
    final rows = <List<String>>[];
    final row = <String>[];
    var cell = StringBuffer();
    var inQuotes = false;

    for (int i = 0; i < input.length; i++) {
      final char = input[i];
      final next = i + 1 < input.length ? input[i + 1] : '';
      if (char == '"') {
        if (inQuotes && next == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        row.add(cell.toString());
        cell = StringBuffer();
      } else if ((char == '\n' || char == '\r') && !inQuotes) {
        if (char == '\r' && next == '\n') i++;
        row.add(cell.toString());
        rows.add(List<String>.from(row));
        row.clear();
        cell = StringBuffer();
      } else {
        cell.write(char);
      }
    }

    row.add(cell.toString());
    if (row.any((value) => value.isNotEmpty)) rows.add(row);
    return rows;
  }

  List<List<String>> _rowsForPdf() {
    final usedBounds = _usedRange();
    final maxRow = usedBounds.$1;
    final maxCol = usedBounds.$2;

    final headers = <String>[];
    for (int c = 0; c <= maxCol; c++) {
      headers.add(_columnName(c));
    }

    final rows = <List<String>>[headers];
    for (int r = 0; r <= maxRow; r++) {
      final row = <String>[];
      for (int c = 0; c <= maxCol; c++) {
        row.add(sheet!.get(r, c));
      }
      if (row.any((value) => value.isNotEmpty)) {
        rows.add(row);
      }
    }
    return rows;
  }

  (int, int) _usedRange() {
    int maxRow = -1;
    int maxCol = -1;
    for (final key in sheet!.cells.keys) {
      final parts = key.split(':');
      if (parts.length != 2) continue;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r == null || c == null) continue;
      maxRow = r > maxRow ? r : maxRow;
      maxCol = c > maxCol ? c : maxCol;
    }
    if (maxRow < 0) maxRow = 0;
    if (maxCol < 0) maxCol = 0;
    if (maxRow > sheet!.rows - 1) maxRow = sheet!.rows - 1;
    if (maxCol > sheet!.cols - 1) maxCol = sheet!.cols - 1;
    return (maxRow, maxCol);
  }

  String _columnName(int c) {
    var index = c;
    var name = '';
    do {
      name = String.fromCharCode(65 + (index % 26)) + name;
      index = (index ~/ 26) - 1;
    } while (index >= 0);
    return name;
  }

  void printSheet() {
    downloadSheet();
  }

  void addSheet() {
    setState(() {
      workbook ??= WorkbookModel();
      workbook!.sheets.add(SheetModel(rows: 100, cols: 26, cells: {}));
      workbook!.names.add('Sheet${workbook!.sheets.length}');
      activeSheet = workbook!.sheets.length - 1;
      workbook!.activeSheet = activeSheet;
    });
  }

  void selectSheet(int index) {
    if (workbook == null || index < 0 || index >= workbook!.sheets.length)
      return;
    setState(() {
      activeSheet = index;
      workbook!.activeSheet = index;
    });
  }

  void insertRow() {
    if (workbook == null || sheet == null) return;
    _snapshotForUndo();
    final next = <String, String>{};
    for (final entry in sheet!.cells.entries) {
      final parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r == null || c == null) continue;
      final targetRow = r >= selectedRow ? r + 1 : r;
      next['$targetRow:$c'] = entry.value;
    }
    setState(() {
      sheet!.cells = next;
      sheet!.rows += 1;
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Inserted row at ${selectedRow + 1}');
  }

  void insertColumn() {
    if (workbook == null || sheet == null) return;
    _snapshotForUndo();
    final next = <String, String>{};
    for (final entry in sheet!.cells.entries) {
      final parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r == null || c == null) continue;
      final targetCol = c >= selectedCol ? c + 1 : c;
      next['$r:$targetCol'] = entry.value;
    }
    setState(() {
      sheet!.cells = next;
      sheet!.cols += 1;
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Inserted column at ${_columnName(selectedCol)}');
  }

  Iterable<(int, int)> _selectedCells() sync* {
    final minRow = rangeStartRow < rangeEndRow ? rangeStartRow : rangeEndRow;
    final maxRow = rangeStartRow > rangeEndRow ? rangeStartRow : rangeEndRow;
    final minCol = rangeStartCol < rangeEndCol ? rangeStartCol : rangeEndCol;
    final maxCol = rangeStartCol > rangeEndCol ? rangeStartCol : rangeEndCol;
    for (int r = minRow; r <= maxRow; r++) {
      for (int c = minCol; c <= maxCol; c++) {
        yield (r, c);
      }
    }
  }

  void _applyFormat(Map<String, dynamic> values) {
    if (workbook == null || sheet == null) return;
    setState(() {
      for (final cell in _selectedCells()) {
        sheet!.updateFormat(cell.$1, cell.$2, values);
      }
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
  }

  void toggleBold() {
    setState(() => bold = !bold);
    _applyFormat({'bold': bold});
  }

  void toggleItalic() {
    setState(() => italic = !italic);
    _applyFormat({'italic': italic});
  }

  void toggleUnderline() {
    setState(() => underline = !underline);
    _applyFormat({'underline': underline});
  }

  int _colorToArgb(Color color) {
    return (color.a * 255).round() << 24 |
        (color.r * 255).round() << 16 |
        (color.g * 255).round() << 8 |
        (color.b * 255).round();
  }

  void toggleTextColor() {
    showColorPicker(
      context: context,
      initialColor: textColor,
      title: "Text Color",
      onColorSelected: (color) {
        setState(() {
          _userPickedTextColor = true;
          textColor = color;
        });
        _applyFormat({'textColor': _colorToArgb(color)});
        Navigator.of(context).pop();
      },
    );
  }

  void toggleFillColor() {
    showColorPicker(
      context: context,
      initialColor: fillColor,
      title: "Fill Color",
      onColorSelected: (color) {
        setState(() {
          _userPickedFillColor = true;
          fillColor = color;
        });
        _applyFormat({'fillColor': _colorToArgb(color)});
        Navigator.of(context).pop();
      },
    );
  }

  void toggleFormatPainter() {
    setState(() => paintActive = !paintActive);
  }

  void alignLeft() {
    setState(() => cellAlignment = TextAlign.left);
    _applyFormat({'alignment': 'left'});
  }

  void alignCenter() {
    setState(() => cellAlignment = TextAlign.center);
    _applyFormat({'alignment': 'center'});
  }

  void alignRight() {
    setState(() => cellAlignment = TextAlign.right);
    _applyFormat({'alignment': 'right'});
  }

  void showColorPicker({
    required BuildContext context,
    required Color initialColor,
    required String title,
    required Function(Color) onColorSelected,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        Color selected = initialColor;
        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              children: [
                Colors.black,
                Colors.grey,
                Colors.red,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.blue,
                Colors.indigo,
                Colors.purple,
                Colors.pink,
                Colors.white,
              ]
                  .map((color) => GestureDetector(
                        onTap: () {
                          selected = color;
                          onColorSelected(color);
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            border: Border.all(
                              color:
                                  selected == color ? Colors.blue : Colors.grey,
                              width: selected == color ? 3 : 1,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel"),
            ),
          ],
        );
      },
    );
  }

  void _snapshotForUndo() {
    if (workbook == null || sheet == null) return;
    _undoStack.add(Map<String, String>.from(sheet!.cells));
    if (_undoStack.length > _historyLimit) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void _commitCellChange(int row, int col, String value) {
    if (workbook == null || sheet == null) return;
    final previous = sheet!.get(row, col);
    if (previous == value) return;
    _snapshotForUndo();
    setState(() {
      if (row >= sheet!.rows - 2) {
        sheet!.rows += 50;
      }
      sheet!.set(row, col, value);
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
  }

  void _markDirty() {
    if (!mounted) return;
    setState(() {
      saveStatus = 'Unsaved changes';
    });
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && saveStatus == 'Unsaved changes') {
        saveSheet();
      }
    });
  }

  String _selectedCellName() {
    return '${_columnName(selectedCol)}${selectedRow + 1}';
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// MENU ACTIONS
  void undo() {
    if (sheet == null || _undoStack.isEmpty) {
      _showInfo('Nothing to undo');
      return;
    }

    _redoStack.add(Map<String, String>.from(sheet!.cells));
    final prev = _undoStack.removeLast();
    setState(() {
      sheet!.cells = Map<String, String>.from(prev);
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Undo applied');
  }

  void redo() {
    if (sheet == null || _redoStack.isEmpty) {
      _showInfo('Nothing to redo');
      return;
    }

    _undoStack.add(Map<String, String>.from(sheet!.cells));
    final next = _redoStack.removeLast();
    setState(() {
      sheet!.cells = Map<String, String>.from(next);
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Redo applied');
  }

  Future<void> cut() async {
    if (sheet == null) return;
    final value = sheet!.get(selectedRow, selectedCol);
    await Clipboard.setData(ClipboardData(text: value));
    _commitCellChange(selectedRow, selectedCol, '');
    _showInfo('Cut ${_selectedCellName()}');
  }

  Future<void> copy() async {
    if (sheet == null) return;
    final value = sheet!.get(selectedRow, selectedCol);
    await Clipboard.setData(ClipboardData(text: value));
    _showInfo('Copied ${_selectedCellName()}');
  }

  Future<void> paste() async {
    if (sheet == null) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null) {
      _showInfo('Clipboard is empty');
      return;
    }
    _commitCellChange(selectedRow, selectedCol, text);
    _showInfo('Pasted into ${_selectedCellName()}');
  }

  Future<void> pasteSpecial() async {
    if (sheet == null) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null) {
      _showInfo('Clipboard is empty');
      return;
    }

    final plainText = text.replaceAll('\n', ' ').replaceAll('\t', ' ').trim();
    _commitCellChange(selectedRow, selectedCol, plainText);
    _showInfo('Pasted values only into ${_selectedCellName()}');
  }

  Future<void> findAndReplace() async {
    if (sheet == null) return;
    final findController = TextEditingController();
    final replaceController = TextEditingController();
    bool matchCase = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Find and replace'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: findController,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Find'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: replaceController,
                    decoration:
                        const InputDecoration(labelText: 'Replace with'),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: matchCase,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Match case'),
                    onChanged: (value) {
                      setDialogState(() {
                        matchCase = value ?? false;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final findText = findController.text;
                    if (findText.isEmpty) {
                      _showInfo('Find text cannot be empty');
                      return;
                    }
                    final replaceText = replaceController.text;
                    final replaced = _replaceAllCells(
                      findText: findText,
                      replaceText: replaceText,
                      matchCase: matchCase,
                    );
                    Navigator.of(dialogContext).pop();
                    _showInfo('Replaced $replaced match(es)');
                  },
                  child: const Text('Replace all'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  int _replaceAllCells({
    required String findText,
    required String replaceText,
    required bool matchCase,
  }) {
    if (sheet == null) return 0;
    final pattern = RegExp(
      RegExp.escape(findText),
      caseSensitive: matchCase,
    );
    int replacements = 0;
    final nextCells = Map<String, String>.from(sheet!.cells);
    nextCells.forEach((key, value) {
      final count = pattern.allMatches(value).length;
      if (count > 0) {
        replacements += count;
        nextCells[key] = value.replaceAll(pattern, replaceText);
      }
    });
    if (replacements > 0) {
      _snapshotForUndo();
      setState(() {
        sheet!.cells = nextCells;
      });
    }
    return replacements;
  }

  void zoom() async {
    final selected = await showDialog<double>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Zoom'),
          children: [50, 75, 90, 100, 125, 150, 200]
              .map(
                (value) => SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(value.toDouble()),
                  child: Text('$value%'),
                ),
              )
              .toList(),
        );
      },
    );

    if (!mounted) return;
    if (selected != null) {
      setState(() {
        zoomLevel = selected;
      });
    }
  }

  void freeze() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Freeze'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('none'),
              child: const Text('No freeze'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('row'),
              child: const Text('Freeze top row'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('column'),
              child: const Text('Freeze first column'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('both'),
              child: const Text('Freeze top row and first column'),
            ),
          ],
        );
      },
    );

    if (!mounted || choice == null) return;

    setState(() {
      freezeTopRow = choice == 'row' || choice == 'both';
      freezeLeftColumn = choice == 'column' || choice == 'both';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          choice == 'none'
              ? 'Freeze removed'
              : choice == 'row'
                  ? 'Top row frozen'
                  : choice == 'column'
                      ? 'First column frozen'
                      : 'Top row and first column frozen',
        ),
      ),
    );
  }

  void toggleGridlines() {
    setState(() {
      showGridlines = !showGridlines;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          showGridlines ? 'Gridlines shown' : 'Gridlines hidden',
        ),
      ),
    );
  }

  void toggleFormulaBar() {
    setState(() {
      showFormulaBar = !showFormulaBar;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          showFormulaBar ? 'Formula bar shown' : 'Formula bar hidden',
        ),
      ),
    );
  }

  void fullScreen() {
    setState(() {
      isFullScreen = !isFullScreen;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFullScreen ? 'Full screen enabled' : 'Exited full screen',
        ),
      ),
    );
  }

  void insertChart() {
    // TODO: Implement chart insertion
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Chart insertion not implemented yet')),
    );
  }

  Future<void> insertFunction() async {
    final picked = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Insert function'),
          children: [
            _functionOption('SUM'),
            _functionOption('AVERAGE'),
            _functionOption('COUNT'),
            _functionOption('MAX'),
            _functionOption('MIN'),
          ],
        );
      },
    );
    if (picked == null) return;
    final formula = '=$picked()';
    _commitCellChange(selectedRow, selectedCol, formula);
    _showInfo('Inserted $picked in ${_selectedCellName()}');
  }

  Future<void> insertImage() async {
    final controller = TextEditingController();
    final url = await _promptInput(
      title: 'Insert image',
      label: 'Image URL',
      hint: 'https://example.com/image.png',
      controller: controller,
      actionText: 'Insert',
    );
    if (url == null || url.isEmpty) return;
    _commitCellChange(selectedRow, selectedCol, '[IMAGE] $url');
    _showInfo('Image link added to ${_selectedCellName()}');
  }

  Future<void> insertDrawing() async {
    final controller = TextEditingController();
    final note = await _promptInput(
      title: 'Insert drawing',
      label: 'Drawing name',
      hint: 'Flow chart v1',
      controller: controller,
      actionText: 'Insert',
    );
    if (note == null || note.isEmpty) return;
    _commitCellChange(selectedRow, selectedCol, '[DRAWING] $note');
    _showInfo('Drawing placeholder inserted');
  }

  void insertCheckbox() {
    final current = sheet?.get(selectedRow, selectedCol) ?? '';
    final next = current == 'TRUE' ? 'FALSE' : 'TRUE';
    _commitCellChange(selectedRow, selectedCol, next);
    _showInfo('Checkbox value set to $next');
  }

  Future<void> insertDropdown() async {
    final controller = TextEditingController(text: 'Option 1, Option 2');
    final optionsRaw = await _promptInput(
      title: 'Insert dropdown',
      label: 'Options (comma separated)',
      hint: 'Yes, No, Maybe',
      controller: controller,
      actionText: 'Apply',
    );
    if (optionsRaw == null || optionsRaw.isEmpty) return;
    final options = optionsRaw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (options.isEmpty) {
      _showInfo('No valid options provided');
      return;
    }
    _commitCellChange(
      selectedRow,
      selectedCol,
      '[DROPDOWN] ${options.join(' | ')}',
    );
    _showInfo('Dropdown options inserted');
  }

  void textWrapping() {
    setState(() {
      wrapText = !wrapText;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(wrapText ? 'Text wrapping enabled' : 'Text wrapping disabled'),
      ),
    );
  }

  void textRotationDialog() async {
    final selected = await showDialog<double>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Text rotation'),
          children: [0, 45, 90, 270]
              .map((value) => SimpleDialogOption(
                    onPressed: () =>
                        Navigator.of(context).pop(value.toDouble()),
                    child: Text('$value°'),
                  ))
              .toList(),
        );
      },
    );

    if (!mounted || selected == null) return;
    setState(() {
      textRotation = selected;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Text rotation set to ${selected.toInt()}°')),
    );
  }

  void formatNumber() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Number format'),
          children: [
            'Plain',
            'Currency',
            'Percent',
            'Scientific',
          ]
              .map((option) => SimpleDialogOption(
                    onPressed: () => Navigator.of(context).pop(option),
                    child: Text(option),
                  ))
              .toList(),
        );
      },
    );

    if (!mounted || selected == null) return;
    setState(() {
      numberFormat = selected;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Number format set to $selected')),
    );
  }

  void alignmentDialog() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Cell alignment'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('Left'),
              child: const Text('Left'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('Center'),
              child: const Text('Center'),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('Right'),
              child: const Text('Right'),
            ),
          ],
        );
      },
    );

    if (!mounted || selected == null) return;
    setState(() {
      if (selected == 'Left') {
        cellAlignment = TextAlign.left;
      } else if (selected == 'Center') {
        cellAlignment = TextAlign.center;
      } else {
        cellAlignment = TextAlign.right;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Alignment set to $selected')),
    );
  }

  void conditionalFormatting() {
    setState(() {
      conditionalFormattingOn = !conditionalFormattingOn;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(conditionalFormattingOn
            ? 'Conditional formatting enabled'
            : 'Conditional formatting disabled'),
      ),
    );
  }

  Widget _functionOption(String name) {
    return SimpleDialogOption(
      onPressed: () => Navigator.of(context).pop(name),
      child: Text(name),
    );
  }

  Future<String?> _promptInput({
    required String title,
    required String label,
    required String hint,
    required TextEditingController controller,
    required String actionText,
  }) async {
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: Text(actionText),
            ),
          ],
        );
      },
    );
  }

  void sortSheet() {
    if (sheet == null) return;
    _snapshotForUndo();
    final rows = <int, MapEntry<String, String>>{};
    for (final entry in sheet!.cells.entries) {
      final parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r == null || c == null || c != selectedCol) continue;
      rows[r] = entry;
    }
    final orderedRows = rows.keys.toList()
      ..sort((a, b) =>
          sheet!.get(a, selectedCol).compareTo(sheet!.get(b, selectedCol)));
    final next = <String, String>{};
    for (var i = 0; i < orderedRows.length; i++) {
      final sourceRow = orderedRows[i];
      for (int c = 0; c < sheet!.cols; c++) {
        final value = sheet!.get(sourceRow, c);
        if (value.isNotEmpty) next['$i:$c'] = value;
      }
    }
    setState(() {
      sheet!.cells = next;
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Sorted rows by ${_columnName(selectedCol)}');
  }

  void sortRange() {
    sortSheet();
  }

  void createFilter() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Tip: use Search in sheet to filter your view.')),
    );
  }

  void dataValidation() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
              Text('Use Insert > Dropdown to constrain a cell to choices.')),
    );
  }

  void createPivotTable() {
    // TODO: Implement pivot table creation
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pivot table creation not implemented yet')),
    );
  }

  void removeDuplicates() {
    if (sheet == null) return;
    _snapshotForUndo();
    final seen = <String>{};
    final next = <String, String>{};
    var targetRow = 0;
    for (int r = 0; r < sheet!.rows; r++) {
      final rowValues = List.generate(sheet!.cols, (c) => sheet!.get(r, c));
      final signature = rowValues.join('\u0001');
      if (signature.trim().isEmpty || seen.contains(signature)) continue;
      seen.add(signature);
      for (int c = 0; c < rowValues.length; c++) {
        if (rowValues[c].isNotEmpty) next['$targetRow:$c'] = rowValues[c];
      }
      targetRow++;
    }
    setState(() {
      sheet!.cells = next;
      saveStatus = 'Unsaved changes';
    });
    _markDirty();
    _showInfo('Duplicate rows removed');
  }

  void spelling() {
    // TODO: Implement spelling check
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Spelling check not implemented yet')),
    );
  }

  void notificationRules() {
    // TODO: Implement notification rules
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification rules not implemented yet')),
    );
  }

  void scriptEditor() {
    // TODO: Implement script editor
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Script editor not implemented yet')),
    );
  }

  void activityDashboard() {
    // TODO: Implement activity dashboard
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity dashboard not implemented yet')),
    );
  }

  void addOns() {
    // TODO: Implement add-ons
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add-ons not implemented yet')),
    );
  }

  void appsScript() {
    // TODO: Implement Apps Script
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Apps Script not implemented yet')),
    );
  }

  void searchHelp() {
    // TODO: Implement help search
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Help search not implemented yet')),
    );
  }

  void keyboardShortcuts() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keyboard shortcuts'),
        content: const Text(
            'Enter: commit cell edit\nCtrl+C / Ctrl+V: copy and paste\nUse toolbar buttons for formatting selected cells.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void training() {
    // TODO: Implement training
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Training not implemented yet')),
    );
  }

  void updates() {
    // TODO: Implement updates
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Updates not implemented yet')),
    );
  }

  String displayValue(int r, int c) {
    final val = sheet!.get(r, c);

    if (val.startsWith("=")) {
      return val;
    }

    final value = double.tryParse(val);
    if (value == null) {
      return val;
    }

    switch (numberFormat) {
      case 'Currency':
        return '\$${value.toStringAsFixed(2)}';
      case 'Percent':
        return '${(value * 100).toStringAsFixed(0)}%';
      case 'Scientific':
        return value.toStringAsExponential(2);
      default:
        return val;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sheet == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chromeBg = isDark ? const Color(0xFF0F0D19) : const Color(0xFFF5F2FF);
    final surface = isDark ? const Color(0xFF17141F) : Colors.white;
    final divider = isDark ? const Color(0xFF2A223A) : const Color(0xffe0e0e0);

    return Scaffold(
      backgroundColor: chromeBg,

      /// TOP APP BAR
      appBar: isFullScreen
          ? null
          : AppBar(
              backgroundColor: chromeBg,
              elevation: 0,
              toolbarHeight: 56,
              titleSpacing: 12,
              title: LayoutBuilder(
                builder: (context, constraints) {
                  final showStar = constraints.maxWidth > 250;
                  return Row(
                    children: [
                      Icon(Icons.table_chart,
                          color: Theme.of(context).colorScheme.primary, size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: renameSheet,
                          child: Text(
                            _documentTitle,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontWeight: FontWeight.w500,
                              fontSize: ResponsiveHelper.isCompactLayout(context) ? 16 : 18,
                            ),
                          ),
                        ),
                      ),
                      if (showStar) ...[
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: toggleStarred,
                          child: Icon(
                            _starred ? Icons.star : Icons.star_border,
                            color: _starred
                                ? Colors.amber
                                : (isDark ? Colors.white54 : Colors.grey),
                            size: ResponsiveHelper.isCompactLayout(context) ? 20 : 24,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              actions: [
                /// DOCUMENT STATUS
                buildDocStatus(),

                const SizedBox(width: 12),

                /// SAVE BUTTON
                IconButton(
                  icon: const Icon(Icons.cloud_upload_outlined),
                  tooltip: "Save",
                  onPressed: saveSheet,
                ),

                const SizedBox(width: 8),
              ],
            ),

      body: Column(
        children: [
          /// MENU BAR
          Container(
            color: chromeBg,
            child: SheetsMenuBar(menus: menuSections),
          ),

          /// TOOLBAR
          Container(
            color: chromeBg,
            padding: const EdgeInsets.only(bottom: 6),
            child: SpreadsheetToolbar(
              zoomLevel: zoomLevel,
              onZoomChange: (z) {
                setState(() {
                  zoomLevel = z;
                });
              },
              fontFamily: fontFamily,
              fontSize: fontSize,
              bold: bold,
              italic: italic,
              underline: underline,
              onFontChange: (f) {
                setState(() => fontFamily = f);
                _applyFormat({'fontFamily': f});
              },
              onSizeChange: (s) {
                setState(() => fontSize = s);
                _applyFormat({'fontSize': s});
              },
              onBold: toggleBold,
              onItalic: toggleItalic,
              onUnderline: toggleUnderline,
              onUndo: undo,
              onRedo: redo,
              onSearch: findAndReplace,
              onPrint: printSheet,
              onToggleBorders: () {
                setState(() {
                  showBorders = !showBorders;
                });
                _applyFormat({'border': showBorders});
                _showInfo(showBorders ? 'Borders enabled' : 'Borders hidden');
              },
              onTextColor: toggleTextColor,
              onFillColor: toggleFillColor,
              onFormatPainter: toggleFormatPainter,
              onAlignLeft: alignLeft,
              onAlignCenter: alignCenter,
              onAlignRight: alignRight,
              paintActive: paintActive,
              bordersActive: showBorders,
              currentAlignment: cellAlignment,
              currentTextColor: textColor,
              currentFillColor: fillColor,
            ),
          ),

          /// FORMULA BAR
          if (showFormulaBar)
            Container(
              margin: ResponsiveHelper.getFormulaBarMargin(context),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: divider),
              ),
              child: FormulaBar(
                sheet: sheet!,
                selectedRow: selectedRow,
                selectedCol: selectedCol,
                onSubmit: (v) {
                  _commitCellChange(selectedRow, selectedCol, v);
                },
              ),
            ),

          /// GRID
          Expanded(
            child: Padding(
              padding: ResponsiveHelper.getGridPadding(context),
              child: SpreadsheetGrid(
                sheet: sheet!,
                selectedRow: selectedRow,
                selectedCol: selectedCol,
                rangeStartRow: rangeStartRow,
                rangeStartCol: rangeStartCol,
                rangeEndRow: rangeEndRow,
                rangeEndCol: rangeEndCol,
                onCellTap: (r, c) {
                  setState(() {
                    selectedRow = r;
                    selectedCol = c;
                    rangeStartRow = r;
                    rangeStartCol = c;
                    rangeEndRow = r;
                    rangeEndCol = c;
                  });
                },
                onCellChanged: _commitCellChange,
                onRangeChanged: (sr, sc, er, ec) {
                  setState(() {
                    rangeStartRow = sr;
                    rangeStartCol = sc;
                    rangeEndRow = er;
                    rangeEndCol = ec;
                    selectedRow = er;
                    selectedCol = ec;
                  });
                },
                onNeedMoreRows: () {
                  if (sheet != null && sheet!.rows < 10000) {
                    setState(() {
                      sheet!.rows += 50;
                      saveStatus = 'Unsaved changes';
                    });
                    _markDirty();
                  }
                },
                displayValue: displayValue,
                bold: bold,
                italic: italic,
                underline: underline,
                fontFamily: fontFamily,
                fontSize: fontSize,
                cellAlignment: cellAlignment,
                textColor: textColor,
                fillColor: fillColor,
                zoomLevel: zoomLevel,
                showGridlines: showGridlines && showBorders,
                wrapText: wrapText,
                textRotation: textRotation,
                conditionalFormattingOn: conditionalFormattingOn,
                freezeTopRow: freezeTopRow,
                freezeLeftColumn: freezeLeftColumn,
              ),
            ),
          ),

          if (!isFullScreen)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: divider),
                ),
              ),
              child: SheetTabs(
                sheets: sheets,
                activeSheet: activeSheet,
                onSheetSelected: selectSheet,
                onAddSheet: addSheet,
              ),
            ),
        ],
      ),
    );
  }
}
