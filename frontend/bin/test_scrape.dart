// ignore_for_file: avoid_print
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;

void main() async {
  try {
    final response = await http.get(Uri.parse('https://poultrybazaar.net/'));
    print('Status: ${response.statusCode}');
    if (response.statusCode == 200) {
      final document = parser.parse(response.body);
      final text = document.body?.text ?? '';
      print('Contains Broiler: ${text.contains('Broiler')}');
      print('Contains Maharashtra: ${text.contains('Maharashtra')}');
      
      // Let's print the first 500 chars of body
      print('Body preview: ${text.substring(0, 500)}');
    }
  } catch (e) {
    print('Error: $e');
  }
}
