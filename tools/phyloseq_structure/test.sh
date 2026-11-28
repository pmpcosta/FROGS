#!/bin/sh
# to activate dependencies
# conda activate frogs_stat@5.2.0

if [ -d test ]
then
  rm -r test/*
else
  mkdir test
fi 

./phyloseq_structure.py \
     --phyloseq-rdata data/data.Rdata \
     --var-exp EnvType \
     --ordination-method MDS \
     --beta-distance-matrix data/Unifrac.tsv \
     --html test/phylo_structure.nb.html \
     --log-file test/phylo_structure.log