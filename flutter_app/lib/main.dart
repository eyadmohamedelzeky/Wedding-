import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/api_client.dart';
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
  final client = ApiClient();
  final authRepository = AuthRepository(client: client, storage: storage);
  final authCubit = AuthCubit(repository: authRepository);
  client.onUnauthenticated = authCubit.onUnauthenticated;

  final localeCubit = LocaleCubit(storage: storage);
  await localeCubit.load();
  await authCubit.restore();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: authCubit),
        BlocProvider<LocaleCubit>.value(value: localeCubit),
      ],
      child: WeddingHallsApp(
        catalogue: CatalogueRepository(client: client),
        bookings: BookingRepository(client: client),
        tenants: TenantRepository(client: client),
        admin: AdminRepository(client: client),
      ),
    ),
  );
}
