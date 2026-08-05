#!/bin/sh
# to activate dependencies
# conda activate frogs@5.1.0

if [ -d test ]
then
	rm -r test/*
else
	mkdir test
fi 

./phyloseq_alpha_diversity.py --phyloseq-rdata data/data.Rdata \
	--var-exp EnvType --alpha-measures Observed Chao1 Shannon  \
	--log-file test/phylo_alpha.log --html test/phylo_alpha.nb.html --output-alpha-tsv test/phylo_alpha.tsv --debug
