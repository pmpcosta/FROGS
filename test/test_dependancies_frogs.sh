#!/bin/bash

nb_cpu=4
java_mem=2
out_dir=res_5.1_dep_update/
expected_dir=res_5.1.0
run_programs=true	## if true lance les python sinon, fait uniquement les comparatifs de résultats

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

echo "Step demultiplex `date`"
if $run_programs
then
demultiplex.py \
	--input-R1 data/formation_small.fastq.gz \
	--input-barcode data/formation.barcode.txt \
	--mismatches 1 --end both \
	--output-demultiplexed $out_dir/demultiplexed.tar.gz \
	--output-undemultiplexed $out_dir/undemultiplexed.tar.gz \
	--log-file $out_dir/demultiplex.log \
	--summary $out_dir/demultiplex_summary.txt 
	if [ $? -ne 0 ]
	then
		echo "Error in demultiplex" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/demultiplex_summary.txt $expected_dir/demultiplex_summary.txt 0
then
	echo -e "\tDifference in demultiplex: demultiplex_summary.txt " >&2
fi

echo "Step reads_processing : Vsearch & swarm `date`"


if $run_programs
then
reads_processing.py illumina \
   --process swarm --fastidious \
	 --min-amplicon-size 44 --max-amplicon-size 490 \
   --five-prim-primer GGCGVACGGGTGAGTAA --three-prim-primer GTGCCAGCNGCNGCGG \
   --R1-size 267 --R2-size 266 --merge-software vsearch \
   --nb-cpus $nb_cpu --mismatch-rate 0.15 \
	 --input-archive data/test_dataset.tar.gz \
	 --output-fasta $out_dir/01-reads_processing-swarm-vsearch.fasta \
	 --output-biom $out_dir/01-reads_processing-swarm-vsearch.biom \
	 --output-compo $out_dir/01-reads_processing-swarm-vsearch_compo.tsv \
	 --html $out_dir/01-reads_processing-swarm-vsearch.html \
	 --log-file $out_dir/01-reads_processing-swarm-vsearch.log 
	 
	if [ $? -ne 0 ]
	then
		echo "Error in densoising : Vsearch & Swarm" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/01-reads_processing-swarm-vsearch.fasta $expected_dir/01-reads_processing-swarm-vsearch.fasta 0
then
	echo -e "\tDifference in reads_processing, swarm & vsearch: 01-reads_processing-swarm-vsearch.fasta" >&2
fi

echo "Step reads_processing : dada2 keep-unmerged `date`"

if $run_programs
then
reads_processing.py illumina \
	--process dada2 --keep-unmerged \
	--input-archive data/verysmallITS.tar.gz \
	--min-amplicon-size 50 --max-amplicon-size 1000 --merge-software vsearch \
	--five-prim-primer TAGACTCGTCAHCGATGAAGAACGYRG --three-prim-primer GCATATCAATAAGCGSAGGAA \
	--R1-size 300 --R2-size 300 --nb-cpus $nb_cpu \
	--output-fasta $out_dir/01-reads_processing-dada2-clusters.fasta \
	--output-biom $out_dir/01-reads_processing-dada2-clusters.biom \
	--html $out_dir/01-reads_processing-dada2.html \
	--log-file $out_dir/01-reads_processing-dada2.log
	
	if [ $? -ne 0 ]
	then
		echo "Error in reads_processing : DADA2 & vsearch" >&2
		exit 1;
	fi
fi

 
if diff_line $out_dir/01-reads_processing-dada2-clusters.fasta $expected_dir/01-reads_processing-dada2-clusters.fasta 0
then
	echo -e "\tDifference in reads_processing dada2 & vsearch: 01-reads_processing-dada2-clusters.fasta" >&2
fi

if diff_size $out_dir/01-reads_processing-dada2-clusters.biom $expected_dir/01-reads_processing-dada2-clusters.biom 1
then
	echo -e "\tDifference in reads_processing dada2 & vsearch: 01-reads_processing-dada2-clusters.biom " >&2
fi

echo "Step remove_chimera `date`"

if $run_programs
then
remove_chimera.py \
	 --input-fasta $expected_dir/01-reads_processing-swarm-vsearch.fasta \
	 --input-biom $expected_dir/01-reads_processing-swarm-vsearch.biom \
   --output-fasta $out_dir/03-chimera.fasta \
   --output-biom $out_dir/03-chimera.biom \
   --html $out_dir/03-chimera.html \
   --log-file $out_dir/03-chimera.log \
   --nb-cpus $nb_cpu

	if [ $? -ne 0 ]
	then
		echo "Error in remove_chimera" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/03-chimera.fasta $expected_dir/03-chimera.fasta 0
then
	echo -e "\tDifference in remove_chimera: 03-chimera.fasta " >&2
fi

if diff_size $out_dir/03-chimera.biom $expected_dir/03-chimera.biom 0
then
	echo -e "\tDifference in remove_chimera: 03-chimera.biom " >&2
fi

if diff_line $out_dir/03-chimera.html $expected_dir/03-chimera.html 0
then
	echo -e "\tDifference in remove_chimera: 03-chimera.html " >&2
fi

echo "Step cluster filters `date`"

if $run_programs
then
cluster_filters.py \
	--min-abundance 0.00005 \
	--min-sample-presence 3 \
	--contaminant data/phi.fa \
	--nb-cpus $nb_cpu \
	--input-biom $expected_dir/03-chimera.biom \
	--input-fasta $expected_dir/03-chimera.fasta \
	--replicate-tsv data/replicates_file.tsv \
	--min-replicate-presence 0.5 \
	--output-fasta $out_dir/04-filters.fasta \
	--output-biom $out_dir/04-filters.biom \
	--excluded $out_dir/04-filters.excluded \
	--html $out_dir/04-filters.html \
	--log-file $out_dir/04-filters.log 

	if [ $? -ne 0 ]
	then
		echo "Error in filters" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/04-filters.fasta $expected_dir/04-filters.fasta 0
then
	echo -e "\tDifference in cluster_filters : 04-filters.fasta " >&2
fi

if diff_size $out_dir/04-filters.biom $expected_dir/04-filters.biom 0
then
	echo -e "\tDifference in cluster_filters : 04-filters.biom" >&2
fi

if diff_line $out_dir/04-filters.excluded $expected_dir/04-filters.excluded 0
then
	echo -e "\tDifference in cluster_filters : 04-filters.excluded " >&2
fi

if diff_line $out_dir/04-filters.html $expected_dir/04-filters.html 0
then
	echo -e "\tDifference in cluster_filters : 04-filters.html " >&2
fi

echo "Step ITSx `date`"
if $run_programs
then
itsx.py \
	--input-fasta $expected_dir/04-filters.fasta \
	--input-biom $expected_dir/04-filters.biom \
	--region ITS1 --nb-cpus $nb_cpu \
	--output-biom $out_dir/05-itsx.biom \
	--html $out_dir/05-itsx.html \
	--log-file $out_dir/05-itsx.log \
	--output-fasta $out_dir/05-itsx.fasta \
	--output-removed-sequences $out_dir/05-itsx-excluded.fasta

	if [ $? -ne 0 ]
	then
		echo "Error in ITSx" >&2
		exit 1;
	fi
fi

if diff_size $out_dir/05-itsx.biom $expected_dir/05-itsx.biom 0
then
	echo -e "\tDifference in ITSx : 05-itsx.biom " >&2
fi

if diff_line $out_dir/05-itsx.fasta $expected_dir/05-itsx.fasta 0
then
	echo -e "\tDifference in ITSx : 05-itsx.fasta " >&2
fi

if diff_line $out_dir/05-itsx-excluded.fasta $expected_dir/05-itsx-excluded.fasta 0
then
	echo -e "\tDifference in ITSx : 05-itsx-excluded.fasta " >&2
fi

if diff_line $out_dir/05-itsx.html $expected_dir/05-itsx.html 0
then
	echo -e "\tDifference in ITSx : 05-itsx.html " >&2
fi

echo "Step taxonomic_affiliation `date`"

if $run_programs
then
taxonomic_affiliation.py \
	 --reference data/ITS1.rdp.fasta \
	 --input-fasta $expected_dir/04-filters.fasta \
	 --input-biom $expected_dir/04-filters.biom \
	 --output-biom $out_dir/06-affiliation.biom \
	 --html $out_dir/06-affiliation.html \
	 --log-file $out_dir/06-affiliation.log \
	 --nb-cpus $nb_cpu --java-mem $java_mem \
	 --rdp

	if [ $? -ne 0 ]
	then
		echo "Error in taxonomic affiliation" >&2
		exit 1;
	fi
fi

if diff_size $out_dir/06-affiliation.biom $expected_dir/06-affiliation.biom 0
then
	echo -e "\tDifference in taxonomic_affiliation :06-affiliation.biom " >&2
fi

# random sampling for rarefaction curve and sometime boostrap changes
if diff_line $out_dir/06-affiliation.html $expected_dir/06-affiliation.html 2
then
	echo -e "\tDifference in taxonomic_affiliation :06-affiliation.html " >&2
fi

echo "Step affiliation_filters: masking mode `date`"

if $run_programs
then
affiliation_filters.py \
	--input-biom $expected_dir/06-affiliation.biom \
	--input-fasta $expected_dir/04-filters.fasta \
	--output-biom $out_dir/07-affiliation_masked.biom \
	--html $out_dir/07-affiliation_masked.html \
	--impacted $out_dir/07-impacted_ASV_masked.tsv \
	--impacted-multihit $out_dir/07-impacted_ASV_masked_multihit.tsv \
	--log-file $out_dir/07-affiliation_filter_maskMode.log \
	--min-blast-length 150 \
	--min-blast-identity 100 \
	--min-blast-coverage 100 \
	--max-blast-evalue 1e-150 \
	--ignore-blast-taxa "g__Sarcodon" "s__Trichoderma" \
	--mask \
	--taxonomic-ranks Domain Phylum Class Order Family Genus Species # this is the default value of this option

	if [ $? -ne 0 ]
	then
		echo "Error in affiliation_filters" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/07-impacted_ASV_masked.tsv $expected_dir/07-impacted_ASV_masked.tsv 0
then
	echo -e "\tDifference in affiliation_filters, mask mode :07-impacted_ASV_masked.tsv" >&2
fi

# random sampling for rarefaction curve
if diff_line $out_dir/07-affiliation_masked.html $expected_dir/07-affiliation_masked.html 1
then
	echo -e "\tDifference in affiliation_filters, mask mode :07-affiliation_masked.html" >&2
fi

if diff_line $out_dir/07-impacted_ASV_masked_multihit.tsv $expected_dir/07-impacted_ASV_masked_multihit.tsv 0
then
	echo -e "\tDifference in affiliation_filters, mask mode :07-impacted_ASV_masked_multihit.tsv" >&2
fi

if diff_size $out_dir/07-affiliation_masked.biom $expected_dir/07-affiliation_masked.biom 0
then
	echo -e "\tDifference in affiliation_filters, mask mode :07-affiliation_masked.biom" >&2
fi

echo "Step affiliation_filter: deleted mode `date`"

if $run_programs
then
affiliation_filters.py \
	--input-biom $expected_dir/06-affiliation.biom \
	--input-fasta $expected_dir/04-filters.fasta \
	--output-biom $out_dir/07-affiliation_deleted.biom \
	--output-fasta $out_dir/07-affiliation_deleted.fasta \
	--html $out_dir/07-affiliation_deleted.html \
	--impacted $out_dir/07-impacted_ASV_deleted.tsv \
	--impacted-multihit $out_dir/07-impacted_ASV_deleted_multihit.tsv \
	--log-file $out_dir/07-affiliation_filter_delMode.log \
	--min-blast-length 150 \
	--min-blast-identity 100 \
	--min-blast-coverage 100 \
	--max-blast-evalue 1e-150 \
	--ignore-blast-taxa "g__Sarcodon" "s__Trichoderma" \
	--delete \
	--taxonomic-ranks Domain Phylum Class Order Family Genus Species # this is the default value of this option

	if [ $? -ne 0 ]
	then
		echo "Error in affiliation_filter" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/07-impacted_ASV_deleted.tsv $expected_dir/07-impacted_ASV_deleted.tsv 0
then
	echo -e "\tDifference in affiliation_filters, delete mode :07-impacted_ASV_deleted.tsv" >&2
fi

if diff_line $out_dir/07-affiliation_deleted.html $expected_dir/07-affiliation_deleted.html 0
then
	echo -e "\tDifference in affiliation_filters, delete mode :07-affiliation_deleted.html" >&2
fi

if diff_line $out_dir/07-impacted_ASV_deleted_multihit.tsv $expected_dir/07-impacted_ASV_deleted_multihit.tsv 0
then
	echo -e "\tDifference in affiliation_filters, delete mode :07-impacted_ASV_deleted_multihit.tsv" >&2
fi

if diff_size $out_dir/07-affiliation_deleted.biom $expected_dir/07-affiliation_deleted.biom 0
then
	echo -e "\tDifference in affiliation_filters, delete mode :07-affiliation_deleted.biom" >&2
fi

if diff_line $out_dir/07-affiliation_deleted.fasta $expected_dir/07-affiliation_deleted.fasta 0
then
	echo -e "\tDifference in affiliation_filters, delete mode :$out_dir/07-affiliation_deleted.fasta" >&2
fi

echo "Step affiliation_postprocess `date`"

if $run_programs
then
affiliation_postprocess.py \
	 --input-biom $expected_dir/06-affiliation.biom \
	 --input-fasta $expected_dir/04-filters.fasta \
	 --reference data/Unite_extract_ITS1.fasta \
	 --output-biom $out_dir/08-affiliation_postprocessed.biom \
	 --output-compo $out_dir/08-affiliation_postprocessed.compo.tsv \
	 --output-fasta $out_dir/08-affiliation_postprocessed.fasta \
	 --log-file $out_dir/08-affiliation_postprocessed.log

	if [ $? -ne 0 ]
	then
		echo "Error in affiliation_postprocess" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/08-affiliation_postprocessed.compo.tsv $expected_dir/08-affiliation_postprocessed.compo.tsv 0
then
	echo -e "\tDifference in affiliation_postprocess :08-affiliation_postprocessed.compo.tsv" >&2
fi	

if diff_size $out_dir/08-affiliation_postprocessed.biom $expected_dir/08-affiliation_postprocessed.biom 0
then
	echo -e "\tDifference in affiliation_postprocess :08-affiliation_postprocessed.biom" >&2
fi	

if diff_line $out_dir/08-affiliation_postprocessed.fasta $expected_dir/08-affiliation_postprocessed.fasta 0
then
	echo -e "\tDifference in affiliation_postprocess :08-affiliation_postprocessed.fasta" >&2
fi	

echo "Step normalisation `date`"

if $run_programs
then
normalisation.py \
	--num-reads 100 \
	--delete-samples \
	--input-biom $expected_dir/08-affiliation_postprocessed.biom \
	--input-fasta $expected_dir/08-affiliation_postprocessed.fasta \
	--output-biom $out_dir/09-normalisation.biom \
	--output-fasta $out_dir/09-normalisation.fasta \
	--html $out_dir/09-normalisation.html \
	--log-file $out_dir/09-normalisation.log

	if [ $? -ne 0 ]
	then
		echo "Error in normalisation" >&2
		exit 1;
	fi
fi


# random sampling for rarefaction curve 
if diff_line $out_dir/09-normalisation.fasta $expected_dir/09-normalisation.fasta 5
then
	echo -e "\tDifference in normalisation : 09-normalisation.fasta" >&2
fi

if diff_size $out_dir/09-normalisation.biom $expected_dir/09-normalisation.biom 0
then
	echo -e "\tDifference in normalisation : 09-normalisation.biom" >&2
fi

if diff_line $out_dir/09-normalisation.html $expected_dir/09-normalisation.html 0
then
	echo -e "\tDifference in normalisation : 09-normalisation.html" >&2
fi

if diff_size $out_dir/09-normalisation.html $expected_dir/09-normalisation.html 0
then
	echo -e "\tDifference in normalisation : 09-normalisation.html" >&2
fi

echo "Step clusters_stat `date`"

if $run_programs
then
cluster_asv_report.py \
	 --input-biom $expected_dir/09-normalisation.biom \
	 --html $out_dir/10-clusters-asv-report.html \
	 --log-file $out_dir/10-clusters-asv-report.log

	if [ $? -ne 0 ]
	then
		echo "Error in cluster_asv_report" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/10-clusters-asv-report.html $expected_dir/10-clusters-asv-report.html 0
then
	echo -e "\tDifference in cluster_asv_report : 10-clusters-asv-report.html" >&2
fi

echo "Step affiliation_report `date`"

if $run_programs
then
affiliation_report.py \
	--input-biom $expected_dir/09-normalisation.biom \
	--html $out_dir/11-affiliation_report.html \
	--log-file $out_dir/11-affiliation_report.log \
	--tax-consensus-tag "blast_taxonomy" \
	--identity-tag "perc_identity" \
	--coverage-tag "perc_query_coverage" \
	--multiple-tag "blast_affiliations" \
	--rarefaction-ranks Family Genus Species \
	--taxonomic-ranks Domain Phylum Class Order Family Genus Species # this is the default value of this option

	if [ $? -ne 0 ]
	then
		echo "Error in affiliation_report" >&2
		exit 1;
	fi
fi

# random sampling for rarefaction curve
if diff_line $out_dir/11-affiliation_report.html $expected_dir/11-affiliation_report.html 1
then
	echo -e "\tDifference in nb diff affiliations_stat : 11-affiliation_report.html" >&2
fi

if diff_size $out_dir/11-affiliation_report.html $expected_dir/11-affiliation_report.html 10
then
	echo -e "\tDifference in size affiliations_stat : 11-affiliation_report.html" >&2
fi

echo "Step biom_to_tsv `date`"

if $run_programs
then
biom_to_tsv.py \
	 --input-biom $expected_dir/09-normalisation.biom \
	 --input-fasta $expected_dir/09-normalisation.fasta \
	 --output-tsv $out_dir/12-biom2tsv.tsv \
	 --output-multi-affi $out_dir/12-biom2tsv-affiliation_multihit.tsv \
	 --log-file $out_dir/12-biom2tsv.log

	if [ $? -ne 0 ]
	then
		echo "Error in biom_to_tsv" >&2
		exit 1;
	fi
fi

if diff_line $out_dir/12-biom2tsv.tsv $expected_dir/12-biom2tsv.tsv 0
then
	echo -e "\tDifference in biom_to_tsv : 12-biom2tsv.tsv" >&2
fi

if diff_line $out_dir/12-biom2tsv-affiliation_multihit.tsv $expected_dir/12-biom2tsv-affiliation_multihit.tsv 0
then
	echo -e "\tDifference in biom_to_tsv : 12-affiliation_multihit.tsv" >&2
fi

echo "Step biom_to_stdBiom `date`"

if $run_programs
then
biom_to_stdBiom.py \
	 --input-biom $expected_dir/09-normalisation.biom \
	 --output-biom $out_dir/13-affiliation_std.biom \
	 --output-metadata $out_dir/13-affiliation_multihit.tsv \
	 --log-file $out_dir/13-biom2stdbiom.log

	if [ $? -ne 0 ]
	then
		echo "Error in biom_to_stdBiom" >&2
		exit 1;
	fi
fi

if diff_size $out_dir/13-affiliation_std.biom $expected_dir/13-affiliation_std.biom 0
then
	echo -e "\tDifference in biom_to_stdBiom: 13-affiliation_std.biom" >&2
fi

if diff_line $out_dir/13-affiliation_multihit.tsv $expected_dir/13-affiliation_multihit.tsv 0
then
	echo -e "\tDifference in biom_to_stdBiom: 13-affiliation_multihit.tsv " >&2
fi

echo "Step tsv_to_biom `date`"

if $run_programs
then
tsv_to_biom.py \
	 --input-tsv $expected_dir/12-biom2tsv.tsv \
	 --input-multi-affi $expected_dir/12-biom2tsv-affiliation_multihit.tsv \
	 --output-biom $out_dir/14-tsv2biom.biom \
	 --output-fasta $out_dir/14-tsv2biom.fasta \
	 --log-file $out_dir/14-tsv2biom.log 

	if [ $? -ne 0 ]
	then
		echo "Error in tsv_to_biom" >&2
		exit 1;
	fi
fi

if diff_size $out_dir/14-tsv2biom.biom $expected_dir/14-tsv2biom.biom 0
then
	echo -e "\tDifference in tsv_to_biom : 14-tsv2biom.biom" >&2
fi

if diff_line $out_dir/14-tsv2biom.fasta $expected_dir/14-tsv2biom.fasta 0
then
	echo -e "\tDifference in tsv_to_biom : 14-tsv2biom.fasta" >&2
fi

echo "Step tree : mafft `date`"

if $run_programs
then
# use only one cpu for reproductive results
tree.py \
	 --input-fasta $expected_dir/04-filters.fasta \
	 --input-biom $expected_dir/06-affiliation.biom \
	 --output-tree $out_dir/15-tree-mafft.nwk \
	 --html $out_dir/15-tree-mafft.html \
	 --log-file $out_dir/15-tree-mafft.log

	if [ $? -ne 0 ]
	then
		echo "Error in tree : mafft" >&2
		exit 1;
	fi
fi

if diff_size $out_dir/15-tree-mafft.nwk $expected_dir/15-tree-mafft.nwk 10
then
	echo -e "\tDifference in tree : 15-tree-mafft.nwk" >&2
fi

if diff_line $out_dir/15-tree-mafft.html $expected_dir/15-tree-mafft.html 1
then
	echo -e "\tDifference in number of line in tree : 15-tree-mafft.html" >&2
fi

if diff_size $out_dir/15-tree-mafft.html $expected_dir/15-tree-mafft.html 10
then
	echo -e "\tDifference in in size in tree : 15-tree-mafft.html" >&2
fi

echo "Completed with success"
