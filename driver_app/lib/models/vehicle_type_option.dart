class VehicleTypeOption {
  const VehicleTypeOption({
    required this.code,
    required this.name,
    required this.isActive,
    required this.isSupported,
  });

  final String code;
  final String name;
  final bool isActive;
  final bool isSupported;

  factory VehicleTypeOption.fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    final name = json['name'];
    final isActive = json['is_active'];
    final isSupported = json['is_supported'];
    if (code is! String ||
        name is! String ||
        isActive is! bool ||
        isSupported is! bool) {
      throw const FormatException('Vehicle type response is invalid.');
    }
    return VehicleTypeOption(
      code: code,
      name: name,
      isActive: isActive,
      isSupported: isSupported,
    );
  }
}
