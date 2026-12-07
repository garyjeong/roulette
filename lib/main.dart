import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home_screen.dart';
import 'palette.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await store.load();
  runApp(const RouletteApp());
}

class RouletteApp extends StatelessWidget {
  const RouletteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '룰렛',
      debugShowCheckedModeBanner: false,
      theme: Palette.light.theme(Brightness.light),
      darkTheme: Palette.dark.theme(Brightness.dark),
      locale: const Locale('ko'),
      home: const HomeScreen(),
    );
  }
}

/// 이름 하나를 받는 아래 시트. 취소하면 null. [taken]이 참인 이름(이미 있는 이름)은 받지 않는다.
Future<String?> askName(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
  String hint = '',
  bool Function(String name)? taken,
}) {
  final controller = TextEditingController(text: initial);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      bool dup(String v) => v != initial && (taken?.call(v) ?? false);
      void submit() {
        final v = controller.text.trim();
        if (v.isNotEmpty && !dup(v)) Navigator.pop(context, v);
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final v = controller.text.trim();
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    maxLength: 20,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      hintText: hint,
                      errorText: dup(v) ? '「$v」은(는) 이미 있어요' : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: v.isEmpty || dup(v) ? null : submit, child: Text(action)),
                ]);
              },
            ),
          ],
        ),
      );
    },
  );
}
