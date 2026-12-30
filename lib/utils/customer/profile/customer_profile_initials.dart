// Creates the initials used when a profile photo is not available.
import 'package:flutter/material.dart';

// Use complete characters so names with accents and emoji stay readable.
String customerProfileInitials(String firstName, String lastName) {
  // Remove extra spaces before taking the first character of each name.
  final first = firstName.trim();
  final last = lastName.trim();
  String initials = '';
  if (first.isNotEmpty) initials += first.characters.first;
  if (last.isNotEmpty) initials += last.characters.first;
  // Use a question mark when no name is available.
  return initials.isEmpty ? '?' : initials.toUpperCase();
}
