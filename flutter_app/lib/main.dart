import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'core/demo.dart';
import 'core/demo_client.dart';
import 'core/token_storage.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/catalogue_repository.dart';
import 'data/repositories/tenant_repository.dart';
import 'presentation/blocs/auth_cubit.dart';
import 'presentation/blocs/locale_cubit.dart';

/// Wires the app once: one API client, one storage, five repositories, and the
/// two cubits that outlive every screen (auth and language).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = TokenStorage();
  // DEMO_STANDALONE builds ship the seeded data inside the app and answer every
  // request locally, which is what the GitHub Pages demo runs.
  final client = const bool.fromEnvironment('DEMO_STANDALONE')
      ? ApiClient(httpClient: DemoClient())
      : ApiClient();
  final authRepository = AuthRepository(client: client, storage: storage);
  final authCubit = AuthCubit(repository: authRepository);
  client.onUnauthenticated = authCubit.onUnauthenticated;

  final demo = DemoLaunch.fromUrl();
  final localeCubit = LocaleCubit(storage: storage, initial: demo?.locale ?? const Locale('ar'));
  if (demo == null) {
    await localeCubit.load();
    await authCubit.restore();
  } else {
    // Demo build: skip the login screen and open the requested surface.
    await authCubit.signIn(email: demo.email, password: demo.password);
  }

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: authCubit),
        BlocProvider<LocaleCubit>.value(value: localeCubit),
      ],
      child: WeddingHallsApp(
        demo: demo,
        catalogue: CatalogueRepository(client: client),
        bookings: BookingRepository(client: client),
        tenants: TenantRepository(client: client),
        admin: AdminRepository(client: client),
      ),
    ),
  );
}
