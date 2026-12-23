// The combined footing's input cells, by the refs his sheet prints them at.
//
// These are the cells the bar schedule's combined footing element reads when a
// footing is designed from a file. The app no longer opens a workbook, so the
// element stands as SAMPLE INPUT; the refs are kept because they are the record
// of which cells a footing's input lives in, and the engine's own inputs are
// named after them.
//
//   C7 P1  C8 P2  C9 Lc  C10 column 1 along  C11 column 1 across
//   C12 column 2 along  C13 column 2 across  C14 gamma_f
//   C16 q_all  C17 E_soil  C18 K  C19 fcu  C20 fy  C21 gamma_c  C22 gamma_s
//   C23 E_c  C24 unit weight  C26 t  C27 B  C28 a1,max  C29 cover
//   C30 bottom bar  C31 top bar  C32 strap  C33 b_s  C34 h_s  C35 t_min

/// The sheet, by the name it carries in his file.
const String combinedFootingSheetName = 'قاعدة مشتركة Combined Footing';

/// The cells this reads, in the order the sheet prints them, with the sheet's
/// own English label beside each.
const Map<String, String> combinedFootingCells = {
  'C7': 'service load, column 1',
  'C8': 'service load, column 2',
  'C9': 'centre to centre along the length',
  'C10': 'column 1 size along the long direction',
  'C11': 'column 1 size across the width',
  'C12': 'column 2 size along the long direction',
  'C13': 'column 2 size across the width',
  'C14': 'ultimate / service',
  'C16': 'q_all',
  'C17': 'E_soil',
  'C18': 'K',
  'C19': 'fcu',
  'C20': 'fy',
  'C21': 'gamma_c',
  'C22': 'gamma_s',
  'C23': 'E_c',
  'C24': 'unit weight',
  'C26': 't',
  'C27': 'B',
  'C28': 'a1,max',
  'C29': 'cover',
  'C30': 'bottom bars',
  'C31': 'top bars',
  'C33': 'b_s',
  'C34': 'h_s',
  'C35': 't_min',
};

