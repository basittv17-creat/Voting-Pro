import 'package:flutter/material.dart';

/// A separate row in the captured image, outside the editable artwork.
class PosterSignature extends StatelessWidget {
  const PosterSignature({super.key});

  static const double ratio = 8;

  @override
  Widget build(BuildContext context) {
    return const AspectRatio(
      aspectRatio: ratio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff060606), Color(0xff191713), Color(0xff060606)],
          ),
          border: Border.symmetric(
            horizontal: BorderSide(color: Color(0xffc99c51)),
          ),
        ),
        child: FractionallySizedBox(
          widthFactor: .92,
          heightFactor: .88,
          child: FittedBox(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'یہ پوسٹر '),
                  TextSpan(
                    text: '\u2066Voting Pro\u2069',
                    style: TextStyle(
                      fontFamily: 'RobotoLocal',
                      color: Color(0xffffe69e),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: ' سے بنایا گیا ہے'),
                ],
              ),
              style: TextStyle(
                fontFamily: 'NotoNaskhArabic',
                fontSize: 40,
                fontWeight: FontWeight.w600,
                color: Color(0xffffd37a),
              ),
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ),
    );
  }
}
