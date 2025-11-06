import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

class MyCustomScrollerBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.mouse,
        PointerDeviceKind.touch,
      };
}

// Tanpa ini, ListView, SingleChildScrollView, 
// dsb mungkin tidak bisa discroll pakai mouse di web/desktop.
// custom scroll behavior untuk memperbolehkan scroll 
// dengan mouse dan touchscreen.