import 'dart:convert';

class Validators {
  const Validators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _totpRegex = RegExp(r'^\d{6}$');

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Ingresa tu correo electrónico.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Ingresa un correo electrónico válido.';
    return null;
  }

  static String? requiredPassword(String? value) {
    if (value == null || value.isEmpty) return 'Ingresa tu contraseña.';
    return null;
  }

  static String? strongPassword(String? value) {
    if (value == null || value.isEmpty) return 'Ingresa una contraseña.';
    if (value.length < 12) return 'Debe tener al menos 12 caracteres.';
    if (utf8.encode(value).length > 1024) return 'Excede el límite permitido.';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Confirma la nueva contraseña.';
    if (value != original) return 'Las contraseñas no coinciden.';
    return null;
  }

  static String? totpCode(String? value) {
    final trimmed = value?.trim() ?? '';
    if (!_totpRegex.hasMatch(trimmed)) return 'Ingresa el código de 6 dígitos.';
    return null;
  }

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'El campo $label es obligatorio.';
    return null;
  }
}