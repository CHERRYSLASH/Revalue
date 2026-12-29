import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/auth/blocs/auth_bloc.dart';
import 'features/auth/blocs/auth_state.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/products/blocs/product_bloc.dart';
import 'features/products/blocs/product_event.dart';
import 'features/deals/blocs/deals_cubit.dart';
import 'features/products/data/product_data_source.dart';
import 'features/products/domain/product_repository.dart';

import 'features/products/presentation/navbar.dart';
import 'features/auth/blocs/auth_event.dart';
import 'server.dart';
import 'theme/app_theme.dart';

void main() {
  // Passwords and chats must never be sent unencrypted.
  if (kReleaseMode && !serverUrl.startsWith('https://')) {
    throw StateError('Release builds need --dart-define=SERVER_URL=https://...');
  }

  final remoteDataSource = ProductRemoteDataSource();
  final repository = ProductRepository(remoteDataSource: remoteDataSource);

  runApp(MyApp(repository: repository));
}

class MyApp extends StatelessWidget {
  final ProductRepository repository;
  static final _navigator = GlobalKey<NavigatorState>();

  const MyApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProductBloc>(
          create: (context) => ProductBloc(repository: repository),
        ),
        BlocProvider<DealsCubit>(
          create: (context) {
            final products = context.read<ProductBloc>();
            return DealsCubit(repository.remoteDataSource, onChanged: () => products.add(LoadProducts()));
          },
        ),
        BlocProvider<AuthBloc>(
          create: (context) {
            final auth = AuthBloc()..add(AuthCheckRequested());
            repository.remoteDataSource.onLoginExpired = () => auth.add(LogoutRequested());
            return auth;
          },
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (before, after) => (before is AuthAuthenticated) != (after is AuthAuthenticated),
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            context.read<ProductBloc>().add(LoadProducts());
            context.read<DealsCubit>().load();
          } else {
            context.read<DealsCubit>().clear();
            // The login screen is the first one, under any that are still open.
            _navigator.currentState?.popUntil((route) => route.isFirst);
          }
        },
        child: _buildApp(),
      ),
    );
  }

  Widget _buildApp() {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Revalue',
      debugShowCheckedModeBanner: false, // Hides the annoying "DEBUG" banner

      theme: appTheme,
      // Light status bar icons, also on screens without an app bar.
      builder: (context, child) => AnnotatedRegion(value: SystemUiOverlayStyle.light, child: child!),

      home: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          // 1. If authenticated, show the app
          if (state is AuthAuthenticated) {
            return const MainNavigationShell();
          }

          // Not AuthLoading: replacing the login screen would clear its fields and lose its error.
          if (state is AuthInitial) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }

          return const LoginScreen();
        },
      ),
    );
  }
}
