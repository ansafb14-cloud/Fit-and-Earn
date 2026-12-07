import 'package:fit_and_earn/choosing.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _profileNameController = TextEditingController();
  final _profileAgeController = TextEditingController();
  final _profileWeightController = TextEditingController();
  final _profileHeightController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final _profileFormKey = GlobalKey<FormState>();

  bool _isPasswordVisible = false;
  bool _isLoading = false;

  late AnimationController _sequenceController;
  late Animation<double> _runningAnimation;
  late Animation<double> _waterAnimation;
  late Animation<double> _dumbbellAnimation;

  @override
  void initState() {
    super.initState();
    _sequenceController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat();

    _runningAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.0, 0.33, curve: Curves.elasticOut),
      ),
    );

    _waterAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.33, 0.66, curve: Curves.easeInOut),
      ),
    );

    _dumbbellAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.66, 1.0, curve: Curves.bounceOut),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _sequenceController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      // Simulate network delay
      Future.delayed(const Duration(seconds: 2), () {
        setState(() => _isLoading = false);
        _showProfileSetupDialog();
      });
    }
  }

  Future<void> _showProfileSetupDialog() async {
    _profileNameController.clear();
    _profileAgeController.clear();
    _profileWeightController.clear();
    _profileHeightController.clear();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tell us about yourself'),
          content: SingleChildScrollView(
            child: Form(
              key: _profileFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _profileNameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Enter your name'
                        : null,
                  ),
                  TextFormField(
                    controller: _profileAgeController,
                    decoration: const InputDecoration(labelText: 'Age'),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty)
                        return 'Enter your age';
                      final age = int.tryParse(value);
                      if (age == null || age <= 0) return 'Enter a valid age';
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: _profileWeightController,
                    decoration: const InputDecoration(labelText: 'Weight (kg)'),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty)
                        return 'Enter your weight';
                      final w = double.tryParse(value);
                      if (w == null || w <= 0) return 'Enter a valid weight';
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: _profileHeightController,
                    decoration: const InputDecoration(labelText: 'Height (cm)'),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty)
                        return 'Enter your height';
                      final h = double.tryParse(value);
                      if (h == null || h <= 0) return 'Enter a valid height';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_profileFormKey.currentState!.validate()) {
                  Navigator.of(context).pop();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const ChoosingScreen()),
                  );
                }
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  _buildAnimatedHeader(),
                  const SizedBox(height: 30),
                  const Text(
                    'Fit & Earn',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueAccent,
                    ),
                  ),
                  const Text(
                    'Turn your sweat into rewards',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 40),

                  // Login Card
                  _buildInputField(
                    controller: _emailController,
                    label: 'Email',
                    icon: Icons.email_rounded,
                    validator: (value) =>
                        value!.contains('@') ? null : 'Enter a valid email',
                  ),
                  const SizedBox(height: 20),
                  _buildInputField(
                    controller: _passwordController,
                    label: 'Password',
                    icon: Icons.lock_rounded,
                    isPassword: true,
                    validator: (value) =>
                        value!.length < 6 ? 'Password too short' : null,
                  ),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: const Text('Forgot Password?'),
                    ),
                  ),

                  const SizedBox(height: 20),
                  _buildLoginButton(),

                  const SizedBox(height: 20),
                  const Text(
                    'OR',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildSocialButton(),

                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("New Athlete?"),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ChoosingScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Join Now',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: _runningAnimation,
          child: const Icon(Icons.directions_run, size: 50, color: Colors.blue),
        ),
        const SizedBox(width: 15),
        RotationTransition(
          turns: _waterAnimation,
          child: const Icon(Icons.local_drink, size: 50, color: Colors.cyan),
        ),
        const SizedBox(width: 15),
        ScaleTransition(
          scale: _dumbbellAnimation,
          child: const Icon(
            Icons.fitness_center,
            size: 50,
            color: Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword && !_isPasswordVisible,
      validator: validator,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withOpacity(0.8),
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blueAccent),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () =>
                    setState(() => _isPasswordVisible = !_isPasswordVisible),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 5,
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Login to Earn',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildSocialButton() {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.g_mobiledata, size: 30),
      label: const Text('Continue with Google'),
      style: OutlinedButton.styleFrom(
        fixedSize: const Size(double.maxFinite, 55),
        side: const BorderSide(color: Colors.blueAccent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }
}
