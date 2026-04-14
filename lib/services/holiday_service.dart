import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Holiday {
  final String name;
  final String date;
  final List<String> type;

  Holiday({required this.name, required this.date, required this.type});
}

class HolidayService {
  static const _baseUrl = 'https://calendarific.com/api/v2/holidays';
  static const _apiKey = String.fromEnvironment('CALENDARIFIC_API_KEY');
  static final Map<int, List<Holiday>> _cache = {};

  Future<List<Holiday>> getHolidays(int year) async {
    if (_cache.containsKey(year)) return _cache[year]!;

    if (_apiKey.isEmpty) {
      debugPrint('Calendarific API key not set (CALENDARIFIC_API_KEY)');
      return [];
    }

    try {
      final uri = Uri.parse('$_baseUrl?api_key=$_apiKey&country=US&year=$year');
      final response = await http.get(uri);

      if (response.statusCode != 200) {
        debugPrint('Calendarific API error: ${response.statusCode}');
        return [];
      }

      final json = jsonDecode(response.body);
      final raw = json['response']?['holidays'] ?? [];

      final holidays = (raw as List).map((h) => Holiday(
        name: h['name'] ?? '',
        date: (h['date']?['iso'] ?? '').toString().substring(0, 10),
        type: List<String>.from(h['type'] ?? []),
      )).toList();

      _cache[year] = holidays;
      return holidays;
    } catch (e) {
      debugPrint('Failed to fetch holidays: $e');
      return [];
    }
  }
}
