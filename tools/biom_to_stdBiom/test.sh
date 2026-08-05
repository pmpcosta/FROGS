#!/bin/bash

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
fi

# BIOM without affiliation
./biom_to_stdBiom.py \
 --input-biom data/abundance.biom \
 --output-biom test/abundance.biom \
 --log-file test/abundance.log

# BIOM with affiliation
./biom_to_stdBiom.py \
 --input-biom data/affiliation.biom \
 --output-biom test/affiliation.biom \
 --output-metadata test/blast_informations.tsv \
 --log-file test/affiliation.log