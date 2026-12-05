import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/login_lab_app.dart';
// to run the dump script: .\scripts\dump-project.ps1
//to run the backend script: .\scripts\start-backend.ps1
// to run the frontend script: .\scripts\start-frontend.ps1

//lab.admin , LabAdmin!2026
//lab.user , Welcome123!
void main() => runApp(const ProviderScope(child: LoginLabApp()));
