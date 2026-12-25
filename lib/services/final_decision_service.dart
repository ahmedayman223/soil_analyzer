import 'dart:convert';

import 'package:http/http.dart' as http;

/// Configure the HTTPS gateway at build time. Never embed provider credentials.
class FinalDecisionService {
  static const endpoint = String.fromEnvironment('SOIL_API_URL');

  static Uri resolve(String path, {String base = endpoint}) {
    final uri = Uri.tryParse(base.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'Configure SOIL_API_URL with an HTTPS endpoint.',
      );
    }
    return uri.replace(
      path: '${uri.path.replaceFirst(RegExp(r"/+$"), "")}/$path',
    );
  }

  static Map<String, dynamic> parseDecision(String body) {
    final data = jsonDecode(body);
    if (data is! Map<String, dynamic> ||
        data['details'] is! Map<String, dynamic> ||
        data['final_message'] is! String ||
        (data['final_message'] as String).trim().isEmpty) {
      throw const FormatException('Invalid decision response');
    }
    return {
      'message': data['final_message'],
      'color': data['ui_color'] ?? 'grey',
      'details': data['details'],
    };
  }

  static Future<Map<String, dynamic>> getFinalDecision() async {
    final response = await http
        .get(resolve('final-decision'), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200)
      throw const FormatException('Decision unavailable');
    return parseDecision(utf8.decode(response.bodyBytes));
  }
}
