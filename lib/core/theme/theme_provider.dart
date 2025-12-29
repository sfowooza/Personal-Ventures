import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Global theme controller for the app
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
