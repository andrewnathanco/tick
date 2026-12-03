import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/models/store.dart';

part 'app_state.dart';

class AppCubit extends Cubit<AppState> {
  AppCubit() : super(const AppState());

  void selectStore(Store store) => emit(AppState(store: store));

  void clearStore() => emit(const AppState());
}
