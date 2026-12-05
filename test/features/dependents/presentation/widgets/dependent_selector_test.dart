import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Dependent makeDependent({
    required String id,
    required String name,
    String relationship = 'FILHO',
    DateTime? deletedAt,
  }) => Dependent(
    id: id,
    name: name,
    relationship: relationship,
    birthDate: DateTime(2016, 4, 10),
    createdAt: DateTime(2025),
    deletedAt: deletedAt,
  );

  Widget buildTestApp({
    required List<Dependent> activeDependents,
    required Map<String, Dependent> allDependentsMap,
    required String? selectedDependentId,
    required ValueChanged<String?> onChanged,
  }) {
    return ProviderScope(
      overrides: [
        dependentListProvider.overrideWith(
          (_) => Stream.value(activeDependents),
        ),
        allDependentsMapProvider.overrideWith(
          (_) => Stream.value(allDependentsMap),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DependentSelector(
              selectedDependentId: selectedDependentId,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
  }

  group('DependentSelector', () {
    testWidgets('hides itself when no active dependents and selection is null',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          activeDependents: const [],
          allDependentsMap: const {},
          selectedDependentId: null,
          onChanged: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Para quem é este gasto?'), findsNothing);
      expect(find.byType(DropdownButtonFormField<String?>), findsNothing);
    });

    testWidgets(
      'shows Titular and active dependents and invokes onChanged on selection',
      (tester) async {
        final depA = makeDependent(id: 'dep-a', name: 'Lucas');
        final depB = makeDependent(
          id: 'dep-b',
          name: 'Carla',
          relationship: 'CONJUGE',
        );
        String? selected;

        await tester.pumpWidget(
          buildTestApp(
            activeDependents: [depA, depB],
            allDependentsMap: {depA.id: depA, depB.id: depB},
            selectedDependentId: null,
            onChanged: (v) => selected = v,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Para quem é este gasto?'), findsOneWidget);
        expect(find.text('Titular'), findsOneWidget);

        // Open dropdown and select Lucas.
        await tester.tap(find.byType(DropdownButtonFormField<String?>));
        await tester.pumpAndSettle();

        expect(find.text('Lucas (Filho(a))'), findsOneWidget);
        expect(find.text('Carla (Cônjuge / Companheiro(a))'), findsOneWidget);

        await tester.tap(find.text('Lucas (Filho(a))').last);
        await tester.pumpAndSettle();

        expect(selected, 'dep-a');
      },
    );

    testWidgets(
      'preserves soft-deleted pre-selection as "<Nome> (removido)" and allows '
      'reassigning to Titular or active dependent',
      (tester) async {
        final activeDep = makeDependent(id: 'dep-active', name: 'Sofia');
        final deletedDep = makeDependent(
          id: 'dep-deleted',
          name: 'Mateus',
          deletedAt: DateTime(2025, 10),
        );
        String? changedTo = 'UNCHANGED';

        await tester.pumpWidget(
          buildTestApp(
            activeDependents: [activeDep],
            allDependentsMap: {
              activeDep.id: activeDep,
              deletedDep.id: deletedDep,
            },
            selectedDependentId: deletedDep.id,
            onChanged: (v) => changedTo = v,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Para quem é este gasto?'), findsOneWidget);
        expect(find.text('Mateus (removido)'), findsOneWidget);

        // Reassign to Titular.
        await tester.tap(find.byType(DropdownButtonFormField<String?>));
        await tester.pumpAndSettle();

        expect(find.text('Sofia (Filho(a))'), findsOneWidget);
        await tester.tap(find.text('Titular').last);
        await tester.pumpAndSettle();

        expect(changedTo, isNull);
      },
    );

    testWidgets(
      'remains visible when no active dependents exist but historical '
      'soft-deleted dependent is selected',
      (tester) async {
        final deletedDep = makeDependent(
          id: 'dep-deleted',
          name: 'Pedro',
          deletedAt: DateTime(2025, 9),
        );

        await tester.pumpWidget(
          buildTestApp(
            activeDependents: const [],
            allDependentsMap: {deletedDep.id: deletedDep},
            selectedDependentId: deletedDep.id,
            onChanged: (_) {},
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Para quem é este gasto?'), findsOneWidget);
        expect(find.text('Pedro (removido)'), findsOneWidget);
      },
    );
  });
}
