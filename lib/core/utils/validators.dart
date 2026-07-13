class Validators {
  Validators._();

  static String? validateRequired(String? value, {String fieldName = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es requerido';
    }
    return null;
  }

  static String? validateName(String? value, {String fieldName = 'El nombre'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es requerido';
    }
    if (value.trim().length < 2) {
      return '$fieldName debe tener al menos 2 caracteres';
    }
    if (value.trim().length > 100) {
      return '$fieldName debe tener menos de 100 caracteres';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El teléfono es requerido';
    }
    final phone = value.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.length < 7 || phone.length > 15) {
      return 'Teléfono inválido';
    }
    return null;
  }

  static String? validateCedula(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La cédula/ID es requerida';
    }
    final cedula = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (cedula.isEmpty) {
      return 'Cédula/ID inválida';
    }
    return null;
  }

  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El monto es requerido';
    }
    final amount = double.tryParse(value.trim().replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      return 'Monto inválido';
    }
    if (amount > 999999999) {
      return 'Monto demasiado grande';
    }
    return null;
  }

  static String? validateInterestRate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La tasa de interés es requerida';
    }
    final rate = double.tryParse(value.trim().replaceAll(',', '.'));
    if (rate == null || rate < 0) {
      return 'Tasa de interés inválida';
    }
    if (rate > 1000) {
      return 'Tasa demasiado alta';
    }
    return null;
  }

  static String? validatePercentage(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El porcentaje es requerido';
    }
    final percent = double.tryParse(value.trim().replaceAll(',', '.'));
    if (percent == null || percent < 0 || percent > 100) {
      return 'Porcentaje inválido (0-100)';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Email inválido';
    }
    return null;
  }
}
