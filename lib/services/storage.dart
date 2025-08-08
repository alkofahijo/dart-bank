import 'dart:convert';
import 'dart:io';

class Storage {
  final String path;

  Storage({this.path = 'data.json'});

  Future<Map<String, dynamic>> readData() async {
    try {
      final file = File(path);
      if (!await file.exists()) return {};
      final content = await file.readAsString();
      if (content.isEmpty) return {};
      return jsonDecode(content);
    } catch (_) {
      return {};
    }
  }

  Future<void> writeData(Map<String, dynamic> data) async {
    final file = File(path);
    await file.writeAsString(jsonEncode(data));
  }
}
