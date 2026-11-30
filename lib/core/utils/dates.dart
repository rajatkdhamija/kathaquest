/// Reads a date saved as an ISO 8601 string.
DateTime? parseDate(Object? value) => value is String ? DateTime.tryParse(value) : null;
