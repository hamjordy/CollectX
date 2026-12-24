// Flutter 3.50 flags the stable Material library import as deprecated.
// Keep the supported Color API while the SDK migration path is clarified.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

/// Shared Dark Luxury palette used by the CollectX app and feature screens.
abstract final class CollectXColors {
  static const midnight = Color(0xFF090A10);
  static const anthracite = Color(0xFF191A27);
  static const purple = Color(0xFF963EFF);
  static const cyan = Color(0xFF00D9FF);
  static const gold = Color(0xFFD6B15E);
  static const white = Color(0xFFF1F1F6);
  static const muted = Color(0xFF9293A5);
}
