import 'dart:convert';

class SheetModel {
  int rows;
  int cols;
  Map<String, String> cells;
  Map<String, Map<String, dynamic>> formats;

  SheetModel({
    this.rows = 100,   // default rows
    this.cols = 26,    // A-Z
    Map<String, String>? cells,
    Map<String, Map<String, dynamic>>? formats,
  })  : cells = cells ?? {},
        formats = formats ?? {};

  String key(int r, int c) => "$r:$c";

  String get(int r, int c) => cells[key(r, c)] ?? "";

  void set(int r, int c, String value) {
    cells[key(r, c)] = value;
  }

  Map<String, dynamic> format(int r, int c) => formats[key(r, c)] ?? {};

  void updateFormat(int r, int c, Map<String, dynamic> values) {
    final cellKey = key(r, c);
    formats[cellKey] = {
      ...(formats[cellKey] ?? <String, dynamic>{}),
      ...values,
    };
  }

  Map<String, dynamic> toJson() => {
        "rows": rows,
        "cols": cols,
        "cells": cells,
        "formats": formats,
      };

  factory SheetModel.fromJson(Map<String, dynamic> json) {
    final raw = json["cells"];
    final Map<String, String> cells = {};
    if (raw is Map) {
      raw.forEach((k, v) {
        cells[k.toString()] = v?.toString() ?? '';
      });
    }
    final rawFormats = json["formats"];
    final Map<String, Map<String, dynamic>> formats = {};
    if (rawFormats is Map) {
      rawFormats.forEach((k, v) {
        if (v is Map) {
          formats[k.toString()] = Map<String, dynamic>.from(v);
        }
      });
    }
    return SheetModel(
      rows: (json["rows"] as num?)?.toInt() ?? 100,
      cols: (json["cols"] as num?)?.toInt() ?? 26,
      cells: cells,
      formats: formats,
    );
  }

  String encode() => jsonEncode(toJson());

  static SheetModel decode(String data) =>
      SheetModel.fromJson(jsonDecode(data));
}

class WorkbookModel {
  List<SheetModel> sheets;
  int activeSheet;
  List<String> names;

  WorkbookModel({
    List<SheetModel>? sheets,
    this.activeSheet = 0,
    List<String>? names,
  })  : sheets = sheets ?? [SheetModel()],
        names = names ?? List<String>.generate(
            (sheets ?? [SheetModel()]).length, (index) => 'Sheet${index + 1}');

  SheetModel get currentSheet => sheets[activeSheet];

  Map<String, dynamic> toJson() {
    if (sheets.length == 1 && names.length == 1 && names[0] == 'Sheet1' && activeSheet == 0) {
      return currentSheet.toJson();
    }

    return {
      'sheets': sheets.map((sheet) => sheet.toJson()).toList(),
      'activeSheet': activeSheet,
      'names': names,
    };
  }

  factory WorkbookModel.fromJson(Map<String, dynamic> json) {
    if (json['sheets'] is List) {
      final sheetList = (json['sheets'] as List)
          .map((item) => SheetModel.fromJson(
              item is Map<String, dynamic> ? item : <String, dynamic>{}))
          .toList();
      final active = json['activeSheet'] is int &&
              json['activeSheet'] >= 0 &&
              json['activeSheet'] < sheetList.length
          ? json['activeSheet'] as int
          : 0;
      final names = json['names'] is List
          ? (json['names'] as List)
              .map((item) => item?.toString() ?? '')
              .toList()
          : List<String>.generate(sheetList.length, (index) => 'Sheet${index + 1}');
      return WorkbookModel(
        sheets: sheetList.isNotEmpty ? sheetList : [SheetModel()],
        activeSheet: active,
        names: names.isNotEmpty
            ? names
            : List<String>.generate(sheetList.length, (index) => 'Sheet${index + 1}'),
      );
    }

    return WorkbookModel(
      sheets: [SheetModel.fromJson(json)],
      activeSheet: 0,
      names: ['Sheet1'],
    );
  }

  String encode() => jsonEncode(toJson());

  static WorkbookModel decode(String data) =>
      WorkbookModel.fromJson(jsonDecode(data));
}
