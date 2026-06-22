import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';
import 'services/training_session_service.dart';
import 'services/auth_service.dart';
import 'bloc/training_bloc.dart';
import 'bloc/auth_bloc.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await initializeDateFormatting('es_MX');
  runApp(const PlenumSwimApp());
}

class PlenumSwimApp extends StatelessWidget {
  const PlenumSwimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlenumSwim',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: BlocProvider(
        create: (_) => AuthBloc(service: AuthService())
          ..add(AuthCheckRequested()),
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is Authenticated) {
              return BlocProvider(
                create: (_) => TrainingBloc(service: TrainingSessionService())
                  ..add(LoadSessions(state.user.uid)),
                child: DashboardScreen(userId: state.user.uid),
              );
            }
            if (state is AuthLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            return const LoginScreen();
          },
        ),
      ),
    );
  }
}