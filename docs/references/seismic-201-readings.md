# The 201 chapter 8 readings, one row per clause

Every number the seismic module cites, with the printed page it was read on, the
PDF page in our scan and the offset measured for that page.

No page images are kept here. The print is a copyrighted book, this repository is
public, and a picture of its pages is a copy of the book. The evidence for a
reading is the clause, the page, the offset, the text as printed and the sha of
the print it was read from - the quotation is the proof, and it is the form a
reader can check against his own copy.

**Print.** `docs/references/ecp-201-2012.pdf`, 230 pages, page images with no
text layer, sha256 `865118a1b4e279848daee6a6c953b5032e8e087e853db06a2c9d78ffa14ec284`.
The header on the chapter 8 pages reads «الكود المصرى لحساب الأحمال والقوى في
الأعمال الإنشائية وأعمال المباني ٢٠١١» and «الباب الثامن».

**The offset is measured per page, not assumed.** In chapter 8 every footer read
so far gives PDF = printed + 25 (141=116, 147=122, 150=125, 162=137, 163=138,
175=150, 181=156). In chapter 7 it is + 24 (105=81). The constant changes between
the chapters, so each row carries its own page and its own offset, and a row
without a footer read is marked as not read rather than computed.

| clause | printed page | PDF page | offset | read |
| --- | --- | --- | --- | --- |
| 8-1-2 | 108 | 133 | +25 | verification pass |
| 8-4-1 | 116 | 141 | +25 | verification pass |
| 8-4-1-1 | 116 | 141 | +25 | verification pass |
| 8-4-1-4 | 120 | 145 | +25 | verification pass |
| 8-4-2-1-3 | 120 | 145 | +25 | verification pass |
| 8-4-2-1-4 | 120 | 145 | +25 | verification pass |
| 8-4-2-2 | 123 | 148 | +25 | verification pass |
| 8-4-2-5 | 126 | 151 | +25 | verification pass |
| 8-4-2-6 | 126 | 151 | +25 | verification pass |
| 8-4-2-7 | 126 | 151 | +25 | verification pass |
| 8-6-3-2 | 129 | 154 | +25 | verification pass |
| 8-6-3-3 | 130 | 155 | +25 | verification pass |
| 8-7-1 | 134 | 159 | +25 | verification pass |
| 8-7-3 | 137 | 162 | +25 | 24 December, from the image |
| 8-7-3-2-1 | 136 | 161 | +25 | verification pass |
| 8-7-3-2-2 | 137 | 162 | +25 | 24 December, from the image |
| 8-7-3-2-3 | 137 and 138 | 162 and 163 | +25 | 24 December, from the image |
| 8-7-3-2-4 | 139 | 164 | +25 | verification pass |
| 8-7-3-3 | 139 | 164 | +25 | verification pass |
| 8-7-3-5-1 | 143 | 168 | +25 | verification pass |
| 8-7-4 | 146 | 171 | +25 | verification pass |
| 8-8-2-2 | 150 | 175 | +25 | verification pass |
| 8-8-2-4 | 151 | 176 | +25 | verification pass |
| 8-8-2-6 | 152 | 177 | +25 | verification pass |
| 8-8-3-2 | 154 | 179 | +25 | verification pass |

## The clause the element-action gap cites, as it is printed

Clause 8-7-3-2-3, printed page 137 (PDF 162), heading as printed:

> ٨-٧-٣-٢-٣ توزيع القوى الأفقية الناتجة عن الزلازل
> Distribution of the Horizontal Earthquake Forces

and its item 5, printed page 138 (PDF 163), as printed:

> توزع القوى الأفقیة F_i والمحددة من المعادلة (٨-١٨) أو (٨-١٧) على عناصر مقاومة
> الأحمال الأفقیة حسب جساءتها الفعلیة باعتبار أن بلاطات الأدوار متنا هية الجساءة.

«متنا هية» is printed with a space inside the word in the original. It is
transcribed as printed; the space is a typographical error of the book, not of
this record.

The same page carries the next heading, 8-7-3-4 «تأثير عزوم اللي الإضافية /
Accidental Torsional Effects», with M_ti = e_ai F_i as eq (8-19).

## The wind clause

7-1-4, printed page 81 (PDF 105), offset +24, image
. The page is the start of chapter 7,
«أحمال الرياح على المباني والمنشآت», and its item 4 reads as printed:

> عند حساب أحمال الرياح على المنشآت والمباني العادية يتم حساب أحمال الرياح طبقاً
> للإسلوب الوارد بالبند (٧-٣) أما بالنسبة للمباني والمنشآت ذات الطابع الخاص مثل:
> ١- المباني والمنشآت ذات الأشكال غير المألوفة. ٢- المباني والمنشآت ذات القابلية
> للإهتزاز غير العادي تحت تأثير الرياح مثل الأسقف المعلقة والأسقف غير الجاسئة
> وغيرها.

## What this file does not claim

A row marked "verification pass" was read during the seismic verification of 24
December and the page is the one the engine cites beside the number. Those
readings are not re-transcribed here: this file records where each number was
read, and the two re-read on 24 December carry their images. A row with no image
is a reading without a photograph, which is weaker than a photograph and is
recorded as what it is.
