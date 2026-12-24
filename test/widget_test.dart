import 'package:collectx/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dashboard displays CollectX identity and entry point', (tester) async {
    await tester.pumpWidget(const CollectXApp());

    expect(find.text('COLLECT'), findsOneWidget);
    expect(find.text('YOUR COLLECTION.\nYOUR LEGACY.'), findsOneWidget);
    expect(find.text('Add your first card'), findsOneWidget);
    expect(find.text('Digital binders'), findsOneWidget);
  });
}
