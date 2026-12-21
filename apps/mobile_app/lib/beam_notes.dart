// The beam note, taken from his own sheet and not paraphrased.
//
// Source: workbook build407, sheet "الكمرات Beams", cell A221, read out of the
// file itself. The sheet corrected this sentence on 21 December 2026: it used to
// say the 200 mm cap was not verified, and the cells have verified it since.
// An app that keeps printing the old sentence is quoting a sheet that no longer
// says it, so the text here is his, character for character, and a test pins it.
//
// It is long, and it is a note: it belongs where the beam's own checks are
// explained, not on a card a man reads at a glance.

const String kBeamShearNote = '''
ITEM ك FLOORS, printed 4-42. Vertical EC: the steel actually BUILT is judged, at the spacing BP, against A_v/(b s_v) >= 0.0030 mild / 0.0025 high strength, s_v <= 200, and the 4-56-h spacing requirement; a راجع means one of the three failed. Horizontal ED: the ratio AND the 200 mm cap are both checked, in ED8:ED91 and in FG8:FG91, against s_h = FF = FD/FE, where FD = PI()*d_bs^2/4 is the area of the specified stirrup bar (Inputs C43) and FE is the required A_h per mm; a required s_h above 200 mm returns FAIL with the value printed. Corrected 21 Dec 2026: this note said the cap was not verified, and the cells have verified it since ED and FG were written. GRADE BOUNDARY, stated not changed: item ك names 240 for the mild-steel value, this sheet switches at fys <= 420, so at fy 400 it asks 0.0030 where the clause asks 0.0025. Strict, but the boundary is this sheet's choice and not the code's, and the isolated Inputs block at C903 switches at 240, a second boundary on the same clause. b_h: Eq 4-56-g writes b_h for the horizontal, Eq 4-56-h writes plain b for the vertical, item ك writes plain b for both; b_h is not defined on these pages, so this sheet uses b in both and says so.
''';

/// Where the note came from, printed beside it so the citation is his too.
const String kBeamShearNoteSource = 'Beams!A221, build407';
