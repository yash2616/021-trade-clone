import 'package:flutter/material.dart';

/// Brand colours and text styles shared by every screen.
const mint = Color(0xff6bf1c1);
const ink = Color(0xff211e4a);

/// Tabular figures keep columns of prices from jittering as they tick.
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
const section = TextStyle(
  fontSize: 11,
  letterSpacing: 1.2,
  fontWeight: FontWeight.w700,
);
const title = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w700,
  letterSpacing: -.3,
);
