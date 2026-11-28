#!/bin/sh
# to activate dependencies
# conda activate frogs_stat@5.2.0

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
else
    rm -r test/*
fi

# without normalisation and default ranks
mkdir -p test/
./phyloseq_import_data.py  \
	--normalisation \
	--input-biom data/chaillou.biom \
	--sample-metadata-tsv data/sample_data.tsv \
	--tree-nwk data/tree.nwk \
	--output-phyloseq-rdata test/phylo_import.Rdata --html test/phylo_import.nb.html --log-file test/phylo_import.log

# on unstandardized biom
./phyloseq_import_data.py  \
	--normalisation \
	--input-biom data/frogs.biom \
	--sample-metadata-tsv data/frogs_sample_data.tsv \
	--output-phyloseq-rdata test/frogs_import.Rdata --html test/frogs_import.nb.html --log-file test/frogs_import.log
