import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/image_storage.dart';
import '../state/app_state.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _register = false;
  bool _showPassword = false;
  bool _remember = true;
  bool _busy = false;
  String _role = 'Customer';
  String? _photoPath;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final state = context.read<AppState>();
      if (_register) {
        await state.register(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
          role: _role,
          photoPath: _photoPath,
        );
      } else {
        await state.login(_email.text, _password.text, _remember);
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString().contains('UNIQUE constraint')
            ? 'An account with this email already exists.'
            : e.toString().replaceFirst('FormatException: ', '');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
      );
      if (image != null) {
        final path = await ImageStorage.persist(image, 'profile');
        if (mounted) setState(() => _photoPath = path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select profile photo: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final startupError = context.watch<AppState>().error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(Icons.directions_car_filled_rounded,
                            color: Colors.white, size: 25),
                      ),
                      const SizedBox(width: 11),
                      Text('AUTOHUB',
                          style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                    ],
                  ),
                  const SizedBox(height: 34),
                  Text(_register ? 'Create your account' : 'Find your next car',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF101828),
                      )),
                  const SizedBox(height: 8),
                  Text(
                    _register
                        ? 'Join a marketplace built for confident decisions.'
                        : 'A better way to buy and sell premium vehicles.',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: const Color(0xFF667085)),
                  ),
                  if (startupError != null) ...[
                    const SizedBox(height: 15),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3F2),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        'Local database could not be initialized: $startupError',
                        style: const TextStyle(color: Color(0xFFB42318)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (_register) ...[
                          Align(
                            child: GestureDetector(
                              onTap: _pickPhoto,
                              child: CircleAvatar(
                                radius: 34,
                                backgroundColor: const Color(0xFFEAF0FF),
                                backgroundImage: _photoPath == null
                                    ? null
                                    : FileImage(File(_photoPath!)),
                                child: _photoPath == null
                                    ? const Icon(Icons.add_a_photo_outlined,
                                        color: Color(0xFF2563EB))
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            validator: _required,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Full name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: _phone,
                            validator: (v) => (v?.trim().length ?? 0) < 7
                                ? 'Enter a valid phone number'
                                : null,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone number',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 13),
                          DropdownButtonFormField<String>(
                            initialValue: _role,
                            decoration: const InputDecoration(
                              labelText: 'Account type',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            items: const ['Customer', 'Seller']
                                .map((role) => DropdownMenuItem(
                                      value: role,
                                      child: Text(role),
                                    ))
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _role = value ?? 'Customer'),
                          ),
                          const SizedBox(height: 13),
                        ],
                        TextFormField(
                          controller: _email,
                          validator: (value) {
                            if (_required(value) != null) {
                              return 'Enter your email address';
                            }
                            return RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                    .hasMatch(value!.trim())
                                ? null
                                : 'Enter a valid email address';
                          },
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        ),
                        const SizedBox(height: 13),
                        TextFormField(
                          controller: _password,
                          validator: (value) => (value?.length ?? 0) < 8
                              ? 'Use at least 8 characters'
                              : null,
                          obscureText: !_showPassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                  () => _showPassword = !_showPassword),
                              icon: Icon(_showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined),
                            ),
                          ),
                        ),
                        if (_register) ...[
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: _confirm,
                            obscureText: !_showPassword,
                            validator: (value) => value != _password.text
                                ? 'Passwords do not match'
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Confirm password',
                              prefixIcon: Icon(Icons.lock_reset_outlined),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!_register)
                    Row(
                      children: [
                        Checkbox(
                          value: _remember,
                          onChanged: (value) =>
                              setState(() => _remember = value ?? true),
                        ),
                        const Text('Remember me'),
                        const Spacer(),
                        TextButton(
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Password help'),
                              content: const Text(
                                'Password recovery is offline in this local demo. '
                                'Please contact your marketplace administrator.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Got it'),
                                ),
                              ],
                            ),
                          ),
                          child: const Text('Forgot password?'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 21,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(_register ? 'Create account' : 'Sign in'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() {
                        _register = !_register;
                        _formKey.currentState?.reset();
                      }),
                      child: Text(_register
                          ? 'Already have an account?  Sign in'
                          : 'New to AutoHub?  Create an account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
