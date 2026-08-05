#!/bin/sh
# to activate dependencies
# conda activate frogs@5.1.0

if [ -d test ]
then
  rm -r test/*
else
  mkdir test
fi 

./phyloseq_manova.py --phyloseq-rdata data/data.Rdata \
                   --var-exp "EnvType + FoodType" \
                   --beta-distance-matrix data/Unifrac.tsv \
                   --html test/phylo_manova.nb.html \
                   --log-file test/phylo_manova.log
