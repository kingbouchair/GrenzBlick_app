import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:grenzblick/main.dart';

void main() {
  testWidgets('GrenziApp can be created', (WidgetTester tester) async {
    expect(const GrenziApp(), isA<Widget>());
  });
}
