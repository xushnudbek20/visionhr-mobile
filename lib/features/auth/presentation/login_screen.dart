import 'package:flutter/material.dart';
import 'package:hr_mobile/shared/widgets/vision_brand.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading || !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (await ref
        .read(authProvider.notifier)
        .login(_login.text.trim(), _password.text)) {
      TextInput.finishAutofillContext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      backgroundColor: Desk.paper,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ColoredBox(
                color: Desk.peach,
                child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          24, keyboard ? 8 : 24, 24, keyboard ? 8 : 20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const VisionBrand(size: 24),
                            if (!keyboard) ...[
                              const SizedBox(height: 30),
                              Text('Ish stolingizga\nxush kelibsiz.',
                                  style: Desk.title(38)),
                            ]
                          ]),
                    ))),
            if (!keyboard)
              AspectRatio(
                  aspectRatio: 2.35,
                  child: Image.asset('assets/desk/scene-before.jpg',
                      fit: BoxFit.cover, excludeFromSemantics: true)),
            SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 27, 24, 28),
                  child: AutofillGroup(
                      child: Form(
                    key: _form,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Hisobga kirish', style: Desk.title(25)),
                          const SizedBox(height: 22),
                          TextFormField(
                              controller: _login,
                              autofillHints: const [AutofillHints.username],
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                  labelText: 'Login',
                                  prefixIcon:
                                      Icon(Icons.person_outline_rounded)),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Loginingizni kiriting'
                                  : null),
                          const SizedBox(height: 14),
                          TextFormField(
                              controller: _password,
                              obscureText: !_visible,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                  labelText: 'Parol',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                      tooltip: _visible
                                          ? 'Parolni yashirish'
                                          : 'Parolni ko‘rsatish',
                                      onPressed: () =>
                                          setState(() => _visible = !_visible),
                                      icon: Icon(_visible
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined))),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Parolingizni kiriting'
                                  : null),
                          if (auth.error != null) ...[
                            const SizedBox(height: 12),
                            Semantics(
                                liveRegion: true,
                                child: Text(auth.error!,
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error))),
                            Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                    onPressed: auth.isLoading
                                        ? null
                                        : ref
                                            .read(authProvider.notifier)
                                            .checkToken,
                                    child: const Text('Qayta tekshirish'))),
                          ],
                          const SizedBox(height: 20),
                          DeskButton(auth.isLoading ? 'Kirilmoqda…' : 'Kirish',
                              icon: Icons.login_rounded,
                              onPressed: _submit,
                              busy: auth.isLoading),
                        ]),
                  )),
                )),
          ]),
        )),
      ),
    );
  }
}
