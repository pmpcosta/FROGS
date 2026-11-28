#!/bin/sh
# to activate dependencies
# conda activate frogs@5.2.0

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
else
    rm -r test
fi

##############
# FROGS_tree #
##############

# # arbre mafft
mkdir -p test/mafft
./tree.py --input-fasta data/sequences.fasta \
    --input-biom data/sequences.biom \
    --html test/mafft/summary.html \
    --output-tree test/mafft/frogs.nwk --log-file test/mafft/tree.log
