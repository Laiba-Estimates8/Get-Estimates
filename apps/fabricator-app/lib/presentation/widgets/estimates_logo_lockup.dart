import 'package:flutter/material.dart';

class EstimatesLogoLockup extends StatelessWidget {
  const EstimatesLogoLockup({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(
              Icons.calculate_rounded,
              size: height * 0.52,
              color: const Color(0xFF4D9779),
            ),
            SizedBox(height: height * 0.02),
            Text(
              'ESTIMATES',
              style: TextStyle(
                fontSize: height * 0.21,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: const Color(0xFF1D1D1D),
                height: 1,
              ),
            ),
            SizedBox(height: height * 0.02),
            SizedBox(
              width: width,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'WHERE DECISIONS GET SMART',
                  style: TextStyle(
                    fontSize: height * 0.065,
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF262626),
                    height: 1,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
