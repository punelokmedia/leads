import 'package:material_ui/material_ui.dart';
import 'package:user_app/features/preview/preview_app.dart';

// Offline entry point: deliberately does not initialize auth, APIs or payments.
void main() => runApp(const PreviewApp());
