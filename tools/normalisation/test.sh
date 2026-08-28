#!/bin/bash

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
 --input-biom data/non_chimera_500sp.biom2 \
 --input-fasta data/non_chimera_500sp.fasta \
 --output-biom test/test_aff_N1000.biom \
 --output-fasta test/test_aff_N1000.fasta \
 --html test/summary_N1000.html \
 --log-file test/log_N1000.txt

echo "by min depth"
./normalisation.py \
 --sampling-by-min \
 --input-biom data/non_chimera_500sp.biom2 \
 --input-fasta data/non_chimera_500sp.fasta \
 --output-biom test/test_aff_bymin.biom \
 --output-fasta test/test_aff_bymin.fasta \
 --html test/summary_bymin.html \
 --log-file test/log_bymin.txt
