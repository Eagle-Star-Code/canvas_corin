import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String userName;
  final VoidCallback? onLogout;

  const CustomAppBar({
    Key? key,
    required this.userName,
    this.onLogout,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      // automaticallyImplyLeading: false,
      title: Row(
        children: [
          Text(
            userName,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
      actions: [
        // IconButton(
        //   onPressed: onLogout ?? () {}, // fallback kosong
        //   icon: Icon(Icons.logout, color: MyTheme.medium_grey),
        // ),
      ],
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);
}
