
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/product_repository.dart';
import 'product_event.dart';
import 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final ProductRepository repository;

  ProductBloc({required this.repository}) : super(ProductInitial()) {
    on<LoadProducts>((event, emit) async {
      // Keeps showing the old list while it refreshes.
      if (state is! ProductLoaded) emit(ProductLoading());
      try {
        final products = await repository.getProducts();
        emit(ProductLoaded(products: products));
      } catch (e) {
        // A failed refresh does not hide what is already there.
        if (state is! ProductLoaded) emit(ProductError(message: '$e'));
      }
    });
  }
}