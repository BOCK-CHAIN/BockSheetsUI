import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../api/api_config.dart';
import '../../api/documents_api.dart';
import '../responsive_helper.dart';
import '../menu_bar.dart';
import '../menu_models.dart';
import '../open_external_link.dart';
import 'package:sheets_new/Frontend/sheet_model.dart';
import 'editor_screen.dart';
import 'formula_bar.dart';
import 'grid.dart';

class ViewScreen extends StatefulWidget {
  final String documentId;

  const ViewScreen({super.key, required this.documentId});

  @override
  State<ViewScreen> createState() => _ViewScreenState();
}

class _ViewScreenState extends State<ViewScreen> {
  SheetModel? sheet;
  String _documentTitle = 'Loading...';
  bool _loading = true;
  int selectedRow = 0;
  int selectedCol = 0;
  int rangeStartRow = 0;
  int rangeStartCol = 0;
  int rangeEndRow = 0;
  int rangeEndCol = 0;
  double zoomLevel = 100;
  bool showGridlines = true;
  bool showFormulaBar = true;
  bool wrapText = false;
  bool conditionalFormattingOn = false;

  List<MenuSection> get _menuSections => [
        MenuSection('File', [
          MenuItemModel('Make a copy', icon: Icons.copy, action: _makeCopy),
          MenuItemModel('Download PDF',
              icon: Icons.picture_as_pdf, action: _downloadPdf),
          MenuItemModel('Download Excel',
              icon: Icons.table_view, action: _downloadExcel),
          MenuItemModel('Print', icon: Icons.print, action: _downloadPdf),
          MenuItemModel('Back to home',
              icon: Icons.home_outlined, action: _goHome),
        ]),
        MenuSection('Edit', [
          MenuItemModel('Copy selected cell',
              icon: Icons.content_copy, action: _copySelectedCell),
          MenuItemModel('Editing disabled',
              icon: Icons.lock_outline, action: _showViewOnlyMessage),
        ]),
        MenuSection('View', [
          MenuItemModel('Toggle formula bar',
              icon: Icons.functions, action: _toggleFormulaBar),
          MenuItemModel('Toggle gridlines',
              icon: Icons.grid_on, action: _toggleGridlines),
          MenuItemModel('Zoom 100%',
              icon: Icons.zoom_out_map, action: () => _setZoom(100)),
          MenuItemModel('Zoom 125%',
              icon: Icons.zoom_in, action: () => _setZoom(125)),
        ]),
        MenuSection('Insert', [
          MenuItemModel('View only',
              icon: Icons.lock_outline, action: _showViewOnlyMessage),
        ]),
        MenuSection('Format', [
          MenuItemModel('Wrap text',
              icon: Icons.wrap_text, action: _toggleWrapText),
          MenuItemModel('Conditional colors',
              icon: Icons.format_color_fill,
              action: _toggleConditionalFormatting),
        ]),
        MenuSection('Data', [
          MenuItemModel('View only',
              icon: Icons.lock_outline, action: _showViewOnlyMessage),
        ]),
        MenuSection('Tools', [
          MenuItemModel('View only',
              icon: Icons.lock_outline, action: _showViewOnlyMessage),
        ]),
        MenuSection('Help', [
          MenuItemModel('This shared sheet is view only',
              icon: Icons.info_outline, action: _showViewOnlyMessage),
        ]),
      ];

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  void _goHome() => Navigator.pushReplacementNamed(context, '/');

  void _showViewOnlyMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This shared spreadsheet is view only.')),
    );
  }

  Future<void> _copySelectedCell() async {
    if (sheet == null) return;
    await Clipboard.setData(
      ClipboardData(text: sheet!.get(selectedRow, selectedCol)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Selected cell copied')),
    );
  }

  void _toggleFormulaBar() {
    setState(() => showFormulaBar = !showFormulaBar);
  }

  void _toggleGridlines() {
    setState(() => showGridlines = !showGridlines);
  }

  void _toggleWrapText() {
    setState(() => wrapText = !wrapText);
  }

  void _toggleConditionalFormatting() {
    setState(() => conditionalFormattingOn = !conditionalFormattingOn);
  }

  void _setZoom(double value) {
    setState(() => zoomLevel = value);
  }

  SheetModel _copySheet() => SheetModel.fromJson(sheet!.toJson());

  List<List<String>> _usedRows() {
    if (sheet == null || sheet!.cells.isEmpty) {
      return [
        ['']
      ];
    }
    var maxRow = 0;
    var maxCol = 0;
    for (final key in sheet!.cells.keys) {
      final parts = key.split(':');
      if (parts.length != 2) continue;
      maxRow = maxRow > (int.tryParse(parts[0]) ?? 0)
          ? maxRow
          : (int.tryParse(parts[0]) ?? 0);
      maxCol = maxCol > (int.tryParse(parts[1]) ?? 0)
          ? maxCol
          : (int.tryParse(parts[1]) ?? 0);
    }
    return List.generate(
      maxRow + 1,
      (r) => List.generate(maxCol + 1, (c) => sheet!.get(r, c)),
    );
  }

  Future<void> _downloadPdf() async {
    if (sheet == null) return;
    final pdf = pw.Document();
    final rows = _usedRows();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (_) => [
          pw.Text(_documentTitle,
              style:
                  pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            data: rows,
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.4),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
      name: '${_documentTitle.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.pdf',
      onLayout: (_) => pdf.save(),
    );
  }

  String _excelText() => _usedRows()
      .map((row) => row
          .map((v) => v.replaceAll('\t', ' ').replaceAll('\n', ' '))
          .join('\t'))
      .join('\n');

  String get _excelDownloadUrl {
    final base = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$base/documents/public/${widget.documentId}/download/excel';
  }

  String get _sharedPageBaseUrl {
    final apiBase = Uri.parse(ApiConfig.baseUrl);
    return '${apiBase.scheme}://${apiBase.host}${apiBase.hasPort ? ':${apiBase.port}' : ''}/view/${widget.documentId}';
  }

  String get _xlsxDownloadUrl => '$_sharedPageBaseUrl/download/xlsx';

  Future<void> _downloadExcel() async {
    await openExternalLink(_xlsxDownloadUrl);
  }

  void _makeCopy() {
    if (sheet == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpreadsheetEditor(
          initialData: _copySheet(),
          initialTitle: 'Copy of $_documentTitle',
        ),
      ),
    );
  }

  Future<void> _loadDocument() async {
    try {
      final doc = await DocumentsApi.getPublicDoc(widget.documentId);
      if (!mounted) return;
      setState(() {
        _documentTitle = doc['title'] ?? 'Untitled Spreadsheet';
        final sheetData = doc['sheet_data'] as Map<String, dynamic>?;
      if (sheetData != null) {
        sheet = WorkbookModel.fromJson(sheetData).currentSheet;
      } else {
        sheet = SheetModel(rows: 100, cols: 26, cells: {});
      }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _documentTitle = 'Document not found';
        _loading = false;
      });
    }
  }

  Widget _buildViewOnlyPill(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2040) : const Color(0xffe8f0fe),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text(
        'View Only',
        style: TextStyle(
          color: Color(0xff1a73e8),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSharedToolbar(bool isDark) {
    final fg = isDark ? const Color(0xFFF4EEFF) : const Color(0xff202124);
    final border = isDark ? const Color(0xFF2A223A) : const Color(0xffe0e0e0);
    final isCompact = ResponsiveHelper.isCompactLayout(context);
    final toolbarHeight = ResponsiveHelper.getSheetsTabHeight(context);

    return Container(
      height: toolbarHeight,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 4 : 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ToolbarButton(
              tooltip: 'Make a copy',
              icon: Icons.copy,
              onPressed: sheet == null ? null : _makeCopy,
            ),
            _ToolbarButton(
              tooltip: 'Download PDF',
              icon: Icons.picture_as_pdf,
              onPressed: sheet == null ? null : _downloadPdf,
            ),
            _ToolbarButton(
              tooltip: 'Download Excel',
              icon: Icons.table_view,
              onPressed: sheet == null ? null : _downloadExcel,
            ),
            SizedBox(width: isCompact ? 4 : 8),
            Container(width: 1, height: 24, color: border),
            SizedBox(width: isCompact ? 4 : 8),
            Text(
              '${zoomLevel.round()}%',
              style:
                  TextStyle(color: fg, fontSize: isCompact ? 12 : 13, fontWeight: FontWeight.w500),
            ),
            IconButton(
              tooltip: 'Zoom out',
              icon: const Icon(Icons.remove, size: 18),
              onPressed: () =>
                  _setZoom((zoomLevel - 25).clamp(50, 200).toDouble()),
            ),
            IconButton(
              tooltip: 'Zoom in',
              icon: const Icon(Icons.add, size: 18),
              onPressed: () =>
                  _setZoom((zoomLevel + 25).clamp(50, 200).toDouble()),
            ),
            SizedBox(width: isCompact ? 4 : 8),
            if (MediaQuery.of(context).size.width >= 520)
              _buildViewOnlyPill(isDark),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chromeBg = isDark ? const Color(0xFF0F0D19) : const Color(0xFFF5F2FF);
    final divider = isDark ? const Color(0xFF2A223A) : const Color(0xffe0e0e0);
    final titleColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: chromeBg,
      appBar: AppBar(
        backgroundColor: chromeBg,
        elevation: 0,
        toolbarHeight: 56,
        titleSpacing: 12,
        title: LayoutBuilder(
          builder: (context, constraints) {
            final showBadge = constraints.maxWidth > 300;
            return Row(
              children: [
                Icon(Icons.table_chart,
                    color: Theme.of(context).colorScheme.primary, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _documentTitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 17,
                    ),
                  ),
                ),
                if (showBadge) ...[
                  const SizedBox(width: 10),
                  _buildViewOnlyPill(isDark),
                ],
              ],
            );
          },
        ),
        actions: [
          if (MediaQuery.of(context).size.width >= 520) ...[
            IconButton(
              tooltip: 'Make a copy',
              onPressed: sheet == null ? null : _makeCopy,
              icon: const Icon(Icons.copy),
            ),
            PopupMenuButton<String>(
              tooltip: 'Download',
              icon: const Icon(Icons.download),
              onSelected: (value) {
                if (value == 'pdf') _downloadPdf();
                if (value == 'excel') _downloadExcel();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'pdf', child: Text('Download PDF')),
                PopupMenuItem(value: 'excel', child: Text('Download Excel')),
              ],
            ),
            IconButton(
              tooltip: 'Go to Home',
              onPressed: _goHome,
              icon: const Icon(Icons.home_outlined),
            ),
            const SizedBox(width: 8),
          ] else ...[
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'copy') _makeCopy();
                if (value == 'pdf') _downloadPdf();
                if (value == 'excel') _downloadExcel();
                if (value == 'home') _goHome();
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'copy', child: Text('Make a copy')),
                const PopupMenuDivider(),
                const PopupMenuItem(value: 'pdf', child: Text('Download PDF')),
                const PopupMenuItem(value: 'excel', child: Text('Download Excel')),
                const PopupMenuDivider(),
                const PopupMenuItem(value: 'home', child: Text('Go to Home')),
              ],
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : sheet == null
              ? Center(
                  child: Text('Failed to load document.',
                      style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54)))
              : Column(
                  children: [
                    Container(
                      color: chromeBg,
                      child: SheetsMenuBar(menus: _menuSections),
                    ),
                    _buildSharedToolbar(isDark),
                    if (showFormulaBar)
                      IgnorePointer(
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF17141F) : Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: divider),
                          ),
                          child: FormulaBar(
                            sheet: sheet!,
                            selectedRow: selectedRow,
                            selectedCol: selectedCol,
                            onSubmit: (_) => _showViewOnlyMessage(),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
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
                          onCellChanged: (r, c, value) =>
                              _showViewOnlyMessage(),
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
                          onNeedMoreRows: () {},
                          displayValue: (r, c) => sheet!.get(r, c),
                          bold: false,
                          italic: false,
                          underline: false,
                          fontFamily: 'Arial',
                          fontSize: 14,
                          cellAlignment: TextAlign.left,
                          textColor: isDark ? Colors.white : Colors.black,
                          fillColor:
                              isDark ? const Color(0xFF17141F) : Colors.white,
                          zoomLevel: zoomLevel,
                          showGridlines: showGridlines,
                          wrapText: wrapText,
                          textRotation: 0,
                          conditionalFormattingOn: conditionalFormattingOn,
                          freezeTopRow: false,
                          freezeLeftColumn: false,
                          readOnly: true,
                        ),
                      ),
                    ),
                    Container(
                      height: 34,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: divider)),
                      ),
                      child: Text(
                        'Shared sheet',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFBDA8E5)
                              : const Color(0xff5f6368),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  const _ToolbarButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 19),
      onPressed: onPressed,
    );
  }
}
