import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/home/home_screen.dart';

/// Menentukan layar utama berdasarkan role pengguna.
///
/// Dipakai di `main.dart`, layar login, dan layar register supaya admin
/// selalu mendarat di dashboard, bukan di halaman customer.
Widget homeForUser(User user) {
  if (user.role.toLowerCase() == 'admin') {
    return AdminShell(user: user);
  }

  return HomeScreen(user: user);
}
