import 'package:flutter/material.dart';
import 'dart:ui';
import '../../../../main.dart';

class AgroAppBar extends StatelessWidget {
  final Widget cropSelector;
  final VoidCallback onLogout;

  const AgroAppBar({
    super.key,
    required this.cropSelector,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.6),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AGROSTREAM', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AgroColors.secondary)),
                  const Text('INTELLIGENT MONITORING', style: TextStyle(fontSize: 8, color: Colors.black26, fontWeight: FontWeight.bold)),
                ],
              ),
              Row(
                children: [
                  cropSelector,
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.logout, size: 20, color: AgroColors.secondary),
                    onPressed: onLogout,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
