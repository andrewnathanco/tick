import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';

void main() {
  runApp(BlocProvider(create: (_) => AppCubit(), child: const TickApp()));
}
