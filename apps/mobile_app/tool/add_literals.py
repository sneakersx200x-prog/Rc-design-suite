rows = [
    ('report/column_drawing_pdf.dart', '0.3528', '1',
     'unit: millimetres in one point (25.4 / 72), the conversion that turns the '
     'section printed scale back into the ratio a reader measures on paper'),
    ('report/stair_pdf.dart', '5', '1',
     'presentation: the detail of one step prints at 1:5, the ratio the sheet '
     'was set to so a 20 mm cover is 4 mm of paper; a drawing scale, not a '
     'design value'),
    ('report/stair_pdf.dart', '20', '1',
     'presentation: the room the ratio label needs at the foot of the detail '
     'cell, in points'),
    ('report/stair_pdf.dart', '0.3528', '2',
     'unit: millimetres in one point (25.4 / 72), used to snap a views scale to '
     'a ratio and to draw it at that ratio'),
    ('report/stair_pdf.dart', '0.3', '1',
     'presentation: the descender share of a labels height, used to decide '
     'whether two labels land on each other on the page'),
]
p = 'tool/engineering-literals.tsv'
s = open(p).read().rstrip('\n')
for f, l, places, src in rows:
    s += '\n' + '\t'.join([f, l, places, src])
open(p, 'w').write(s + '\n')
print('appended 5 rows')
