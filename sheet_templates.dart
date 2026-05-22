import 'package:sheets_new/Frontend/sheet_model.dart';

class SheetTemplates {
  // ================= BLANK =================
  static SheetModel blank() {
    return SheetModel(
      rows: 100,
      cols: 26,
      cells: {},
    );
  }

  // ================= TODO LIST =================
  static SheetModel todo() {
    final sheet = SheetModel(rows: 100, cols: 26, cells: {});

    sheet.set(0, 0, "PROJECT WORKBOARD");
    sheet.updateFormat(0, 0, {
      "bold": true,
      "fontSize": 20,
      "fillColor": 0xFFD9E8FF,
      "border": true,
    });

    sheet.set(2, 0, "Task");
    sheet.set(2, 1, "Owner");
    sheet.set(2, 2, "Priority");
    sheet.set(2, 3, "Due Date");
    sheet.set(2, 4, "Progress");
    sheet.set(2, 5, "Status");

    sheet.set(3, 0, "Design homepage UI");
    sheet.set(3, 1, "Sanjana");
    sheet.set(3, 2, "High");
    sheet.set(3, 3, "10 Mar");
    sheet.set(3, 4, "65%");
    sheet.set(3, 5, "In Review");

    sheet.set(4, 0, "Fix spreadsheet bugs");
    sheet.set(4, 1, "Rosie");
    sheet.set(4, 2, "Medium");
    sheet.set(4, 3, "12 Mar");
    sheet.set(4, 4, "40%");
    sheet.set(4, 5, "In Progress");

    sheet.set(5, 0, "Submit internship report");
    sheet.set(5, 1, "Sandra");
    sheet.set(5, 2, "High");
    sheet.set(5, 3, "15 Mar");
    sheet.set(5, 4, "10%");
    sheet.set(5, 5, "Pending");

    sheet.set(6, 0, "Create demo video");
    sheet.set(6, 1, "Amber");
    sheet.set(6, 2, "Low");
    sheet.set(6, 3, "18 Mar");
    sheet.set(6, 4, "0%");
    sheet.set(6, 5, "Blocked");

    sheet.set(8, 0, "Notes");
    sheet.set(8, 1, "Use this view to keep the team aligned and follow progress at a glance.");
    sheet.updateFormat(8, 0, {"bold": true});

    for (int c = 0; c <= 5; c++) {
      sheet.updateFormat(2, c, {
        "bold": true,
        "fillColor": 0xFFE8F0FE,
        "border": true,
      });
    }

    sheet.updateFormat(3, 4, {"fillColor": 0xFFDCEFFF});
    sheet.updateFormat(4, 4, {"fillColor": 0xFFF7F0D9});
    sheet.updateFormat(5, 4, {"fillColor": 0xFFFFE9E6});
    sheet.updateFormat(6, 4, {"fillColor": 0xFFF0F4FF});

    sheet.updateFormat(3, 5, {"fillColor": 0xFFD8F0D6});
    sheet.updateFormat(4, 5, {"fillColor": 0xFFFFF3CD});
    sheet.updateFormat(5, 5, {"fillColor": 0xFFFFEBEE});
    sheet.updateFormat(6, 5, {"fillColor": 0xFFF0F4FF});

    return sheet;
  }

  // ================= BUDGET TRACKER =================
  static SheetModel budget() {
    final sheet = SheetModel(rows: 100, cols: 26, cells: {});

    sheet.set(0, 0, "MONTHLY BUDGET OVERVIEW");
    sheet.updateFormat(0, 0, {
      "bold": true,
      "fontSize": 20,
      "fillColor": 0xFFE8F7ED,
      "border": true,
    });

    sheet.set(2, 0, "Summary");
    sheet.updateFormat(2, 0, {"bold": true, "fontSize": 14});
    sheet.set(3, 0, "Total Income");
    sheet.set(3, 1, "12,000");
    sheet.set(4, 0, "Total Expenses");
    sheet.set(4, 1, "8,640");
    sheet.set(5, 0, "Remaining Balance");
    sheet.set(5, 1, "3,360");

    sheet.updateFormat(3, 1, {"fillColor": 0xFFEAF7EE});
    sheet.updateFormat(4, 1, {"fillColor": 0xFFFFF4E6});
    sheet.updateFormat(5, 1, {
      "fillColor": 0xFFDFF4FF,
      "bold": true,
    });

    sheet.set(7, 0, "Date");
    sheet.set(7, 1, "Category");
    sheet.set(7, 2, "Description");
    sheet.set(7, 3, "Method");
    sheet.set(7, 4, "Amount");

    sheet.set(8, 0, "01 Mar");
    sheet.set(8, 1, "Food");
    sheet.set(8, 2, "Lunch");
    sheet.set(8, 3, "Cash");
    sheet.set(8, 4, "250");

    sheet.set(9, 0, "02 Mar");
    sheet.set(9, 1, "Transport");
    sheet.set(9, 2, "Cab to office");
    sheet.set(9, 3, "UPI");
    sheet.set(9, 4, "180");

    sheet.set(10, 0, "03 Mar");
    sheet.set(10, 1, "Shopping");
    sheet.set(10, 2, "Clothes");
    sheet.set(10, 3, "Card");
    sheet.set(10, 4, "1,500");

    sheet.set(11, 0, "05 Mar");
    sheet.set(11, 1, "Income");
    sheet.set(11, 2, "Freelance payment");
    sheet.set(11, 3, "Bank");
    sheet.set(11, 4, "12,000");

    sheet.set(12, 0, "07 Mar");
    sheet.set(12, 1, "Utilities");
    sheet.set(12, 2, "Electricity bill");
    sheet.set(12, 3, "UPI");
    sheet.set(12, 4, "930");

    sheet.set(14, 0, "Budget note");
    sheet.set(14, 1, "Keep spending below limits for a stable balance.");
    sheet.updateFormat(14, 0, {"bold": true});

    for (int c = 0; c <= 4; c++) {
      sheet.updateFormat(7, c, {
        "bold": true,
        "fillColor": 0xFFE6F4EA,
        "border": true,
      });
    }

    return sheet;
  }

  // ================= DAILY SCHEDULE =================
  static SheetModel schedule() {
    final sheet = SheetModel(rows: 100, cols: 26, cells: {});

    sheet.set(0, 0, "DAILY WORK SCHEDULE");
    sheet.updateFormat(0, 0, {
      "bold": true,
      "fontSize": 20,
      "fillColor": 0xFFFFF4DE,
      "border": true,
    });

    sheet.set(2, 0, "Time");
    sheet.set(2, 1, "Activity");
    sheet.set(2, 2, "Location");
    sheet.set(2, 3, "Priority");
    sheet.set(2, 4, "Notes");

    sheet.set(3, 0, "08:30");
    sheet.set(3, 1, "Stand-up meeting");
    sheet.set(3, 2, "Online");
    sheet.set(3, 3, "High");
    sheet.set(3, 4, "Sync on sprint goals");

    sheet.set(4, 0, "10:00");
    sheet.set(4, 1, "Design review");
    sheet.set(4, 2, "Conference Room");
    sheet.set(4, 3, "High");
    sheet.set(4, 4, "Review layout and flows");

    sheet.set(5, 0, "12:00");
    sheet.set(5, 1, "Lunch break");
    sheet.set(5, 2, "Cafeteria");
    sheet.set(5, 3, "Low");
    sheet.set(5, 4, "Take a break");

    sheet.set(6, 0, "13:30");
    sheet.set(6, 1, "Development focus");
    sheet.set(6, 2, "Desk");
    sheet.set(6, 3, "Medium");
    sheet.set(6, 4, "Build new spreadsheet module");

    sheet.set(7, 0, "16:00");
    sheet.set(7, 1, "Client call");
    sheet.set(7, 2, "Online");
    sheet.set(7, 3, "High");
    sheet.set(7, 4, "Discuss delivery timeline");

    sheet.set(8, 0, "17:30");
    sheet.set(8, 1, "Wrap-up");
    sheet.set(8, 2, "Desk");
    sheet.set(8, 3, "Medium");
    sheet.set(8, 4, "Plan next day tasks");

    for (int c = 0; c <= 4; c++) {
      sheet.updateFormat(2, c, {
        "bold": true,
        "fillColor": 0xFFFFF4DE,
        "border": true,
      });
    }

    sheet.updateFormat(4, 3, {"fillColor": 0xFFFFE4D0});
    sheet.updateFormat(7, 3, {"fillColor": 0xFFFFE4D0});

    return sheet;
  }
}
