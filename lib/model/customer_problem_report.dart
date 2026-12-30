// Used by Customer · Report Problem.
// Stores the details submitted through the support form.
// Types of problems customers can report.
enum ProblemCategory {
  booking('Booking issue'),
  account('Account and login'),
  technical('Technical issue'),
  other('Other');

  final String label;

  const ProblemCategory(this.label);
}

// US106: Stores the details entered by the customer.
class CustomerProblemReport {
  final ProblemCategory category;
  final String description;

  static const minLength = 10;
  static const maxLength = 1000;

  const CustomerProblemReport({
    required this.category,
    required this.description,
  });

  // Check the description before submitting a report.
  String? get validationError {
    final text = description.trim();

    if (text.isEmpty) {
      return 'Please describe the problem.';
    }

    if (text.length < minLength) {
      return 'Enter at least 10 characters.';
    }

    if (text.length > maxLength) {
      return 'Description cannot exceed 1000 characters.';
    }

    return null;
  }

  // Convert the report into data for storage.
  Map<String, dynamic> toMap() {
    return {
      'category': category.name,
      'description': description.trim(),
    };
  }
}