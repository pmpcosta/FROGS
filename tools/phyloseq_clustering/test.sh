#!/bin/sh
# to activate dependencies
# conda activate frogs_stat@5.2.0

if [ -d test ]
then
  rm -r test/*
else
  mkdir test
fi 

./phyloseq_clustering.py \
    --phyloseq-rdata data/data.Rdata \
    --var-exp EnvType \
    --beta-distance-matrix data/Unifrac.tsv \
    --html test/phylo_clustering.nb.html \
    --log-file test/phylo_clustering.log
