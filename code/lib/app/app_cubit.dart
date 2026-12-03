import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/models/vault.dart';

part 'app_state.dart';

class AppCubit extends Cubit<AppState> {
  /// Starts with [vault] open, or the vault picker when null.
  AppCubit([Vault? vault]) : super(AppState(vault: vault));

  void selectVault(Vault vault) => emit(AppState(vault: vault));

  void clearVault() => emit(const AppState());
}
