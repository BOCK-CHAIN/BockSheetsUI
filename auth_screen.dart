import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../api/api_client.dart';
import '../api/auth_api.dart';

class RippleBackground extends StatefulWidget {
  final Widget child;

  const RippleBackground({super.key, required this.child});

  @override
  State<RippleBackground> createState() => _RippleBackgroundState();
}

class _RippleBackgroundState extends State<RippleBackground>
    with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.deepPurple.shade700,
                Colors.purple.shade200,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        CustomPaint(
          painter: RipplePainter(
            progress: _controller.value,
          ),
          size: Size.infinite,
        ),
        widget.child,
      ],
    );
  }
}

class RipplePainter extends CustomPainter {
  final double progress;

  RipplePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width * 0.5;
    final centerY = size.height * 0.4;

    // Draw multiple ripples with faster animation
    for (int i = 0; i < 4; i++) {
      final startProgress = (progress - i * 0.25) % 1.0;

      if (startProgress < 1.0) {
        final maxRadius = size.height * 1.5;
        final radius = maxRadius * startProgress;
        final opacity = (1.0 - startProgress) * 0.7;

        final paint = Paint()
          ..color = Colors.white.withValues(alpha: opacity * 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;

        canvas.drawCircle(
          Offset(centerX, centerY),
          radius,
          paint,
        );

        // Inner fill ripple
        final fillPaint = Paint()
          ..color = Colors.white.withValues(alpha: opacity * 0.1)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(
          Offset(centerX, centerY),
          radius,
          fillPaint,
        );
      }
    }

    // Draw center droplet with faster pulsing
    final dropletOpacity = (math.sin(progress * math.pi * 4) + 1) / 2 * 0.4;
    final dropletPaint = Paint()
      ..color = Colors.white.withValues(alpha: dropletOpacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(centerX, centerY),
      10,
      dropletPaint,
    );
  }

  @override
  bool shouldRepaint(RipplePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool isLoading = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final nameController = TextEditingController();
  final ageController = TextEditingController();
  final dobController = TextEditingController();

  String gender = "Male";

  final formKey = GlobalKey<FormState>();

  void switchMode() {
    setState(() {
      isLogin = !isLogin;
    });
  }

  Future<void> pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      initialDate: DateTime(2000),
    );

    if (picked != null) {
      dobController.text = "${picked.year}-${picked.month}-${picked.day}";
    }
  }

  Future<void> signUp() async {
    await AuthApi.register(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
      name: nameController.text.trim(),
      age: int.tryParse(ageController.text.trim()),
      dob: dobController.text.trim().isEmpty ? null : dobController.text.trim(),
      gender: gender,
    );

    showMessage("Signup successful!");

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  Future<void> login() async {
    await AuthApi.login(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
    );

    showMessage("Login successful!");

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void submit() async {
    if (!formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
    });

    try {
      if (isLogin) {
        await login();
      } else {
        await signUp();
      }
    } catch (e) {
      showMessage(ApiClient.friendlyMessage(e));
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  InputDecoration fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.purple.shade600),
      filled: true,
      fillColor: Colors.purple.shade50,
      contentPadding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth < 520 ? screenWidth - 32 : 400.0;

    return Scaffold(
      body: RippleBackground(
        child: Center(
          child: SingleChildScrollView(
            child: SizedBox(
              width: cardWidth,
              child: Card(
                color: Theme.of(context)
                    .colorScheme
                    .surface
                    .withValues(alpha: 0.98),
                elevation: 18,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                margin:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        /// LOGO SECTION
                        Column(
                          children: [
                            Container(
                              height: 68,
                              width: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.purple.shade500,
                                    Colors.purple.shade300,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.14),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.table_chart,
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              "Bock Sheets",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isLogin
                                  ? "Sign in to your workspace"
                                  : "Create your new account",
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        /// EMAIL
                        TextFormField(
                          controller: emailController,
                          decoration: fieldDecoration(
                            "Email",
                            Icons.email,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Enter email";
                            }
                            return null;
                          },
                        ),

                        Visibility(
                          visible: !isLogin,
                          child: Column(
                            children: [
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: nameController,
                                decoration: fieldDecoration(
                                  "Full name",
                                  Icons.badge,
                                ),
                                validator: (value) {
                                  if (!isLogin &&
                                      (value == null || value.trim().isEmpty)) {
                                    return "Enter name";
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: ageController,
                                keyboardType: TextInputType.number,
                                decoration: fieldDecoration(
                                  "Age",
                                  Icons.cake,
                                ),
                                validator: (value) {
                                  if (isLogin) return null;
                                  final age = int.tryParse(value ?? '');
                                  if (age == null || age <= 0 || age > 120) {
                                    return "Enter valid age";
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        /// PASSWORD
                        TextFormField(
                          controller: passwordController,
                          obscureText: true,
                          decoration: fieldDecoration(
                            "Password",
                            Icons.lock,
                          ),
                          validator: (value) {
                            if (value == null || value.length < 6) {
                              return "Password must be 6+ characters";
                            }
                            if (!isLogin && value.length > 72) {
                              return "Password must be 72 characters or less";
                            }
                            return null;
                          },
                        ),

                        /// CONFIRM PASSWORD
                        Visibility(
                          visible: !isLogin,
                          child: Column(
                            children: [
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: confirmController,
                                obscureText: true,
                                decoration: fieldDecoration(
                                  "Confirm Password",
                                  Icons.lock_outline,
                                ),
                                validator: (value) {
                                  if (!isLogin &&
                                      value != passwordController.text) {
                                    return "Passwords do not match";
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),

                        /// DOB
                        Visibility(
                          visible: !isLogin,
                          child: Column(
                            children: [
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: dobController,
                                readOnly: true,
                                onTap: pickDate,
                                decoration: fieldDecoration(
                                  "Date of Birth",
                                  Icons.calendar_today,
                                ),
                                validator: (value) {
                                  if (!isLogin &&
                                      (value == null || value.isEmpty)) {
                                    return "Select DOB";
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),

                        /// GENDER
                        Visibility(
                          visible: !isLogin,
                          child: Column(
                            children: [
                              const SizedBox(height: 18),
                              DropdownButtonFormField(
                                value: gender,
                                items: const [
                                  DropdownMenuItem(
                                    value: "Male",
                                    child: Text("Male"),
                                  ),
                                  DropdownMenuItem(
                                    value: "Female",
                                    child: Text("Female"),
                                  ),
                                  DropdownMenuItem(
                                    value: "Other",
                                    child: Text("Other"),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    gender = value!;
                                  });
                                },
                                decoration: fieldDecoration(
                                  "Gender",
                                  Icons.person,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: Container(
                              width: double.infinity,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.deepPurple.shade900
                                        .withValues(alpha: 0.24),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: isLoading ? null : submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple.shade600,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                child: isLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white,
                                      )
                                    : Text(
                                        isLogin ? "Login" : "Create Account",
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        TextButton(
                          onPressed: switchMode,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.deepPurple.shade600,
                          ),
                          child: Text(
                            isLogin
                                ? "Create a new account"
                                : "Already have an account? Login",
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
