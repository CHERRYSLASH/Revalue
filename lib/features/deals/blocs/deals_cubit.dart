import 'package:flutter_bloc/flutter_bloc.dart';
import '../../products/data/product_data_source.dart';
import '../data/deal_model.dart';

class DealsState {
  final Deals deals;
  final bool isLoaded;
  final String? error;

  const DealsState({this.deals = const Deals(), this.isLoaded = false, this.error});
}

class DealsCubit extends Cubit<DealsState> {
  final ProductRemoteDataSource dataSource;

  /// Called after every action, as it may also have changed what is for sale.
  final void Function() onChanged;

  DealsCubit(this.dataSource, {required this.onChanged}) : super(const DealsState());

  Future<void> load() async {
    try {
      emit(DealsState(deals: await dataSource.fetchDeals(), isLoaded: true));
    } catch (e) {
      emit(DealsState(deals: state.deals, isLoaded: state.isLoaded, error: '$e'));
    }
  }

  /// Runs [action], then refreshes. Throws if the server refuses.
  Future<void> run(Future<void> Function(ProductRemoteDataSource source) action) async {
    try {
      await action(dataSource);
    } finally {
      // Also after a refusal: it usually means that something changed in the meantime.
      onChanged();
      await load();
    }
  }

  void clear() => emit(const DealsState());
}
