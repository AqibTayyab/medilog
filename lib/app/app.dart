import 'package:flutter/material.dart';

import '../core/constants.dart';
import 'app_shell.dart';
import 'bootstrap.dart';
import 'theme.dart';

class MediLogApp extends StatelessWidget {
  const MediLogApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildMintTheme(), // Mint is the only shipped theme.
      home: AppShell(deps: deps),
    );
  }
}
