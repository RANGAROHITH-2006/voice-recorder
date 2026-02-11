import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'router.dart';
import 'services/recording_service.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/folders/folders_bloc.dart';
import 'bloc/audio/audio_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await RecordingService.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(),
        ),
        BlocProvider<FoldersBloc>(
          create: (context) => FoldersBloc(),
        ),
        BlocProvider<AudioBloc>(
          create: (context) => AudioBloc(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Voice Recorder',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFE53935),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        routerConfig: appRouter,
      ),
    );
  }
}
