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

# DESeq2 visualisation with ASV
echo ""
OUT=test/deseq2_asv
echo $OUT "DESeq2 asv abundances"
mkdir -p $OUT

# test on quantitative variables for ASV abundances
./deseq2_visualisation.py --phyloseq-rdata  data/phyloseq_ASV.Rdata --deseq-rdata data/EnvType_DESeq_ASV.Rdata \
                            --analysis-type ASV --var-exp EnvType --mod1 SaumonFume --mod2 DesLardons \
                            --log-file $OUT/deseq2_visualisation_EnvType_ASV.log \
                            --html $OUT/EnvType_DesLardons_SaumonFume_ASV.nb.html 

# DESeq2 visualisation with FUNC
echo ""
OUT=test/deseq2_func
echo $OUT "DESeq2 function abundances"
mkdir -p $OUT

./deseq2_visualisation.py --phyloseq-rdata  data/phyloseq_FUNC.Rdata --deseq-rdata data/EnvType_DESeq_FUNC.Rdata \
                            --analysis-type FUNCTION --var-exp EnvType --mod1 SaumonFume --mod2 DesLardons \
                            --output-ipath-over $OUT/deseq2_preprocess_EnvType_over_exp_FUNC.tsv --output-ipath-under $OUT/deseq2_preprocess_EnvType_under_exp_FUNC.tsv \
                            --log-file $OUT/deseq2_visualisation_EnvType_FUNC.log \
                            --html $OUT/EnvType_DesLardons_SaumonFume_FUNC.nb.html
