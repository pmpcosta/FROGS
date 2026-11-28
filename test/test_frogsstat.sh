#!/bin/bash
out_dir=$1

# conda activate frogs_stat@XX


# Check parameters
if [ "$#" -ne 1 ]; then
    echo "ERROR: Illegal number of parameters." ;
    echo 'Command usage: test_frogsstat.sh <OUT_FOLDER>' ;
    exit 1 ;
fi

# Create output folder
if [ ! -d "$out_dir" ]
then
    mkdir $out_dir
fi

echo "Step phyloseq_import_data `date`"

phyloseq_import_data.py  \
 --input-biom data/chaillou.biom \
 --sample-metadata-tsv data/sample_metadata.tsv \
 --tree-nwk data/tree.nwk \
 --output-phyloseq-rdata $out_dir/16-phylo_import.Rdata \
 --html $out_dir/16-phylo_import.nb.html \
 --log-file $out_dir/16-phylo_import.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_import_data " >&2
	exit 1;
fi

echo "Step phyloseq_composition `date`"

phyloseq_composition.py  \
 --var-exp EnvType --taxa-rank-1 Kingdom --taxa-set-1 Bacteria --taxa-rank-2 Phylum --number-of-taxa 9 \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata \
 --html $out_dir/17-phylo_composition.nb.html \
 --log-file $out_dir/17-phylo_composition.log

 
if [ $? -ne 0 ]
then
	echo "Error in phyloseq_composition " >&2
	exit 1;
fi

echo "Step phyloseq_alpha_diversity `date`"

phyloseq_alpha_diversity.py  \
 --var-exp EnvType \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata --alpha-measures Observed Chao1 Shannon \
 --output-alpha-tsv $out_dir/18-phylo_alpha_div.tsv \
 --html $out_dir/18-phylo_alpha_div.nb.html \
 --log-file $out_dir/18-phylo_alpha_div.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_alpha_diversity " >&2
	exit 1;
fi

echo "Step phyloseq_beta_diversity `date`"

phyloseq_beta_diversity.py  \
 --var-exp EnvType --beta-distance-methods cc unifrac \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata \
 --matrix-outdir $out_dir \
 --html $out_dir/19-phylo_beta_div.nb.html \
 --log-file $out_dir/19-phylo_beta_div.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_beta_diversity " >&2
	exit 1;
fi

echo "Step phyloseq_structure `date`"

phyloseq_structure.py  \
 --var-exp EnvType --ordination-method MDS \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata --beta-distance-matrix $out_dir/unifrac.tsv \
 --html $out_dir/20-phylo_structure.nb.html \
 --log-file $out_dir/20-phylo_structure.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_structure " >&2
	exit 1;
fi

echo "Step phyloseq_clustering `date`"

phyloseq_clustering.py  \
 --var-exp EnvType \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata --beta-distance-matrix $out_dir/unifrac.tsv \
 --html $out_dir/21-phylo_clustering.nb.html \
 --log-file $out_dir/21-phylo_clustering.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_clustering " >&2
	exit 1;
fi

echo "Step phyloseq_manova `date`"

phyloseq_manova.py  \
 --var-exp EnvType \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata --beta-distance-matrix $out_dir/unifrac.tsv \
 --html $out_dir/22-phylo_manova.nb.html \
 --log-file $out_dir/22-phylo_manova.log

if [ $? -ne 0 ]
then
	echo "Error in phyloseq_manova " >&2
	exit 1;
fi

echo "Step deseq2_preprocess ASV `date`"

deseq2_preprocess.py \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata \
 --analysis-type ASV \
 --log-file $out_dir/23-deseq2_preprocess_asv.log \
 --output-deseq-rdata $out_dir/23-deseq2_preprocess_asv.Rdata \
 --var-exp EnvType

if [ $? -ne 0 ]
then
	echo "Error in deseq2_preprocess ASV " >&2
	exit 1;
fi

echo "Step deseq2_preprocess Function `date`"

deseq2_preprocess.py \
 --sample-metadata-tsv data/sample_metadata.tsv \
 --input-functions-abund data/frogsfunc_functions_unstrat_EC.tsv \
 --analysis FUNCTION \
 --log-file $out_dir/23-deseq2_preprocess_func.log \
 --output-deseq-rdata $out_dir/23-deseq2_preprocess_func.Rdata \
 --output-phyloseq-rdata $out_dir/23-phyloseq_functions.Rdata \
 --var-exp EnvType

if [ $? -ne 0 ]
then
	echo "Error in deseq2_preprocess Function " >&2
	exit 1;
fi

echo "Step deseq2_visualisation ASV `date`"

deseq2_visualisation.py \
 --phyloseq-rdata $out_dir/16-phylo_import.Rdata \
 --analysis-type ASV \
 --deseq-rdata $out_dir/23-deseq2_preprocess_asv.Rdata \
 --log-file $out_dir/24-deseq2_visualisation_asv.log \
 --html $out_dir/24-deseq2_visualisation_asv.nb.html \
 --var EnvType --mod1 BoeufHache --mod2 SaumonFume

if [ $? -ne 0 ]
then
	echo "Error in deseq2_visualisation ASV" >&2
	exit 1;
fi

echo "Step deseq2_visualisation Function `date`"

deseq2_visualisation.py \
 --phyloseq-rdata $out_dir/23-phyloseq_functions.Rdata\
 --analysis FUNCTION \
 --deseq-rdata $out_dir/23-deseq2_preprocess_func.Rdata \
 --log-file $out_dir/24-deseq2_visualisation_func.log \
 --html $out_dir/24-deseq2_visualisation_func.nb.html \
 --var EnvType --mod1 BoeufHache --mod2 SaumonFume

if [ $? -ne 0 ]
then
	echo "Error in deseq2_visualisation Function" >&2
	exit 1;
fi

echo "Completed with success"
