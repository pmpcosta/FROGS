#!/bin/sh
# to activate dependencies
# conda activate frogs_stat@5.2.0

if [ -d test ]
then
  rm -r test/*
else
  mkdir test
fi 

./phyloseq_beta_diversity.py \
           --phyloseq-rdata data/data.Rdata \
           --var-exp EnvType \
           --beta-distance-methods bray unifrac euclidean \
           --matrix-outdir test \
           --html test/phylo_beta.nb.html \
           --log-file test/phylo_beta.log