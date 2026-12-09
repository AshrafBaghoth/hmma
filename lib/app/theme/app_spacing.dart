import 'package:flutter/widgets.dart';

abstract class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double ms = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double section = 32;
  static const double major = 40;

  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets card = EdgeInsets.all(md);
}

abstract class AppRadius {
  static const Radius sm = Radius.circular(8);
  static const Radius md = Radius.circular(12);
  static const Radius lg = Radius.circular(16);
  static const Radius xl = Radius.circular(24);
  static const Radius full = Radius.circular(999);

  static const BorderRadius card = BorderRadius.all(lg);
  static const BorderRadius button = BorderRadius.all(md);
  static const BorderRadius pill = BorderRadius.all(full);
}
