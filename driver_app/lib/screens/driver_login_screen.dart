import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'driver_home_screen.dart';

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final _usernameController = TextEditingController(text: '+251922000111');
  final _passwordController = TextEditingController(text: 'password123');

  // Registration controllers
  final _regUsernameController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regFullNameController = TextEditingController();
  final _regLicenseController = TextEditingController();
  final _regKebeleIdController = TextEditingController();
  final _regPlateController = TextEditingController();
  final _regModelController = TextEditingController(text: 'Bajaj RE 205');

  bool _isRegisterMode = false;
  bool _isLoading = false;

  void _handleLogin() async {
    setState(() => _isLoading = true);
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    final result = await ApiService.login(username, password);
    setState(() => _isLoading = false);

    if (result['statusCode'] == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome Driver! Authenticated successfully.')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DriverHomeScreen()),
      );
    } else {
      final errorMsg = result['data']['error'] ?? 'Login failed. Check credentials or driver approval status.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
      );
    }
  }

  void _handleRegister() async {
    setState(() => _isLoading = true);
    final result = await ApiService.registerDriver(
      username: _regUsernameController.text.trim(),
      phoneNumber: _regPhoneController.text.trim(),
      password: _regPasswordController.text.trim(),
      fullName: _regFullNameController.text.trim(),
      licenseNumber: _regLicenseController.text.trim(),
      kebeleIdNumber: _regKebeleIdController.text.trim(),
      vehiclePlate: _regPlateController.text.trim(),
      bajajModel: _regModelController.text.trim(),
    );
    setState(() => _isLoading = false);

    if (result['statusCode'] == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Driver Dossier Registered! Awaiting Municipal Admin Approval.'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() => _isRegisterMode = false);
    } else {
      final errorMsg = result['data']['error'] ?? 'Registration failed.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isRegisterMode ? 'Register Bajaj Driver Dossier' : 'Smart Bajaj Driver Login'),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Icon(Icons.two_wheeler, size: 64, color: Colors.amber),
            const SizedBox(height: 12),
            const Text(
              'Debre Markos Bajaj Driver Console',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),

            if (!_isRegisterMode) ...[
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(labelText: 'Username or Phone', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                  onPressed: _isLoading ? null : _handleLogin,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Driver Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isRegisterMode = true),
                child: const Text('New Bajaj Driver? Register Dossier'),
              )
            ] else ...[
              TextField(controller: _regFullNameController, decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regPhoneController, decoration: const InputDecoration(labelText: 'Phone (+251...)', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regUsernameController, decoration: const InputDecoration(labelText: 'Username', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regPasswordController, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regLicenseController, decoration: const InputDecoration(labelText: 'Driving Licence Number', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regKebeleIdController, decoration: const InputDecoration(labelText: 'Kebele ID Number', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regPlateController, decoration: const InputDecoration(labelText: 'Vehicle Plate (e.g. 3-AM-12345)', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _regModelController, decoration: const InputDecoration(labelText: 'Bajaj Model', border: OutlineInputBorder())),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.amber),
                  onPressed: _isLoading ? null : _handleRegister,
                  child: const Text('Submit Dossier for Admin Review', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isRegisterMode = false),
                child: const Text('Already Approved? Back to Login'),
              )
            ]
          ],
        ),
      ),
    );
  }
}
