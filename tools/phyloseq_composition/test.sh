#!/bin/sh
# to activate dependencies
# conda activate frogs_stat@5.2.0

if [ -d test ]
then
	rm -r test/*
else
	mkdir test
fi 
 ./phyloseq_composition.py --phyloseq-rdata data/data.Rdata \
	--var-exp EnvType --taxa-rank-1 Kingdom --taxa-set-1 Bacteria --taxa-rank-2 Phylum --number-of-taxa 9 \
	--log-file test/phylo_compo.log --html test/phylo_compo.nb.html
