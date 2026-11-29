import 'package:flutter_bloc/flutter_bloc.dart';

import '../pages/app_tab.dart';

class NavigationCubit extends Cubit<AppTab> {
  NavigationCubit() : super(AppTab.plans);

  void select(AppTab tab) => emit(tab);
}
