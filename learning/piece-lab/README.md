# Piece Lab

Open [Piece Lab](index.html) directly from disk. The Lab and Sets tabs use game axes
(+Y down, a positive AB turn maps (a,b) to (b,−a)). Lessons use textbook axes.
The Sets tab exports tet4d.piece-set.v1 files. Game import is future work.

Run the production exporter from a clean game commit and copy production_sets.json,
benchmark_results.json and provenance.json together into data/. Keep the educational
catalogue and set notes here. From this folder run `python3 build.py` and
`node --test tests/lab.test.mjs`. The builder verifies the snapshot hashes.
The offline edition needs only the generated page.
