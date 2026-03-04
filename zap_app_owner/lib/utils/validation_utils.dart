class ValidationUtils {
  static String? validateMenuItemName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter item name';
    }

    if (value.length > 35) {
      return 'Name must not exceed 35 characters';
    }

    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return 'Name must contain only letters and spaces';
    }

    return null;
  }

  static String? validateMenuItemDescription(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter description';
    }

    if (value.length > 150) {
      return 'Description must not exceed 150 characters';
    }

    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return 'Description must contain only letters and spaces';
    }

    return null;
  }

  static String? validatePrice(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter price';
    }

    final price = double.tryParse(value);

    if (price == null) {
      return 'Please enter a valid price';
    }

    if (price < 0) {
      return 'Price must be positive';
    }

    if (price > 999) {
      return 'Price must not exceed \$999';
    }

    return null;
  }

  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }
    if (value.trim().length > 6) {
      return 'Username must be at most 6 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value.trim())) {
      return 'Only letters and numbers are allowed';
    }
    return null;
  }

  static String? validateImageSize(int bytes) {
    const maxSizeBytes = 5 * 1024 * 1024; // 5MB

    if (bytes > maxSizeBytes) {
      final sizeMB = (bytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Image size ($sizeMB MB) exceeds 5 MB limit';
    }

    return null;
  }
}
