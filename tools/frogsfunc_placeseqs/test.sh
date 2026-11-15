#!/bin/bash
# to activate dependencies
# conda activate frogsfunc@5.1.0

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
fi

# 16S by default else precise --ref-dir and --input-marker-table
./frogsfunc_placeseqs.py \
    --input-fasta data/frogsfunc.fasta \
    --input-biom data/frogsfunc.biom \
    --nb-cpus 2 \
    --placement-tool sepp \
    --output-tree test/25-frogsfunc_placeseqs_tree.nwk \
    --excluded test/25-frogsfunc_placeseqs_excluded.txt \
    --output-fasta test/25-frogsfunc_placeseqs.fasta \
    --output-biom test/25-frogsfunc_placeseqs.biom \
    --closests-ref test/25-frogsfunc_placeseqs_closests_ref_sequences.txt \
    --output-marker-copy test/25-frogsfunc_marker_copy_per_asv.tsv \
    --html test/25-frogsfunc_placeseqs_summary.html \
    --log-file test/25-frogsfunc_placeseqs.log