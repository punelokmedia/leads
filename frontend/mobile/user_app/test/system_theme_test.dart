import 'package:user_app/features/preview/figma_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app/features/preview/preview_app.dart';
import 'package:user_app/features/preview/lead_details_page.dart';

void main() {
  testWidgets('Phone theme changes update the running app and lead details', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const PreviewApp());
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(PreviewHome))).brightness,
      Brightness.light,
    );

    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    final dark = Theme.of(tester.element(find.byType(PreviewHome)));
    expect(dark.brightness, Brightness.dark);
    expect(
      dark.colorScheme.onSurface.computeLuminance(),
      greaterThan(dark.colorScheme.surface.computeLuminance()),
    );
    final firstLead = tester
        .widget<PreviewHome>(find.byType(PreviewHome))
        .store
        .leads
        .first;
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) => widget is FigmaLeadCard && widget.lead.id == firstLead.id,
      ),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('home-leads-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FigmaLeadCard).first);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(LeadDetailsPreview))).brightness,
      Brightness.dark,
    );
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(LeadDetailsPreview))).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });
}
