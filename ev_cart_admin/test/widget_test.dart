import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ev_cart_admin/screen/admin_login_screen.dart';

void main() {
  testWidgets('renders EV Cart Admin login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminLoginScreen()),
    );
    expect(find.text('EV Cart Admin Portal'), findsOneWidget);
    expect(find.text('Sign In to Dashboard'), findsOneWidget);
  });
}
