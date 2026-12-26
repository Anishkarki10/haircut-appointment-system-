import 'package:flutter/material.dart';

// Use complete characters so names with accents and emoji stay readable.
String customerProfileInitials(String firstName, String lastName) {
  final first = firstName.trim();
  final last = lastName.trim();
  String initials = '';
  if (first.isNotEmpty) initials += first.characters.first;
  if (last.isNotEmpty) initials += last.characters.first;
  return initials.isEmpty ? '?' : initials.toUpperCase();
}
