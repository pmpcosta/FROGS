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

# DESeq2 preprocess with ASV abundances 
echo ""
OUT=test/deseq2_asv
echo $OUT "DESeq2 asv abundances"
mkdir -p $OUT

./deseq2_preprocess.py \
 --phyloseq-rdata data/data.Rdata \
 --analysis-type ASV \
 --log-file $OUT/deseq2_preprocess_ASV.log \
 --output-deseq-rdata $OUT/deseq2_preprocess_ASV.Rdata \
 --var-exp EnvType 


# DESeq2 preprocess with Function abundances 
echo ""
OUT=test/deseq2_func
echo $OUT "DESeq2 function abundances"
mkdir -p $OUT

./deseq2_preprocess.py \
 --sample-metadata-tsv data/chaillou.sample \
 --input-functions-abund data/frogsfunc_functions_unstrat_EC.tsv \
 --analysis-type FUNCTION \
 --log-file $OUT/deseq2_preprocess_func.log \
 --output-deseq-rdata $OUT/deseq2_preprocess_func.Rdata \
 --output-phyloseq-rdata $OUT/phyloseq_functions.Rdata \
 --var-exp EnvType 
