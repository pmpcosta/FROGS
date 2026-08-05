#!/bin/bash

# Create output folder
if [ ! -d "test" ]
then
    mkdir test
fi

./cluster_asv_report.py --input-biom data/swarm.biom \
                   --html test/clusters_metrics.html \
                   --log-file test/log.txt
