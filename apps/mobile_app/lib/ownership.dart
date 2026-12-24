import 'package:material_ui/material_ui.dart';

import 'app_version.dart';

import 'design/tokens.dart';

import 'design/system/tokens.dart';
import 'app_identity.dart';

// The ownership notice, exactly as he wrote it, in one place so no surface can
// drift from it. His authorship rules come from the workbook and do not move:
// his name stays, and no other name appears anywhere as author or developer.
//
// The Arabic lines are right to left, the Latin line under them, and the name
// renders as written.
class Ownership {
  const Ownership._();

  // His credit line, character for character from his own workbook: the
  // honorific, his family name and his code, in his order, with the © where he
  // put it. Ours had a year we invented, no honorific, no family name and the ©
  // at the front, which shortened his own name on his own product.
  static const String copyrightAr =
      'جميع الحقوق محفوظة © م. عبدالرحمن ممدوح خلف — كود: 52022085';
  static const String productLine = '$kAppName · RC Design Suite';
  // The sole-developer claim is his rule and stays: no other name appears as
  // author or developer anywhere in the product.
  static const String developedByAr =
      'تطوير وتنفيذ: عبدالرحمن ممدوح، المطور الوحيد';

  /// The English line as it is written, always in Latin: a sheet that prints
  /// it inside a Latin style needs the Latin words, not the reader's language.
  static const String developedByEnLatin =
      'All Rights Reserved © Eng. Abdelrahman Mamdouh Khalaf — ID: 52022085';

  // The English line stays Latin and is not translated. Routing it through the
  // Arabic dictionary printed a second ownership line under the first one,
  // with his code word written differently: two credits that disagreed. His
  // line is in one place, [copyrightAr], and nothing restates it.
  static String get developedByEn => developedByEnLatin;

  /// The credit as the entry screen states it, in one line: his Arabic line
  /// with the sole-developer claim inside it, where it belongs, rather than as
  /// a line of its own underneath. The claim is his ("الشيت بتاعي و انا
  /// المطور الوحيد"), so it stays in the copyright sentence; [copyrightAr]
  /// remains the source for the name, the honorific and the code.
  static String get creditAr {
    const mark = ' — كود: ';
    final at = copyrightAr.indexOf(mark);
    if (at < 0) return copyrightAr;
    return '${copyrightAr.substring(0, at)} — المطور الوحيد$mark'
        '${copyrightAr.substring(at + mark.length)}';
  }

  /// The same credit in Latin, with the build at its end: when he sends a
  /// photograph of a defect, that number is how the build is named.
  static String get creditEn =>
      '$developedByEnLatin · v$kAppVersion ($kAppBuild)';

  /// The running build, so he can read the version off the screen and say
  /// which build a defect came from.
  static String get version => buildStamp;

  /// The same build in the two words that fit the home header. A string that
  /// ends in an ellipsis in the top corner of the first screen reads as an
  /// unfinished app, so the header shows the version and the build number and
  /// leaves the commit to the settings screen.
  static String get versionShort => buildStampShort;

  /// The block as one string, for a document footer or a text export.
  static String get plain =>
      '$copyrightAr\n$productLine\n$developedByAr\n$developedByEn';
}

/// The notice as a widget: Arabic right to left, the Latin line beneath.
class OwnershipNotice extends StatelessWidget {
  const OwnershipNotice({super.key, this.compact = false, this.onDark});

  final bool compact;

  /// Whether the surface behind it is dark. Null means ask the palette, so a
  /// credit line cannot go pale on a pale page because a caller forgot a flag.
  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final dark = onDark ?? (context.palette.ground.computeLuminance() < 0.5);
    final primary = dark ? const Color(0xFFE8EFF8) : p.textPrimary;
    final secondary = dark ? const Color(0xFF9FB3C8) : p.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            Ownership.copyrightAr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: compact ? 10 : 12.5,
              height: 1.5,
              color: primary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Ownership.productLine,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: compact ? 9.5 : 11.5,
            letterSpacing: 0.2,
            color: secondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Ownership.version,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: compact ? 9.5 : 11.5,
            letterSpacing: 0.2,
            color: secondary,
          ),
        ),
        const SizedBox(height: 6),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            Ownership.developedByAr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: compact ? 10 : 12.5,
              height: 1.5,
              color: primary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Ownership.developedByEn,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: compact ? 9.5 : 11.5,
            height: 1.45,
            color: secondary,
          ),
        ),
      ],
    );
  }
}

/// The About surface, reached from the settings gear.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: const Text(
          'About',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          Text(kAppName, style: Type.title(p)),
          const SizedBox(height: 2),
          Text('RC Design Suite · ECP 203 / 2025', style: Type.caption(p)),
          const SizedBox(height: Space.lg),
          Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: p.border),
            ),
            child: OwnershipNotice(),
          ),
          const SizedBox(height: Space.lg),
          Text(
            'The design engines in this app are built from the Egyptian code 2025 and checked against '
            'his own workbook. Every screen whose numbers are not the workbook\'s own evaluator says so.',
            style: Type.caption(p),
          ),
        ],
      ),
    );
  }
}
