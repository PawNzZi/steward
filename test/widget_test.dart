import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/app_shell.dart';
import 'package:steward/models/domain.dart';
import 'package:steward/state/conversation_store.dart';

void main() {
  testWidgets('shell mounts and exposes AppState', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(child: const MaterialApp(home: AppShell())),
    );
    await tester.pump();

    expect(find.byType(AppShell), findsOneWidget);
  });

  test('conversation store creates, renames and deletes', () {
    final store = ConversationStore([
      Conversation(
        id: 'c1',
        title: '第一个对话',
        updatedAt: DateTime.now(),
        messages: const [],
      ),
    ]);

    expect(store.items, hasLength(1));

    final created = store.create();
    expect(store.items, hasLength(2));
    expect(store.currentId, created.id);

    store.rename(created.id, '新标题');
    expect(store.items.first.title, '新标题');

    store.delete(created.id);
    expect(store.items, hasLength(1));
    expect(store.currentId, 'c1');
  });
}
