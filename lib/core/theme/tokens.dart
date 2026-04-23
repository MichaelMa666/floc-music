import 'package:flutter/material.dart';

/// iOS / Apple Music inspired design tokens.
/// Mirrors docs/floc-music (design export) light-mode palette.

const Color kAccent = Color(0xFFFF2D55);

const Color kBg = Color(0xFFFFFFFF);
const Color kBg2 = Color(0xFFF2F2F7);
const Color kChipBg = Color(0xFFEFEFF4);

const Color kTextPrimary = Color(0xFF000000);
const Color kTextSecondary = Color(0xFF8E8E93);
const Color kTextTertiary = Color(0xFFC7C7CC);

const Color kHair = Color(0xFFE5E5EA);
const Color kDanger = Color(0xFFFF3B30);
const Color kPressed = Color(0x0D000000);

/// Mini-player glass fill. Full frosted blur requires overlaying content,
/// which phase 2 will wire up; phase 1 renders this as a near-opaque tint.
const Color kGlassBg = Color(0xF2F8F8FA);

/// Full-player pastel background — accent mixed with white at 62% / 78%,
/// then warm near-white at the bottom. Matches docs/floc-music FullPlayer
/// bg = linear-gradient(180deg, tintDeep 0%, tint 45%, #f7f6f4 100%).
const Color kPlayerBgTop = Color(0xFFFFAFBE);    // mix(accent, #fff, 0.62)
const Color kPlayerBgMid = Color(0xFFFFD0D9);    // mix(accent, #fff, 0.78)
const Color kPlayerBgBottom = Color(0xFFF7F6F4); // warm near-white

class SourceStyle {
  final Color bg;
  final Color fg;
  const SourceStyle({required this.bg, required this.fg});
}

/// Source → pill colors. Keys are the `MusicSource.code` string (lowercase).
/// WY wasn't in the original design so we add a matching red (NetEase brand).
const Map<String, SourceStyle> kSourceStyles = {
  'kw': SourceStyle(bg: Color(0xFFE8F4FD), fg: Color(0xFF1890FF)),
  'kg': SourceStyle(bg: Color(0xFFE6F9F0), fg: Color(0xFF00B96B)),
  'tx': SourceStyle(bg: Color(0xFFFFF0E6), fg: Color(0xFFFF6900)),
  'mg': SourceStyle(bg: Color(0xFFF0E6FF), fg: Color(0xFF722ED1)),
  'wy': SourceStyle(bg: Color(0xFFFDEAEA), fg: Color(0xFFE53935)),
};
