import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/models/store.dart';

part 'app_state.dart';

class AppCubit extends Cubit<AppState> {
  /// Starts with [store] open, or the store picker when null.
  AppCubit([Store? store]) : super(AppState(store: store));

  void selectStore(Store store) => emit(AppState(store: store));

  void clearStore() => emit(const AppState());
}
