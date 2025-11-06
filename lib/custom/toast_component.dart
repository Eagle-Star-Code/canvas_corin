import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ToastComponent {
  static showDialog(BuildContext context, String msg,
      {duration = 0, gravity = 0}) {
    // ToastContext().init(OneContext().context!);
    Fluttertoast.showToast(
      msg: msg,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.CENTER,
      backgroundColor: Colors.white,
      textColor: Colors.grey.shade400,
    );
  }
}
