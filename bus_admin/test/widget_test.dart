import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bus_admin/screen/admin_login_screen.dart';

void main() {
  testWidgets('renders Bus Admin login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminLoginScreen()),
    );
    expect(find.text('Bus Admin Portal'), findsOneWidget);
    expect(find.text('Sign In to Dashboard'), findsOneWidget);
  });
}
