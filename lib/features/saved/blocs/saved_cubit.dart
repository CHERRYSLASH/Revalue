import 'package:flutter_bloc/flutter_bloc.dart';
import '../../products/data/product_data_source.dart';
import '../../products/data/product_model.dart';

class SavedState {
  /// Null until loaded.
  final List<Product>? products;
  final String? error;

  const SavedState({this.products, this.error});

  bool contains(Product product) => products?.any((saved) => saved.id == product.id) ?? false;
}

class SavedCubit extends Cubit<SavedState> {
  final ProductRemoteDataSource dataSource;

  SavedCubit(this.dataSource) : super(const SavedState());

  Future<void> load() async {
    try {
      emit(SavedState(products: await dataSource.fetchSaved()));
    } catch (e) {
      emit(SavedState(products: state.products, error: '$e'));
    }
  }

  /// Saves [product], or removes it if it was saved. Throws if the server refuses.
  Future<void> toggle(Product product) async {
    await dataSource.setSaved(product.id, !state.contains(product));
    await load();
  }

  void clear() => emit(const SavedState());
}
