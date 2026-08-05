#!/bin/bash

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
fi

# Without affiliation without sequences
./tsv_to_biom.py --input-tsv data/swarm_abundance.tsv \
				 --output-biom test/swarm_abundance.biom \
				 --log-file test/swarm_abundance.log

# Without affiliation without sequences (check error)
#./tsv_to_biom.py -t data/swarm_abundance.tsv \
#				 -b test/swarm_abundance.biom \
#				 -f test/swarm_abundance.fasta \
#				 --log-file test/swarm_abundance.log

# Without affiliation with sequences
./tsv_to_biom.py --input-tsv data/swarm_fasta_abundance.tsv \
				 --output-biom test/swarm_fasta_abundance.biom \
				 --output-fasta test/swarm_fasta_abundance.fasta \
				 --log-file test/swarm_fasta_abundance.log 

# With affiliation with sequences with multihit
./tsv_to_biom.py --input-tsv data/affiliation_modifie.tsv \
                 --input-multi-affi data/affiliation_multihit.tsv \
				 --output-biom test/affiliation.biom \
				 --output-fasta test/affiliation.fasta \
				 --log-file test/affiliation.log 
