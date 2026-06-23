import 'package:flutter/material.dart';

class MedicalCase {
  final String id;
  final String anomalyType; 
  final String condition;
  final String probability;
  final String urgency;
  final Color badgeColor;
  final String focusZone;
  final String notes;
  final String litTitle;
  final String litText;
  final String? localImagePath; // <-- NEW: Stores the real photo path

  MedicalCase({
    required this.id,
    required this.anomalyType,
    required this.condition,
    required this.probability,
    required this.urgency,
    required this.badgeColor,
    required this.focusZone,
    this.notes = '', 
    required this.litTitle,
    required this.litText,
    this.localImagePath, // <-- NEW
  });
}