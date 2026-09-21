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

__author__ = 'Maria Bernard - SIGENAE/GABI'
__copyright__ = 'Copyright (C) 2025 INRAE'
__license__ = 'GNU General Public License'
__email__ = 'frogs-support@inrae.fr'
__status__ = 'prod'

import os
from frogsUtils import Cmd
from frogsBiom import BiomIO

#########################################################################################################
#           HTML report data : taxonomy tree / rarefaction / RDP bootstrap / Blast alignment
#########################################################################################################

class Rarefaction(Cmd):
    """
    @summary: Writes by sample the rarefaction data.
    """
    def __init__(self, in_biom, tmp_files_manager, taxonomy_tag, rarefaction_levels, seed=None):
        """
        @param in_biom: [str] The processed BIOM path.
        @param tmp_files_manager: [TmpFiles] Used to create/track the intermediate files.
        @param taxonomy_tag: [str] The metadata title for the taxonomy in BIOM file.
        @param rarefaction_levels: [list] The taxonomy level(s) used to evaluate diversity.
        @param seed: [int] Seed for the random number generator, to make the rarefaction reproducible.
        """
        # Step size management
        self.in_biom = in_biom
        step_size = self.get_step_size()
        # Out files management
        out_basename_pattern = "rarefaction_rank_##RANK##.tsv"
        out_files = list()
        out_files.append( tmp_files_manager.add(out_basename_pattern.replace('##RANK##', 'asv')) )

        for rank in rarefaction_levels:
            out_files.append( tmp_files_manager.add(out_basename_pattern.replace('##RANK##', str(rank))) )
        out_path_pattern = os.path.join( tmp_files_manager.tmp_dir, tmp_files_manager.prefix + "_" + out_basename_pattern )
        # Cmd
        Cmd.__init__( self,
                      'biomTools.py',
                      'Writes by sample the rarefaction data for rank(s) ' + ', '.join([str(lvl) for lvl in rarefaction_levels]) + '.',
                      'rarefaction --input-file ' + in_biom + ' --output-file-pattern ' + out_path_pattern + ' --taxonomy-key "' + taxonomy_tag + '" --step-size ' + str(step_size) + ' --ranks ' + ' '.join([str(lvl) for lvl in rarefaction_levels]) + (' --seed ' + str(seed) if seed is not None else ''),
                      '--version' )
        self.output_files = out_files

    def get_version(self):
        return Cmd.get_version(self, 'stdout').strip()

    def get_step_size(self, nb_step=35):
        """
        @summary: Returns the step size to obtain 'nb_step' steps or more in 3/4 of samples.
        @param nb_step: [int] The number of expected steps.
        @returns: [int] The step size.
        """
        counts = list()
        # Get the number of sequences by sample
        biom = BiomIO.from_json( self.in_biom )
        for sample_name in biom.get_samples_names():
            counts.append( biom.get_sample_count(sample_name) )
        del biom
        counts = sorted(counts)
        nb_samples = len(counts)
        # Finds the lower quartile number of sequences
        lower_quartile_idx = int(nb_samples/4)
        nb_seq = counts[lower_quartile_idx]
        # If lower quartile sample is empty
        if nb_seq == 0:
            idx = 1
            while (lower_quartile_idx + idx) < nb_samples and counts[lower_quartile_idx + idx] == 0:
                idx += 1
            if (lower_quartile_idx + idx) < nb_samples:
                nb_seq = counts[lower_quartile_idx + idx]
        step_size = int(nb_seq/nb_step)
        return max(1, step_size)


class TaxonomyTree(Cmd):
    """
    @summary: Produces a taxonomy tree with counts by sample in extended newick format.
    """
    def __init__(self, in_biom, taxonomy_tag, out_tree, out_ids):
        """
        @param in_biom: [str] The processed BIOM path.
        @param taxonomy_tag: [str] The metadata title for the taxonomy in BIOM file.
        @param out_tree: [str] Path to the enewick output.
        @param out_ids: [str] Path to the IDs/samples output.
        """
        # Cmd
        Cmd.__init__( self,
                      'biomTools.py',
                      'Produces a taxonomy tree with counts by sample.',
                      'treeCount --input-file ' + in_biom + ' --taxonomy-key "' + taxonomy_tag + '" --output-enewick ' + out_tree + ' --output-samples ' + out_ids,
                      '--version' )

    def get_version(self):
        return Cmd.get_version(self, 'stdout').strip()


def get_bootstrap_distrib( input_biom, bootstrap_tag, multiple_tag, taxonomic_ranks ):
    """
    @summary: Returns by taxonomic rank the count (seq and clstr) for the different bootstrap categories.
    @param input_biom: The path to the processed BIOM.
    @param bootstrap_tag: The metadata tag used in BIOM file to store the taxonomy bootstraps.
    @param multiple_tag: The metadata tag used in BIOM file to store the list of possible taxonomies.
    @param taxonomic_ranks: [list] The ordered ranks names used in the taxonomy (e.g. ["Kingdom", "Phylum", ...]).
    @returns: [dict] By taxonomic rank the count for the different bootstrap categories.
              Example:
                {
                    "Phylum":  {
                        "80":  { "clstr": 1,  "seq":100 },
                        "90":  { "clstr": 2,  "seq":400 },
                        "100": { "clstr": 50, "seq":20000 },
                    },
                    "Genus":{
                        "80": { "clstr": 1, "seq":100 },
                        "90": { "clstr": 2, "seq":400 },
                        "100":{ "clstr": 50, "seq":20000 },
                    }
                }
    """
    bootstrap_results = dict()

    biom = BiomIO.from_json( input_biom )
    for observation in biom.get_observations():
        observation_metadata = observation['metadata']
        bootstrap = None
        if multiple_tag is not None:
            if multiple_tag in observation_metadata and observation_metadata[multiple_tag] is not None and len(observation_metadata[multiple_tag]) > 0:
                bootstrap = observation_metadata[multiple_tag][0][bootstrap_tag]
        else:
            if bootstrap_tag in observation_metadata:
                bootstrap = observation_metadata[bootstrap_tag]
        if bootstrap is not None:
            for taxonomy_depth, rank_bootstrap in enumerate( bootstrap ):
                rank_bootstrap = rank_bootstrap * 100
                rank = taxonomic_ranks[taxonomy_depth]
                if rank not in bootstrap_results:
                    bootstrap_results[rank] = dict()
                if rank_bootstrap not in bootstrap_results[rank]:
                    bootstrap_results[rank][rank_bootstrap] = {
                        "clstr": 0,
                        "seq": 0
                    }
                bootstrap_results[rank][rank_bootstrap]["clstr"] += 1
                bootstrap_results[rank][rank_bootstrap]["seq"] += biom.get_observation_count( observation['id'] )
    del biom
    return bootstrap_results


def get_alignment_distrib( input_biom, identity_tag, coverage_tag, multiple_tag ):
    """
    @summary: Returns by taxonomic rank the count (seq and clstr) for the different identity/coverage.
    @param input_biom: The path to the processed BIOM.
    @param identity_tag: The metadata tag used in BIOM file to store the alignment identity.
    @param coverage_tag: The metadata tag used in BIOM file to store the alignment query coverage.
    @param multiple_tag: The metadata tag used in BIOM file to store the list of possible taxonomies.
    @returns: [list] By taxonomic rank the count for the different identity/coverage.
              Example:
                [
                    [100, 100, { "clstr": 53, "seq": 20500 }],
                    [99, 100, { "clstr": 35, "seq": 18000 }],
                    [90, 95, { "clstr": 1, "seq": 10 }],
                ]
    """
    biom = BiomIO.from_json( input_biom )
    aln_results = list()
    aln_results_hash = dict()
    for observation in biom.get_observations():
        observation_metadata = observation['metadata']
        identity = 0
        coverage = 0
        if multiple_tag is not None:
            if multiple_tag in observation_metadata and observation_metadata[multiple_tag] is not None and len(observation_metadata[multiple_tag]) > 0:
                identity = observation_metadata[multiple_tag][0][identity_tag]
                coverage = observation_metadata[multiple_tag][0][coverage_tag]
        else:
            if identity_tag in observation_metadata and coverage_tag in observation_metadata:
                identity = observation_metadata[identity_tag]
                coverage = observation_metadata[coverage_tag]
        if identity not in aln_results_hash:
            aln_results_hash[identity] = dict()
        if coverage not in aln_results_hash[identity]:
            aln_results_hash[identity][coverage] = {
                "clstr": 0,
                "seq": 0
            }
        aln_results_hash[identity][coverage]["clstr"] += 1
        aln_results_hash[identity][coverage]["seq"] += biom.get_observation_count( observation['id'] )
    for ident in list(aln_results_hash.keys()):
        for cover in list(aln_results_hash[ident].keys()):
            aln_results.append([
                ident,
                cover,
                aln_results_hash[ident][cover]
            ])
    del biom
    return aln_results


def get_taxonomy_report_data( output_biom, taxonomic_ranks, tmp_files_manager, log_file, seed=None, rarefaction_ranks=None ):
    """
    @summary: Computes, from the taxonomic metadata actually present in the BIOM file, all the
              data needed by the FROGS HTML reports to display the "Taxonomy Distribution"
              (taxonomy tree + rarefaction), "RDP Bootstrap Distribution" and "Blast Alignment
              metrics Distribution" tabs. Any tab whose underlying metadata is absent from the
              BIOM is reported as unavailable (None) so that the caller/template can skip it.
    @param output_biom: [str] The path to the processed BIOM.
    @param taxonomic_ranks: [list] The ordered ranks names used in the taxonomy (e.g. ["Domain", "Phylum", ...]).
    @param tmp_files_manager: [TmpFiles] Used to create/track the intermediate files.
    @param log_file: [str] Path to the log file (or stdout) given to the underlying Cmd.submit calls.
    @param seed: [int] Seed for the random number generator used by the rarefaction curves.
    @param rarefaction_ranks: [list] Subset of taxonomic_ranks to compute rarefaction curves for (performance/relevance choice). Defaults to the full taxonomic_ranks list.
    @return: [dict] {
                "is_rdp_tax": [bool],
                "is_blast_tax": [bool],
                "tree_distribution": [str|None] Newick tree with counts by sample,
                "samples_names": [list|None] Sample names ordered as referenced in the tree,
                "rarefaction": [dict|None] Rarefaction data by sample,
                "rarefaction_step_size": [int|None],
                "rarefaction_ranks": [list|None],
                "bootstrap_results": [dict|None] See get_bootstrap_distrib(),
                "aln_results": [list|None] See get_alignment_distrib()
             }
    """
    biom = BiomIO.from_json( output_biom )
    is_rdp_tax = biom.has_observation_metadata('rdp_taxonomy')
    is_blast_tax = biom.has_observation_metadata('blast_taxonomy')
    del biom

    results = {
        "is_rdp_tax": is_rdp_tax,
        "is_blast_tax": is_blast_tax,
        "tree_distribution": None,
        "samples_names": None,
        "rarefaction": None,
        "rarefaction_step_size": None,
        "rarefaction_ranks": None,
        "bootstrap_results": None,
        "aln_results": None
    }

    if is_rdp_tax:
        results["bootstrap_results"] = get_bootstrap_distrib( output_biom, "rdp_bootstrap", None, taxonomic_ranks )
    if is_blast_tax:
        results["aln_results"] = get_alignment_distrib( output_biom, "perc_identity", "perc_query_coverage", "blast_affiliations" )

    # Taxonomy tree / rarefaction need a single consensus taxonomy tag: prefer Blast (finer
    # consensus), fall back to RDP if Blast affiliation is not available.
    taxonomy_tag = "blast_taxonomy" if is_blast_tax else ("rdp_taxonomy" if is_rdp_tax else None)
    if taxonomy_tag is not None:
        used_rarefaction_ranks = rarefaction_ranks if rarefaction_ranks is not None else taxonomic_ranks
        tax_depth = [taxonomic_ranks.index(rank) for rank in used_rarefaction_ranks]
        rarefaction_cmd = Rarefaction( output_biom, tmp_files_manager, taxonomy_tag, tax_depth, seed )
        rarefaction_cmd.submit( log_file )
        rarefaction_files = rarefaction_cmd.output_files
        # Put ASVs rarefaction file at the end, after species
        rarefaction_files.append( rarefaction_files.pop(0) )
        rarefaction_ranks = list(used_rarefaction_ranks) + ['ASVs']

        tree_count_file = tmp_files_manager.add( "taxCount.enewick" )
        tree_ids_file = tmp_files_manager.add( "taxCount_ids.tsv" )
        TaxonomyTree( output_biom, taxonomy_tag, tree_count_file, tree_ids_file ).submit( log_file )

        # Parse taxonomy tree
        FH_tree_count = open( tree_count_file )
        newick_tree = FH_tree_count.readline()
        FH_tree_count.close()
        ordered_samples_names = list()
        FH_tree_ids = open( tree_ids_file )
        for line in FH_tree_ids:
            id, sample_name = line.strip().split( "\t", 1 )
            ordered_samples_names.append( sample_name )
        FH_tree_ids.close()

        # Parse rarefaction data
        rarefaction_step_size = None
        rarefaction = None
        biom = BiomIO.from_json( output_biom )
        for rank_idx, current_file in enumerate(rarefaction_files):
            rank = rarefaction_ranks[rank_idx]
            FH_rarefaction = open( current_file )
            for line in FH_rarefaction:
                fields = list(map(str.strip, line.split("\t")))
                if line.startswith('#'):
                    samples = fields[1:]
                    if rarefaction is None:
                        rarefaction = dict()
                        for sample in samples:
                            rarefaction[sample] = dict()
                            rarefaction[sample]['nb_asv'] = len([ i for i in biom.get_sample_obs(sample) if i >0 ])
                            rarefaction[sample]['nb_seq'] = biom.get_sample_count( sample )
                    for sample in samples:
                        rarefaction[sample][rank] = list()
                else:
                    if rarefaction_step_size is None:
                        rarefaction_step_size = int(fields[0])
                    if rank not in rarefaction[sample]:
                        rarefaction[sample][rank] = list()
                    for idx, sample in enumerate(samples):
                        if fields[idx+1] != "":
                            rarefaction[sample][rank].append( int(fields[idx+1]) )
            FH_rarefaction.close()
        del biom

        results["tree_distribution"] = newick_tree
        results["samples_names"] = ordered_samples_names
        results["rarefaction"] = rarefaction
        results["rarefaction_step_size"] = rarefaction_step_size
        results["rarefaction_ranks"] = rarefaction_ranks

    return results
