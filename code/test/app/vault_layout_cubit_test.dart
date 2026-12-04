import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/vault_layout_cubit.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_layout.dart';

class _Unreadable extends InMemoryVaultRepository {
  @override
  Future<bool> exists(String path) async => throw StateError('gone');
}

Matcher stage(VaultOpening stage) =>
    isA<VaultOpeningState>().having((s) => s.stage, 'stage', stage);

void main() {
  VaultLayoutCubit build(Map<String, String> files) =>
      VaultLayoutCubit(VaultLayout(InMemoryVaultRepository(files)));

  blocTest<VaultLayoutCubit, VaultOpeningState>(
    'an up-to-date vault is ready',
    build: () => build({VaultLayout.path: '{"version": 2}'}),
    act: (cubit) => cubit.check(),
    expect: () => [stage(VaultOpening.ready)],
  );

  blocTest<VaultLayoutCubit, VaultOpeningState>(
    'an out-of-date vault waits, then upgrades when asked',
    build: () => build({VaultLayout.path: '{"defaultList": "Inbox.md"}'}),
    act: (cubit) async {
      await cubit.check();
      await cubit.upgrade();
    },
    expect: () => [
      isA<VaultOpeningState>()
          .having((s) => s.stage, 'stage', VaultOpening.outOfDate)
          .having((s) => s.changes, 'changes', hasLength(1)),
      stage(VaultOpening.upgrading),
      stage(VaultOpening.ready),
    ],
  );

  blocTest<VaultLayoutCubit, VaultOpeningState>(
    'a vault from a newer Tick can\'t open',
    build: () => build({VaultLayout.path: '{"version": 9}'}),
    act: (cubit) => cubit.check(),
    expect: () => [stage(VaultOpening.tooNew)],
  );

  blocTest<VaultLayoutCubit, VaultOpeningState>(
    'a vault that can\'t be read says so',
    build: () => VaultLayoutCubit(VaultLayout(_Unreadable())),
    act: (cubit) => cubit.check(),
    expect: () => [stage(VaultOpening.checkFailed)],
  );
}
