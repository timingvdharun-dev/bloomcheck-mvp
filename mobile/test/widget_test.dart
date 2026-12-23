import 'package:flutter_test/flutter_test.dart';
import 'package:bloomcheck_mobile/main.dart';
import 'package:bloomcheck_mobile/controllers/paper_controller.dart';
import 'package:bloomcheck_mobile/models/bloom_level.dart';
import 'package:bloomcheck_mobile/services/demo_data.dart';

void main() {
  testWidgets('BloomCheck upload screen renders core workflow controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BloomCheckApp());
    await tester.pumpAndSettle();

    expect(find.text('BloomCheck'), findsOneWidget);
    expect(find.text('Upload Question Paper'), findsOneWidget);
    expect(find.text('Scan Photo'), findsOneWidget);
    expect(find.text('Upload File'), findsOneWidget);
    expect(find.text('Recent Papers'), findsOneWidget);
  });

  test('PaperController updates question alignment when upgrade is accepted',
      () async {
    final controller = PaperController();
    await controller.openPaper(DemoData.cs301Paper.id);

    final initialNeedsUpgrade = controller.activePaper!.metrics.needsUpgradeCount;
    expect(initialNeedsUpgrade, greaterThan(0));

    final targetQ =
        controller.activePaper!.questions.firstWhere((q) => q.needsUpgrade);

    await controller.applyQuestionUpdate(
      questionId: targetQ.id,
      upgradedText:
          'Analyze normalization anomalies, differentiate 2NF and 3NF, and justify your schema decomposition.',
      targetLevel: BloomLevel.l4,
      coTag: 'CO2',
    );

    expect(
      controller.activePaper!.metrics.needsUpgradeCount,
      lessThan(initialNeedsUpgrade),
    );
  });
}
