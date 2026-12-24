import 'dart:typed_data';

import '../core/constants/store_specs.dart';
import '../models/mockup_screen.dart';

/// Off-screen renderer that captures a [MockupScreen] into store-sized PNG
/// bytes without exposing `BuildContext` to ViewModels (see ADR-0003).
abstract interface class ScreenCaptureService {
  Future<Uint8List> capturePng(MockupScreen screen, StoreTarget target);
}
