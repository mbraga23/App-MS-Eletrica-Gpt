import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/budget/models.dart';
import 'package:eletro_dimensiona/budget/page.dart';
import 'package:eletro_dimensiona/catalog.dart';

void main() {
  testWidgets(
    'budget survives scrolling away and back to expandable sections',
    (tester) async {
      final quote = QuoteController();
      addTearDown(quote.dispose);
      quote.updateClient(name: 'Cliente preservado', phone: '(11) 98888-7777');
      for (var i = 0; i < 80; i++) {
        quote.addManual(name: 'Material $i', unit: 'm', quantity: 1, price: 2);
      }
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BudgetPage(
              controller: quote,
              catalog: qdcCatalog,
              hasCalculation: true,
              onConductorsChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      for (var i = 0; i < 3; i++) {
        scroll.jumpTo(3000);
        await tester.pumpAndSettle();
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('budget-total')), findsOneWidget);
      }
      await tester.tap(find.text('Dados do orçamento'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Cliente preservado'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Empresa / profissional'),
        'Profissional preservado',
      );
      for (var i = 0; i < 3; i++) {
        scroll.jumpTo(3500);
        await tester.pumpAndSettle();
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Profissional preservado'), findsOneWidget);
      }
    },
  );
}
