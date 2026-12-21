#!/usr/bin/env python3
#
# Copyright (C) 2014 INRA
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

__author__ = 'Maria Bernard - Sigenae AND Frederic Escudie - Plateforme bioinformatique Toulouse'
__copyright__ = 'Copyright (C) 2015 INRA'
__license__ = 'GNU General Public License'
__version__ = '2.3.0'
__email__ = 'frogs-support@inrae.fr'
__status__ = 'prod'

import os
import sys
import copy
import argparse

CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
LIB_DIR = os.path.abspath(os.path.join(os.path.dirname(CURRENT_DIR), "lib"))
sys.path.append(LIB_DIR)
if os.getenv('PYTHONPATH') is None: os.environ['PYTHONPATH'] = LIB_DIR
else: os.environ['PYTHONPATH'] = os.environ['PYTHONPATH'] + os.pathsep + LIB_DIR

from frogsBiom import BiomIO

##################################################################################################################################################
#
# FUNCTIONS
#
##################################################################################################################################################

def get_tax_consensus( taxonomies ):
    """
    @summary: Returns a consensus taxonomy from list of taxonomies.
    @param taxonomies: [list] The taxonomies to process. Each taxonomy is a list of rank taxon.
    @return: [list] The consensus taxonomy. The ambiguous ranks are replaced by "Multi-affiliation".
    @note:
        taxonomies = [ ["Bacteria", "Proteobacteria", "Gamma Proteobacteria", "Enterobacteriales"],
                       ["Bacteria", "Proteobacteria", "Beta Proteobacteria", "Methylophilales"] ]
        return = ["Bacteria", "Proteobacteria", "Multi-affiliation", "Multi-affiliation"]
    """
    consensus = list()
    # init with first taxonomy
    if len(taxonomies) != 0:
        consensus = copy.copy(taxonomies[0])
        # for last rank take as taxon only the 2 first terms (ex: Listeria monocytogenes FSL R2-503 = Listeria monocytogenes)
        # if len(consensus[-1].split(' ')) > 2:
        #     consensus[-1] = ' '.join(consensus[-1].split(' ')[:2])
    
    # compare with other taxonomies
    for curr_taxonomy in taxonomies[1:]:
        # for rank, taxon in enumerate(curr_taxonomy[:-1]):
        for rank, taxon in enumerate(curr_taxonomy):
            if consensus[rank] != "Multi-affiliation" and consensus[rank] != taxon:
                consensus[rank] = "Multi-affiliation"
        # for last rank take as taxon only the 2 first terms (ex: Listeria monocytogenes FSL R2-503 = Listeria monocytogenes)
        # rank +=1
        # taxon = ' '.join(curr_taxonomy[-1].split(' ')[:2])
        # if consensus[rank] != "Multi-affiliation" and consensus[rank] != taxon:
        #     consensus[rank] = "Multi-affiliation"

    # Clean case with same taxon name in different branches:
    #      with taxonomies = [["A", "B", "C"], ["A", "L", "C"]]
    #      consensus is ["A", "Multi-affiliation", "C"] but must be ["A", "Multi-affiliation", "Multi-affiliation"]
    ancestor = ""
    for rank in range(len(consensus)):
        if ancestor == "Multi-affiliation":
            consensus[rank] = "Multi-affiliation"
        ancestor = consensus[rank]
    return consensus

def get_tax_from_fasta( reference_file, needed_subjects=None ):
    """
    @summary: Returns taxonomies by sequence ID from a reference databank.
    @param reference_file: [str] Path to the fasta with taxonomy in sequences descriptions.
    @param needed_subjects: [set] Optional set of subject IDs to load; skips all other records when provided.
    @return: [dict] The taxonomies by sequence ID.
    @note: Fasta sequence header example : '>ADC62191 Bacteria; Proteobacteria; Gammaproteobacteria; Chromatiales; Chromatiaceae; Allochromatium.; Allochromatium vinosum DSM 180'
    """
    intern = sys.intern
    taxonomy_cache = {}
    taxonomy_by_seqid = {}
    with open(reference_file, "rt") as FH_ref:
        for line in FH_ref:
            if line.startswith('>'):
                parts = line[1:].strip().split(None, 1)  # Line example : '>ADC62191 Bacteria; Proteobacteria; Gammaproteobacteria; Chromatiales; Chromatiaceae; Allochromatium.; Allochromatium vinosum DSM 180'
                seq_id = parts[0]
                if needed_subjects is not None and seq_id not in needed_subjects:
                    continue
                desc = parts[1]
                if desc.endswith(';'):
                    desc = desc[:-1] # Removes last ';'
                tax_tuple = tuple(
                    intern(taxon.split('[id:')[0].strip())
                    for rank, taxon in enumerate(desc.split(";"))
                    if rank != 0 or taxon.split('[id:')[0].strip() != "Root"
                )
                cached = taxonomy_cache.get(tax_tuple)
                if cached is None:
                    cached = list(tax_tuple)
                    taxonomy_cache[tax_tuple] = cached
                taxonomy_by_seqid[intern(seq_id)] = cached
    return taxonomy_by_seqid

def get_rdp_affi( rdp_files ):
    """
    @summary: Returns taxonomies and bootstraps by query ID from a RDP result files.
    @param rdp_files: [list] Path to the RDP result files.
    @return: [dict] The taxonomies and bootstrap by sequence ID.
    """
    intern = sys.intern
    rdp_annot = dict()
    for current_rdp in rdp_files:
        with open(current_rdp) as FH_rdp:
            for line in FH_rdp:
                fields = line.strip().split("\t")
                cluster_id = fields[0]
                taxonomy = list()
                bootstraps = list()
                for idx in range(2, len(fields[2:])):
                    if (2 - idx) % 3 == 0 and fields[idx + 1] != "rootrank":
                        taxonomy.append(intern(fields[idx].split('[id:')[0].strip()))
                        bootstraps.append(float(fields[idx + 2]))
                rdp_annot[cluster_id] = {
                    'taxonomy': taxonomy,
                    'bootstrap': bootstraps,
                }
    return rdp_annot

def _parse_bests_blast_raw( blast_files ):
    """
    @summary: Streams BLAST outfmt 6 files, retaining only winning best-score hits per query
              and collecting the unique winning subject IDs.
    """
    intern = sys.intern
    raw_annot = dict()
    for current_blast in blast_files:
        with open(current_blast, "rt") as FH_blast:
            for line in FH_blast:
                parts = line.strip().split()
                query_id = parts[0].split(";")[0]
                score = float(parts[11])
                entry = raw_annot.get(query_id)
                if entry is None or entry['score'] < score:
                    entry = {
                        'score': score,
                        'hits': list(),
                    }
                    raw_annot[query_id] = entry
                if entry['score'] == score:  # select best HSP
                    subject_id = intern(parts[1])
                    aln_dict = {
                        'subject': subject_id,
                        'taxonomy': None,
                        'evalue': intern(parts[10]),
                        'aln_length': int(parts[3]),
                        'perc_identity': float(parts[2]),
                        # (end - start + 1) / qlen *100
                        'perc_query_coverage': (int(parts[7]) - int(parts[6]) + 1) / float(parts[12]) * 100,
                    }
                    if len(parts) > 13:
                        slen = float(parts[13])
                        if slen == 0:
                            perc_subject_coverage = 0
                        else:
                            perc_subject_coverage = (int(parts[7]) - int(parts[6]) + 1) / slen * 100
                        aln_dict['perc_subject_coverage'] = perc_subject_coverage
                    entry['hits'].append(aln_dict)
    needed_subjects = {
        hit['subject']
        for entry in raw_annot.values()
        for hit in entry['hits']
    }
    return raw_annot, needed_subjects

def _attach_taxonomies( raw_annot, taxonomy_by_subject ):
    """
    @summary: Attaches reference taxonomies and groups best HSPs by taxonomy in original
              BLAST encounter order (preserving exact output ordering).
    """
    blast_annot = dict()
    for query_id, entry in raw_annot.items():
        alignments = dict()
        for hit in entry['hits']:
            tax_list = taxonomy_by_subject[hit['subject']]
            hit['taxonomy'] = tax_list
            taxonomy = ';'.join(tax_list)
            if taxonomy not in alignments:
                alignments[taxonomy] = list()
            alignments[taxonomy].append(hit)
        blast_annot[query_id] = {
            'score': entry['score'],
            'alignments': alignments,
        }
    return blast_annot

def get_bests_blast_affi( blast_files, taxonomy_by_subject ):
    """
    @summary: Returns by query ID the blast metrics for the best HSP(s).
    @param blast_files: [list] Path to the blast 'outfmt 6' result files.
    @param taxonomy_by_subject: [dict] The taxonomies by subject sequence ID.
    @return: [dict] The blast metrics by sequence ID.
    """
    raw_annot, _ = _parse_bests_blast_raw( blast_files )
    return _attach_taxonomies( raw_annot, taxonomy_by_subject )

def aff_to_metadata(reference_file, biom_in, biom_out, blast_files=None, rdp_files=None):
    """
    @summary: Add taxonomy metadata on biom file from a blast result.
    @param reference_file: [str] The path to the reference file.
    @param biom_in: [str] The path to the Biom file to process.
    @param biom_out: [str] The path to the biom output file.
    @param blast_files: [list] the list of the path to the blast results in tabular format (outfmt 6 with NCBI Blast+).
    @param rdp_files: [list] the list of path to the RDPClassifier results.
    """
    # Retrieve blast clusters annotations (parse BLAST first so only winning reference taxonomies are loaded)
    cluster_blast_annot = dict()
    if blast_files is not None:
        raw_blast_annot, needed_subjects = _parse_bests_blast_raw( blast_files )
        if needed_subjects:
            taxonomy_by_reference = get_tax_from_fasta( reference_file, needed_subjects )
            cluster_blast_annot = _attach_taxonomies( raw_blast_annot, taxonomy_by_reference )
            del taxonomy_by_reference
        del raw_blast_annot, needed_subjects

    # Retrieve rdp clusters annotations
    cluster_rdp_annot = dict()
    if rdp_files is not None:
        cluster_rdp_annot = get_rdp_affi( rdp_files )

    # Add metadata to biom
    biom = BiomIO.from_json(biom_in)
    for cluster in biom.get_observations():
        cluster_id = cluster["id"]
        # Blast
        if blast_files is not None:
            blast_taxonomy = list()
            blast_affiliations = list()
            blast_entry = cluster_blast_annot.pop(cluster_id, None)
            if blast_entry is not None: # Current observation has a match
                alignments = blast_entry['alignments']
                blast_taxonomy = get_tax_consensus( [taxonomy.split(';') for taxonomy in alignments] )
                for taxonomy in alignments:
                    blast_affiliations.extend(alignments[taxonomy])
            biom.add_metadata( cluster_id, "blast_affiliations", blast_affiliations, "observation" )
            biom.add_metadata( cluster_id, "blast_taxonomy", blast_taxonomy, "observation" )
        # RDP
        if rdp_files is not None:
            rdp_taxonomy = list()
            rdp_bootstrap = list()
            rdp_entry = cluster_rdp_annot.pop(cluster_id, None)
            if rdp_entry is not None:
                rdp_taxonomy = rdp_entry['taxonomy']
                rdp_bootstrap = rdp_entry['bootstrap']
            biom.add_metadata(cluster_id, "rdp_taxonomy", rdp_taxonomy, "observation")
            biom.add_metadata(cluster_id, "rdp_bootstrap", rdp_bootstrap, "observation")
    del cluster_blast_annot, cluster_rdp_annot
    BiomIO.write(biom_out, biom)


##################################################################################################################################################
#
# MAIN
#
##################################################################################################################################################
if __name__ == "__main__":
    # Manage parameters
    parser = argparse.ArgumentParser( description='Add affiliation results from Blast and/or RDP to BIOM file.' )
    parser.add_argument( '-v', '--version', action='version', version=__version__ )

    group_input = parser.add_argument_group( 'Inputs' ) # Inputs
    group_input.add_argument('-f', '--reference', required=True, help='Preformated reference file (format: fasta).')
    group_input.add_argument( '-b', '--blast-file', nargs="*", default=None, required=False, help='Path to Blast output file.' )
    group_input.add_argument( '-r', '--rdp-file', nargs="*", default=None, required=False, help='Path to RDP Classifier output file.' )
    group_input.add_argument( '-i', '--biom-in', default=None, required=True, help='Path to abundance input file (format: BIOM).' )
    group_output = parser.add_argument_group( 'Outputs' ) # Outputs
    group_output.add_argument( '-o', '--biom-out', default=None, required=True, help='Path to abundance output file (format: BIOM).' )
    args = parser.parse_args()

    # Process
    if args.blast_file is None and args.rdp_file is None:
        raise_exception( Exception("\n\n#ERROR : at least one blast or one RDPClassifier output file is needed\n\n"))
    else:
        aff_to_metadata(args.reference, args.biom_in, args.biom_out, args.blast_file, args.rdp_file)
