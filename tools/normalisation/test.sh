#!/bin/bash

# to activate dependencies
# conda activate frogs@5.1.0

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
else
    rm test/*
fi

echo "up to 2000 reads"
./normalisation.py \
 --num-reads 2000 \
 --delete-samples \
 --input-biom data/non_chimera_500sp.biom \
 --input-fasta data/non_chimera_500sp.fasta \
 --output-biom test/test_no-aff_N2000.biom \
 --output-fasta test/test_no-aff_N2000.fasta \
 --html test/test_no-aff_N2000.html \
 --log-file test/test_no-aff_N2000.log

echo "by min depth"
./normalisation.py \
 --sampling-by-min \
 --input-biom data/non_chimera_500sp.biom \
 --input-fasta data/non_chimera_500sp.fasta \
 --output-biom test/test_no-aff_bymin.biom \
 --output-fasta test/test_no-aff_bymin.fasta \
 --html test/test_no-aff_bymin.html \
 --log-file test/test_no-aff_bymin.log