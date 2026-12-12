import 'package:flutter/material.dart';

const journeyBackground = Color(0xFFF5F7FC);
const journeyInk = Color(0xFF17203C);
const journeyMuted = Color(0xFF535F79);
const journeyBlue = Color(0xFF3148D8);
const journeyIndigo = Color(0xFF202B80);
const journeyMint = Color(0xFFC8F4DE);
const journeyBorder = Color(0xFFE3E8F4);

class JourneySurface extends StatelessWidget {
  const JourneySurface(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: journeyBorder),
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      );
}

class JourneyHeading extends StatelessWidget {
  const JourneyHeading(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                color: journeyInk,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              )),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(subtitle!,
                style: const TextStyle(
                    color: journeyMuted, fontSize: 14, height: 1.45)),
          ],
        ],
      );
}

class JourneyIcon extends StatelessWidget {
  const JourneyIcon(this.icon,
      {super.key,
      this.background = const Color(0xFFE9EDFC),
      this.foreground = journeyBlue});

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: foreground, size: 21),
      );
}
