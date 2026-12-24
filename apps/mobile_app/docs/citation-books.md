# The register's codes are per citation, not per file

**Decision, 24 December.** A file's row in `tool/citation-codes.txt` is the
default book for the citations inside it, and a citation may name its own book
inline: `ECP 201 8-7-3-2-3`. An inline book is checked against that book's own
register, and the page is required exactly as it is for a defaulted citation.

**Why it has to be per citation.** The seismic module cites two books in one
file, and it is not a mistake in the module: chapter 8 of ECP 201 (2012) is
where the seismic loads are, and 203 (2025) is where the detailing they carry
is - 6-8-2-1 p.6-81 sends the loads to 201 and keeps the confinement for itself,
and 3-2-1-1 gives the combination the forces enter. `lib/seismic_engine.dart`
cites 201 for every load number and 203 for four detailing clauses, and
`lib/seismic_card.dart` does the same at a smaller scale. One code per file
cannot say that, so the register either mislabels 73 load clauses as concrete
clauses or refuses to hold the file at all.

**What it is not.** It is not a second register in the code: the books already
have separate registers (`tool/citations.txt` for 203, `tool/citations-201.txt`
for 201), and this only says which register a given citation is checked against.
It is also not a default code for an unread number: a citation with no inline
book still takes the file's declared code, and a file with no row is still an
error rather than an inheritance.

**Order of landing.** This waits for `tool/citations-201.txt` to be on `train`
(the wind work's bundle). Until then the seismic files keep the code the
register gives them and the 201 numbers they cite are unlisted: a known debt,
recorded here rather than papered over by putting 201 numbers into the 203 list,
which would have made the concrete register read as if it had verified them.
