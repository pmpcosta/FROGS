#!/bin/bash

out_dir=res_5.1_dep_update/
expected_dir=res_5.1.0
run_programs=true	## if true lance les python sinon, fait uniquement les comparatifs de résultats

# TO EXPLORE

# Step phyloseq_import_data Fri Aug 28 12:32:52 PM CEST 2026
# Step phyloseq_composition Fri Aug 28 12:33:10 PM CEST 2026
# Step phyloseq_alpha_diversity Fri Aug 28 12:33:23 PM CEST 2026
# Step phyloseq_beta_diversity Fri Aug 28 12:33:41 PM CEST 2026
# Step phyloseq_structure Fri Aug 28 12:33:51 PM CEST 2026
# Step phyloseq_clustering Fri Aug 28 12:34:03 PM CEST 2026
# -e 	Difference in phyloseq_clustering : 21-phylo_clustering.nb.html		==> différence sur la taille des images
# Step phyloseq_manova Fri Aug 28 12:34:12 PM CEST 2026
# -e 	Difference in phyloseq_manova : different statistical test result   ==> adonis() n'existe plus, seul adonis2() est disponible. Les résultats changent sur les R2
# Step deseq2_preprocess ASVFri Aug 28 12:34:20 PM CEST 2026
# Step deseq2_preprocess FunctionFri Aug 28 12:34:43 PM CEST 2026
# Step deseq2_visualisation ASVFri Aug 28 12:35:11 PM CEST 2026
# -e 	Difference in deseq2_visualisation : 24-deseq2_visualisation_asv.nb.html  ==> format de la table est un peu modifié mais pas les valeurs de test. la heatmap est dans un ordre différent.
# Step deseq2_visualisation FunctionFri Aug 28 12:35:27 PM CEST 2026
# Completed with success



## Create output folder
if [ ! -d "$out_dir" ]
then
  mkdir $out_dir
fi

diff_line() {
	sort $1 > /tmp/1_`basename $1`
	sort $2 > /tmp/2_`basename $2`
	n_diff=`sdiff -s /tmp/1_$(basename $1) /tmp/2_$(basename $2) | wc -l`
	rm /tmp/1_`basename $1` /tmp/2_`basename $2`
	if [ "$n_diff" -gt $3 ]; then true; else false; fi
}

diff_size() {
 	diff=`ls -l $1 $2 | awk '{if(a==""){a=$5}else{b=$5}}END{if(a<=b){print b-a}else{print a-b}}' `
	if [ "$diff" -gt $3 ];	then true; else false; fi
}

echo "Step phyloseq_import_data `date`"

if $run_programs
then
phyloseq_import_data.py \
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
fi

if diff_size $out_dir/16-phylo_import.Rdata $expected_dir/16-phylo_import.Rdata 5
then
	echo -e "\tDifference in size phyloseq_import_data : 16-phylo_import.Rdata" >&2
fi


echo "Step phyloseq_composition `date`"

if $run_programs
then
phyloseq_composition.py \
	 --var-exp EnvType --taxa-rank-1 Kingdom --taxa-set-1 Bacteria --taxa-rank-2 Phylum --number-of-taxa 9 \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata \
	 --html $out_dir/17-phylo_composition.nb.html \
	 --log-file $out_dir/17-phylo_composition.log

	 
	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_composition " >&2
		exit 1;
	fi
fi

grep Actinobacteria $out_dir/17-phylo_composition.nb.html | sed 's/},/},\n/g' > tmp
grep Actinobacteria $expected_dir/17-phylo_composition.nb.html | sed 's/},/},\n/g' > tmp2
if diff_line tmp tmp2 3
then
	echo -e "\tDifference in phyloseq_composition : 17-phylo_composition.nb.html" >&2
fi

rm tmp tmp2

echo "Step phyloseq_alpha_diversity `date`"

if $run_programs
then
phyloseq_alpha_diversity.py \
	 --var-exp EnvType \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata --alpha-measures Observed Chao1 Shannon \
	 --output-alpha-tsv $out_dir/18-phylo_alpha_div.tsv \
	 --html $out_dir/18-phylo_alpha_div.nb.html \
	 --log-file $out_dir/18-phylo_alpha_div.log

	 
	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_alpha_diversity " >&2
		exit 1;
	fi
fi

if diff_line $out_dir/18-phylo_alpha_div.tsv $expected_dir/18-phylo_alpha_div.tsv 0
then
	echo -e "\tDifference in phyloseq_alpha_diversity : 18-phylo_alpha_div.tsv" >&2
fi

echo "Step phyloseq_beta_diversity `date`"

if $run_programs
then
phyloseq_beta_diversity.py \
	 --var-exp EnvType --beta-distance-methods cc unifrac \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata \
	 --matrix-outdir $out_dir \
	 --html $out_dir/19-phylo_beta_div.nb.html \
	 --log-file $out_dir/19-phylo_beta_div.log
	 
	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_beta_diversity " >&2
		exit 1;
	fi
fi

if diff_line $out_dir/unifrac.tsv $expected_dir/unifrac.tsv 0
then
	echo -e "\tDifference in phyloseq_beta_diversity : unifrac.tsv" >&2
fi

echo "Step phyloseq_structure `date`"

if $run_programs
then
phyloseq_structure.py \
	 --var-exp EnvType --ordination-method MDS \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata --beta-distance-matrix $expected_dir/unifrac.tsv \
	 --html $out_dir/20-phylo_structure.nb.html \
	 --log-file $out_dir/20-phylo_structure.log

	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_structure " >&2
		exit 1;
	fi
fi

a=`grep Axis.1 $out_dir/20-phylo_structure.nb.html |sed 's/Axis.1/Axis.1\n/' | grep -v -m 1 'Axis.1' | sed 's/"/\n/' | head -n 1 |awk '{print $1}'`
b=`grep Axis.1 $expected_dir/20-phylo_structure.nb.html |sed 's/Axis.1/Axis.1\n/' | grep -v -m 1 'Axis.1' | sed 's/"/\n/' | head -n 1 |awk '{print $1}'`
if [ $a != $b ]
then
	echo -e "\tDiffrence in phylo_structure :sDiffrent Axis.1 contribution" >&2
fi

a=`grep Axis.2 $out_dir/20-phylo_structure.nb.html |sed 's/Axis.2/Axis.2\n/' | grep -v -m 1 'Axis.2' | sed 's/"/\n/' | head -n 1 |awk '{print $1}'`
b=`grep Axis.2 $expected_dir/20-phylo_structure.nb.html |sed 's/Axis.2/Axis.2\n/' | grep -v -m 1 'Axis.2' | sed 's/"/\n/' | head -n 1 |awk '{print $1}'`
if [ $a != $b ]
then
	echo -e "\tDifference in phylo_structure : Diffrent Axis.2 contribution" >&2
fi

echo "Step phyloseq_clustering `date`"

if $run_programs
then
phyloseq_clustering.py \
	 --var-exp EnvType \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata --beta-distance-matrix $expected_dir/unifrac.tsv \
	 --html $out_dir/21-phylo_clustering.nb.html \
	 --log-file $out_dir/21-phylo_clustering.log

	 
	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_clustering " >&2
		exit 1;
	fi
fi

if diff_line $out_dir/21-phylo_clustering.nb.html $expected_dir/21-phylo_clustering.nb.html 0
then
	echo -e "\tDifference in phyloseq_clustering : 21-phylo_clustering.nb.html" >&2
fi

echo "Step phyloseq_manova `date`"

if $run_programs
then
phyloseq_manova.py \
	 --var-exp EnvType \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata --beta-distance-matrix $expected_dir/unifrac.tsv \
	 --html $out_dir/22-phylo_manova.nb.html \
	 --log-file $out_dir/22-phylo_manova.log

	if [ $? -ne 0 ]
	then
		echo "Error in phyloseq_manova " >&2
		exit 1;
	fi
fi

a=`grep EnvType $out_dir/22-phylo_manova.nb.html |grep -v adonis |sed 's/\*//g'`
b=`grep EnvType $expected_dir/22-phylo_manova.nb.html |grep -v adonis |sed 's/\*//g'`

if [ "$a" != "$b" ]
then
	echo -e "\tDifference in phyloseq_manova : different statistical test result" >&2
fi

echo "Step deseq2_preprocess ASV`date`"

if $run_programs
then
deseq2_preprocess.py \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata \
	 --analysis-type ASV \
	 --log-file $out_dir/23-deseq2_preprocess_asv.log \
	 --output-deseq-rdata $out_dir/23-deseq2_preprocess_asv.Rdata \
	 --var EnvType

	if [ $? -ne 0 ]
	then
		echo "Error in deseq2_preprocess " >&2
		exit 1;
	fi
fi

if diff_line $out_dir/23-deseq2_preprocess_asv.Rdata $expected_dir/23-deseq2_preprocess_asv.Rdata 10
then
	echo -e "\tDifference in deseq2_preprocess : 23-deseq2_preprocess.Rdata " >&2
fi

echo "Step deseq2_preprocess Function`date`"
if $run_programs
then
deseq2_preprocess.py \
	 --sample-metadata-tsv data/sample_metadata.tsv \
	 --input-functions-abund data/frogsfunc_functions_unstrat_EC.tsv \
	 --analysis-type FUNCTION \
	 --log-file $out_dir/23-deseq2_preprocess_func.log \
	 --output-deseq-rdata $out_dir/23-deseq2_preprocess_func.Rdata \
	 --output-phyloseq-rdata $out_dir/23-phyloseq_functions.Rdata \
	 --var-exp EnvType

	if [ $? -ne 0 ]
	then
		echo "Error in deseq2_preprocess " >&2
		exit 1;
	fi
fi

if diff_line $out_dir/23-deseq2_preprocess_func.Rdata $expected_dir/23-deseq2_preprocess_func.Rdata 10
then
	echo -e "\tDifference in deseq2_preprocess : 23-deseq2_preprocess_func.Rdata " >&2
fi

echo "Step deseq2_visualisation ASV`date`"

if $run_programs
then
deseq2_visualisation.py \
	 --phyloseq-rdata $expected_dir/16-phylo_import.Rdata \
	 --analysis ASV \
	 --deseq-rdata $expected_dir/23-deseq2_preprocess_asv.Rdata \
	 --log-file $out_dir/24-deseq2_visualisation_asv.log \
	 --html $out_dir/24-deseq2_visualisation_asv.nb.html \
	 --var EnvType --mod1 BoeufHache --mod2 SaumonFume
	              

	if [ $? -ne 0 ]
	then
		echo "Error in deseq2_visualisation " >&2
		exit 1;
	fi
fi

if [ $? -ne 0 ]
then
	echo "Error in deseq2_visualisation " >&2
	exit 1;
fi

# récupérer les tableau CSV via la page HTML
# et faire sdiff
# dans les XML on teste les valeurs de otu_01582 avec des valeurs avec 3 décimales (des mises à jours de DESeq provoque des ajustements des valeurs ...)

grep otu_01582 $out_dir/24-deseq2_visualisation_asv.nb.html | sed 's/],/],\n/g' > /tmp/tmp
grep otu_01582 $expected_dir/24-deseq2_visualisation_asv.nb.html | sed 's/],/],\n/g' > /tmp/tmp1

if diff_line /tmp/tmp /tmp/tmp1 1
then
	echo -e "\tDifference in deseq2_visualisation : 24-deseq2_visualisation_asv.nb.html " >&2
fi

echo "Step deseq2_visualisation Function`date`"

if $run_programs
then
deseq2_visualisation.py \
	--phyloseq-rdata $expected_dir/23-phyloseq_functions.Rdata \
	--analysis FUNCTION \
	--deseq-rdata $expected_dir/23-deseq2_preprocess_func.Rdata \
	--log-file $out_dir/24-deseq2_visualisation_func.log \
	--html $out_dir/24-deseq2_visualisation_func.nb.html \
	--var EnvType --mod1 BoeufHache --mod2 SaumonFume

	if [ $? -ne 0 ]
		then
			echo "Error in deseq2_visualisation " >&2
			exit 1;
		fi
fi

grep "EC:1.3.1.76" $out_dir/24-deseq2_visualisation_func.nb.html | sed 's/],/],\n/g' > /tmp/tmp
grep "EC:1.3.1.76" $expected_dir/24-deseq2_visualisation_func.nb.html | sed 's/],/],\n/g' > /tmp/tmp1

if diff_line /tmp/tmp /tmp/tmp1 1
then
	echo -e "\tDifference in deseq2_visualisation : 24-deseq2_visualisation_func.nb.html " >&2
fi
rm /tmp/tmp /tmp/tmp1

echo "Completed with success"