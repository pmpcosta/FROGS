#!/bin/bash

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
fi

# Blast and RDP taxonomy are auto-detected from the BIOM metadata
echo "# Affiliation report"
./affiliation_report.py \
  --input-biom data/set500_B_affiliation.biom \
  --html test/affiliations_metrics.html \
  --log-file test/log.txt \
  --rarefaction-ranks Family Genus Species
