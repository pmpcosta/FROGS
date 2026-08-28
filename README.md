<p align="center">
    <a href="http://frogs.inrae.fr/">
      <img src="FROGS.png" align="center" width="20%" style="display: block; margin: auto;"/>
    </a>
</p>
  <!-- Trois images en ligne -->
  <p align="center" style="display: flex; justify-content: center;">
    <img src="frogs-core.png" width="15%"/>
    <img src="frogs-stat.png" width="15%"/>
    <img src="frogs-func.png" width="15%"/>
  </p>

Visit our web site : http://frogs.inrae.fr/

[![Release](https://img.shields.io/badge/release-5.1.0-blue.svg)![Date](https://img.shields.io/badge/date-January%202026-red.svg)](https://github.com/geraldinepascal/FROGS-wrappers/releases) [<img src="https://cdn.icon-icons.com/icons2/70/PNG/512/deezer_14086.png" width="2%" style="display: block; margin: auto;"/>](https://www.deezer.com/fr/playlist/5233843102?utm_source=deezer&utm_content=playlist-5233843102&utm_term=18632989_1545296531&utm_medium=web)

# Description

FROGS is a CLI workflow designed to produce and analysis an ASV count matrix from high depth sequencing amplicon data.

FROGS-wrappers allow to add FROGS on a Galaxy instance. (see https://github.com/geraldinepascal/FROGS-wrappers)

This workflow is focused on:

- User-friendliness with lots of rich graphic outputs and the integration in Galaxy thanks to FROGS-wrappers.
- Dealing with **Illumina**, **Aviti**, **IonTorrent**, **454**, **PacBio** and **Oxford Nanopore** sequencing technology reads.
- Dealing of non overlapping pair of sequences from long amplicon like ITS, or RPB2.
- Accuracy with a clustering without global similarity threshold or a denoising process, the management of separated PCRs in the chimera removal step, and the management of multi-affiliations.
- Access to general statistics on microbial communities and differential abundance analysis.
- Prediction of functionnal annotation and metabolic pathways.
- Speed with fast algorithms parallelisation and easy to use.
- Scalability with algorithms designed to support the data growth.

# Table of content

* [Convenient input data](#convenient-input-data)
* [Installation](#installation)
  * [Tools dependencies](#tools-dependencies)
    * [Use PEAR as read pairs merging software in preprocess](#use-pear-as-read-pairs-merging-software-in-preprocess)
  * [FROGS and dependencies installation](#frogs-and-dependencies-installation)
    * [From bioconda](#from-bioconda)
    * [From source](#from-source)
  * [Check intallation](#check-intallation)
* [Memory and parallelisation advices](#memory-and-parallelisation-advices)
* [Download databanks](#download-databanks)
* [Troubleshooting](#troubleshooting)
  * [Abnormal increase memory consumption with CPU number](#abnormal-increase-memory-consumption-with-cpu-number)
  * [Abnormal threads consumption in RDPClassifier](#abnormal-threads-consumption-in-rdpclassifier)
* [License](#license)
* [Copyright](#copyright)
* [Citation](#citation)
* [Contact](#contact)

# Convenient input data

Legend for the next schemas:
```
.: Complete nucleic sequence
!: Region of interest
*: PCR primers
```
* Paired-end classical protocol:
In the paired-end protocol R1 and R2 may share a nucleic region. 
For example the amplicons on 16S V3-V4 regions can have a length between 350 and 500nt, with 2*300pb sequencing the overlap is between 250nt and 100nt. 
```
        From:                                    To:
         rDNA .........!!!!!!................    ......!!!!!!!!!!!!!!!!!!!.....
         Ampl      ****!!!!!!****                  ****!!!!!!!!!!!!!!!!!!!****
           R1      --------------                  --------------
           R2      --------------                               --------------
```



In any case, the maximum overlap between R1 and R2 can be the complete overlap.

The minimum authorized overlap between R1 and R2 is 10nt. With less, the overlap can be incorrect, it will be rejected or considered as non overlap reads.

* Single-end classical protocol:

```
        rDNA .........!!!!!!................
        Ampl      ****!!!!!!****
        Read      --------------

```

* Custom protocol
```
        rDNA .....!!!!!!!!!!!!!!............
        Ampl      ****!!!!!!****
        Read      --------------       
```

The amplicons can have a high length variability such as ITS.  The R1 and R2 can have different length.

# Installation

This FROGS repository is for command line user. If you want to install FROGS on Galaxy, please refer to [FROGS-wrappers](https://github.com/geraldinepascal/FROGS-wrappers).

## Tools dependencies

FROGS is written in Python 3 (with external numpy and Scipy libraries), uses also home-made scripts written in PERL5 and R 4.

FROGS relies on different specific tools for each of the analysis steps, that we regroupe in 3 different environment to facilitate maintenance and updates.

| FROGS Tools |Dependancy  | version tested |
| ----------- | :--------: | -------------: |
| Denoising and Remove_chimera | [vsearch](https://github.com/torognes/vsearch)                           | 2.31.0 |
| Denoising                    | [flash](https://sourceforge.net/projects/flashpage/files/) (optional)    | 1.2.11 |
| Denoising                    | [cutadapt](https://github.com/marcelm/cutadapt) (need to be >=2.8)       | 5.2   |
| Denoising                    | [swarm](https://github.com/torognes/swarm) (need to be >=2.1)            | 3.1.8  |
| Denoising                    | [DADA2](https://benjjneb.github.io/dada2/index.html)                     | 1.38.0 |
| ITSx                         | [ITSx](http://microbiology.se/software/itsx/)                            | 1.1.3  |
| Taxonomic_affiliation    | [NCBI BLAST+](http://blast.ncbi.nlm.nih.gov/Blast.cgi?PAGE_TYPE=BlastDocs&DOC_TYPE=Download)  | 2.17  |
| Taxonomic_affiliation    | [EMBOSS needleall](http://emboss.sourceforge.net/apps/release/6.6/emboss/apps/needleall.html) | 6.6.0 |
| Tree                          | [MAFFT](https://mafft.cbrc.jp/alignment/server/)                        | 7.526 |
| Tree                          | [Fasttree](http://www.microbesonline.org/fasttree/)                     | 2.2.0 |
| Tree             | [phangorn](https://cran.r-project.org/web/packages/phangorn/index.html)                                 | R 4.5.3 |
| FROGS CORE tools  | python (need >= 3.10 for compatibility with other dependencies )  | 3.12 |
| FROGS STAT phyloseq tools  | [phyloseq](https://joey711.github.io/phyloseq/)    | 1.54 |
| FROGS STAT DESeq tools  | [DESeq2](https://bioconductor.org/packages/release/bioc/html/DESeq2.html)   | 1.50.2 |
| FROGS STAT tools        | [plotly](https://plotly.com/r/), [rmarkdown](https://cran.r-project.org/web/packages/rmarkdown/index.html), [optparse](https://cran.r-project.org/web/packages/optparse/index.html), [calibrate](https://cran.r-project.org/web/packages/calibrate/index.html), [formattable](https://cran.r-project.org/web/packages/formattable/), [DT](https://cran.r-project.org/web/packages/DT/index.html), [gridExtra](https://cran.r-project.org/web/packages/gridExtra/index.html)                                 | R 4.5.3 |
| FROGS STAT tools                 | [pandoc](https://pandoc.org/)                                              | 3.10.2 |
| FROGS STAT tools  | python  | 3.12 |
| FROGS FUNC tools    | [PICRUSt2](https://github.com/picrust/picrust2/wiki)                       | 2.5.3 (R 4.5.2)|
| FROGS FUNC placeseqs   | [ete3](http://etetoolkit.org/)                                             | 3.1.3 |
| FROGS FUNC tools  | python (need == 3.9 )  | 3.9 |

### **Use PEAR as read pairs merging software in preprocess**

[PEAR](https://cme.h-its.org/exelixis/web/software/pear/) is one of the most effective software for read pairs merging, but as its license is not free for private use, we can not distribute it in FROGS.
If you work in an academic lab on a private Galaxy server, or if you have paid your license you can use PEAR in FROGS preprocess.
For that you need to:

- have PEAR in your PATH or in the FROGS libexec directory. We have tested PEAR 0.9.11 version.
- use `--merge-software pear` option in the preprocess.py command line

## FROGS and dependencies installation using conda

FROGS is available on bioconda (https://anaconda.org/bioconda/frogs).

To fully install FROGS and its dependencies, create 3 dedicated environment.

```
conda env create --name frogs_core@5.2.0 --file frogs-conda-requirements.yaml
# to use FROGS, first you need to activate your environment
conda activate frogs_core@5.2.0

conda env create --name frogs_stat@5.2.0 --file frogsstat-conda-requirements.yaml
# and then activate the environment
conda activate frogs_stat@5.2.0

conda env create --name frogs_func@5.2.0 --file frogsfunc-conda-requirements.yaml
# and then activate the environment
conda activate frogs_func@5.2.0
```

## Check intallation

To check your installation you can use test.sh files:

* FROGS Core
```
cd <conda_env_dir>/frogs_core@5.2.0/share/FROGS-5.2.0/test

conda activate frogs_core@5.2.0

sh test_frogs.sh <NB_CPU> <JAVA_MEM> <OUT_FOLDER>

conda deactivate
```

"Core" tools are performed on a small simulated dataset of one sample replicated three times.

This test executes the FROGS tools in command line mode.
Example:

```
(frogs@5.2.0) [user@computer:/home/frogs/miniforge3/envs/frogs_core@5.2.0/share/FROGS-5.2.0/test]$ sh test_frogs.sh 1 2 res
Step demultiplex Thu Aug 27 04:11:32 PM CEST 2026
Step reads_processing 16S vsearch swarm fastidious Thu Aug 27 04:11:34 PM CEST 2026:
Step reads_processing 16S vsearch swarm reads_processing and distance 3 Thu Aug 27 04:11:38 PM CEST 2026:
Step reads_processing: dada2 keep-unmerged Thu Aug 27 04:11:42 PM CEST 2026
Step reads_processing: preprocess only Thu Aug 27 04:11:59 PM CEST 2026
Step remove_chimera Thu Aug 27 04:12:00 PM CEST 2026
Step cluster_filters Thu Aug 27 04:12:01 PM CEST 2026
Step itsx Thu Aug 27 04:12:07 PM CEST 2026
Step taxonomic_affiliation Thu Aug 27 04:12:10 PM CEST 2026
Step affiliation_filters: masking mode Thu Aug 27 04:12:13 PM CEST 2026
Step affiliation_filters: deleted mode Thu Aug 27 04:12:14 PM CEST 2026
Step affiliation_postprocess Thu Aug 27 04:12:15 PM CEST 2026
Step normalisation fixe num-reads delete sample Thu Aug 27 04:12:15 PM CEST 2026
Step normalisation fixe min_sample Thu Aug 27 04:12:16 PM CEST 2026
Step normalisation fixe small num-readsThu Aug 27 04:12:17 PM CEST 2026
Step cluster_asv_report Thu Aug 27 04:12:17 PM CEST 2026
Step affiliation_report Thu Aug 27 04:12:17 PM CEST 2026
Step biom_to_tsv Thu Aug 27 04:12:17 PM CEST 2026
Step biom_to_stdBiom Thu Aug 27 04:12:18 PM CEST 2026
Step tsv_to_biom Thu Aug 27 04:12:18 PM CEST 2026
Step tree Thu Aug 27 04:12:18 PM CEST 2026
Le chargement a nécessité le package : ape
Completed with success
```

* FROGS Stat
```
cd <conda_env_dir>/frogs_stat@5.2.0/share/FROGS-5.2.0/test

conda activate frogs_stat@5.2.0

sh test_frogsstat.sh <OUT_FOLDER>

conda deactivate
```

"Statistical" tools are performed on an extract of the published results of [Chaillou et al, ISME 2014](https://doi.org/10.1038/ismej.2014.202)

This test executes the FROGS tools in command line mode.
Example:

```
(frogs_stat@5.2.0) [user@computer:/home/frogs/miniforge3/envs/frogs_stat@5.2.0/share/FROGS-5.2.0/test]$ sh test_frogsstat.sh res
Step phyloseq_import_data Thu Aug 27 04:17:23 PM CEST 2026
Step phyloseq_composition Thu Aug 27 04:17:48 PM CEST 2026
Step phyloseq_alpha_diversity Thu Aug 27 04:18:04 PM CEST 2026
Step phyloseq_beta_diversity Thu Aug 27 04:18:22 PM CEST 2026
Step phyloseq_structure Thu Aug 27 04:18:33 PM CEST 2026
Step phyloseq_clustering Thu Aug 27 04:18:45 PM CEST 2026
Step phyloseq_manova Thu Aug 27 04:18:55 PM CEST 2026
Step deseq2_preprocess ASV Thu Aug 27 04:19:04 PM CEST 2026
Step deseq2_preprocess Function Thu Aug 27 04:19:25 PM CEST 2026
Step deseq2_visualisation ASV Thu Aug 27 04:19:54 PM CEST 2026
Step deseq2_visualisation Function Thu Aug 27 04:20:13 PM CEST 2026
Completed with success

```
* FROGS Func

```
cd <conda_env_dir>/frogs_func@5.2.0/share/FROGS-5.2.0/test

conda activate frogs_func@5.2.0

sh test_frogsfunc.sh <NB_CPU> <OUT_FOLDER>

conda deactivate
```

This test executes the FROGSFUNC tools in command line mode.
Example:

```
(frogs_func@5.2.0) [user@computer:/home/frogs/miniforge3/envs/frogs_func@5.2.0/share/FROGS-5.2.0/test]$ sh test_frogsfunc.sh 1 res
Step frogsfunc_placeseqs Thu Aug 27 04:23:14 PM CEST 2026
Step frogsfunc_functions Thu Aug 27 04:23:53 PM CEST 2026
Step frogsfunc_pathways Thu Aug 27 04:25:03 PM CEST 2026
Completed with success
```


# Memory and parallelisation advices

If you have more than one CPU, it is recommended to increase the number of CPUs used by tools.
All the CPUs must be on the same computer/node.

|         Tool          | RAM per CPU | Minimal RAM | Configuration example |
| :-------------------: | :---------: | :---------: | :-------------------: |
|      Denoising       |     8Gb     |      10 Gb      |   12 CPUs and 96 GB   |
| ITSx / Remove_Chimera |     3Gb     |     5Gb     |   12 CPUs and 36 GB   |
|    Taxonomic_affiliation    |      -      |    20 Gb    |  30 CPUs and 300 GB   |



# Download databanks

Reference databanks are needed to filter contaminants, assign taxonomy to each ASV or filter ambiguities for hyper variable amplicon length.

We propose some databanks, that you simply need to download and extract.

Please take time to read individual README.txt and LICENCE.txt files.

* Assignation databank

  these databanks are formatted for NCBI Blast+ and RDP Classifier

  [available databases](http://genoweb.toulouse.inrae.fr/frogs_databanks/assignation/readme.txt) : http://genoweb.toulouse.inra.fr/frogs_databanks/assignation

* Contaminant databank

  these banks are formatted for NCBI Blast+

  http://genoweb.toulouse.inrae.fr/frogs_databanks/contaminants

* Hyper variable in length amplicon databank

  This is simply fasta file.

  http://genoweb.toulouse.inrae.fr/frogs_databanks/HVL

In addition, several default databases are used in FROGSFUNC steps by PICRUSt2.


# Troubleshooting
## Abnormal increase memory consumption with CPU number
With some old versions of glibc the virtual memory used by CPU is multiplicative.

| Nb CPUs | expected RAM consumtion | observed RAM consumption |
| :-----: | :---------------------: | :----------------------: |
|    1    |          1 Gb           |           1Gb            |
|    2    |          2 Gb           |          2*2 Gb          |
|    3    |          3 Gb           |          3*3 Gb          |
|    4    |          4 Gb           |          4*4 Gb          |


The parameters memory and CPU provided in examples take into account this problem.


# License
GNU GPL v3


# Copyright
2025 INRAE


# Citation

Depending on which type of amplicon you are working on (mergeable or unmergeable), please cite  one of the two FROGS publications:
* [*Escudie F., et al. Bioinformatics, 2018. FROGS: Find, Rapidly, OTUs with Galaxy Solution.*](https://doi.org/10.1093/bioinformatics/btx791)
* [*Bernard M., et al. Briefings in Bioinformatics, 2021. FROGS: a powerful tool to analyse the diversity of fungi with special management of internal transcribed spacers.*](https://doi.org/10.1093/bib/bbab318)

# Contact
frogs-support@inrae.fr
