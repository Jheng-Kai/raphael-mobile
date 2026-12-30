import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

Future<File> timetable(Directory dir) async {
  Pdfrx.cacheDirectoryPath ??= dir.path;
  await pdfrxFlutterInitialize();
  const stream = '''0.19 0.39 0.66 rg
0 352 320 84 re f
1 1 1 rg
BT /F 18 Tf 24 397 Td (A    /    B) Tj ET
BT /F 11 Tf 24 372 Td (27   AUG   2026) Tj ET
0.1 0.1 0.1 rg
BT /F 16 Tf 24 315 Td (A1       08:30         09:05) Tj ET
BT /F 16 Tf 24 265 Td (A2       11:45         12:20) Tj ET
BT /F 16 Tf 24 215 Td (A3       15:10         15:45) Tj ET
BT /F 16 Tf 24 165 Td (A4       17:45         18:20) Tj ET
0.85 G
24 295 m 296 295 l S
24 245 m 296 245 l S
24 195 m 296 195 l S
''';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 320 436] /Resources << /Font << /F 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${stream.length} >>\nstream\n${stream}endstream',
  ];
  var pdf = '%PDF-1.4\n';
  final offsets = <int>[];
  for (final value in objects) {
    offsets.add(pdf.length);
    pdf += '${offsets.length} 0 obj\n$value\nendobj\n';
  }
  final xref = pdf.length;
  pdf += 'xref\n0 6\n0000000000 65535 f \n';
  for (final pos in offsets) {
    pdf += '${pos.toString().padLeft(10, '0')} 00000 n \n';
  }
  pdf += 'trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n';
  final file = File('${dir.path}/schedule.pdf');
  if (!file.existsSync() || file.readAsStringSync() != pdf) {
    await file.writeAsString(pdf);
  }
  return file;
}
