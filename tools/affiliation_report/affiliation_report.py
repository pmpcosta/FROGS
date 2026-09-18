#!/usr/bin/env python3

__author__ = 'Frédéric Escudié - Genotoul/MIAT & Maria Bernard - SIGENAE/GABI & Olivier Rué - Migale/MaIAGE'
__copyright__ = 'Copyright (C) 2025 INRAE'
__license__ = 'GNU General Public License'
__email__ = 'frogs-support@inrae.fr'
__status__ = 'prod'

import os
import sys
import json
import argparse

# Locate FROGS 'lib' (dev tree or deployed layout) then delegate every
# directory resolution (PATH, PYTHONPATH, BIN/LIB/LIBR/THEME/APP) to frogsUtils.
CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
for _lib in (os.path.join(os.path.dirname(CURRENT_DIR), "lib"),
             os.path.join(os.path.dirname(os.path.dirname(CURRENT_DIR)), "lib")):
    if os.path.isdir(_lib):
        sys.path.append(_lib)
        break

from frogsUtils import *
__version__ = FROGS_VERSION
_env = set_frogs_env(__file__)
THEME_DIR = _env['THEME_DIR']
from frogsBiom import BiomIO
from frogsSummaryUtils import get_taxonomy_report_data


##################################################################################################################################################
#
# FUNCTIONS
#
##################################################################################################################################################
def write_summary( summary_file, input_biom, taxonomy_data, args ):
    """
    @summary: Writes the summary of results.
    @param summary_file: [str] The output file.
    @param input_biom: [str] Path to the input BIOM.
    @param taxonomy_data: [dict] Taxonomy tree/rarefaction/RDP bootstrap/Blast alignment data, see get_taxonomy_report_data().
    @param args: The script arguments.
    """
    newick_tree = taxonomy_data["tree_distribution"]
    ordered_samples_names = taxonomy_data["samples_names"]
    rarefaction = taxonomy_data["rarefaction"]
    rarefaction_step_size = taxonomy_data["rarefaction_step_size"]
    rarefaction_ranks = taxonomy_data["rarefaction_ranks"]
    bootstrap_results = taxonomy_data["bootstrap_results"]
    aln_results = taxonomy_data["aln_results"]

    # Write
    FH_summary_tpl = open( os.path.join(CURRENT_DIR, "affiliation_report_tpl.html") )
    FH_summary_out = open( summary_file, "wt" )
    # Load shared JS
    with open(os.path.join(THEME_DIR, "js", "theme.js")) as f:
        theme_js = f.read()
    with open(os.path.join(THEME_DIR, "js", "utils.js")) as f:
        utils_js = f.read()
    # Load shared CSS
    with open(os.path.join(THEME_DIR, "css", "common.css")) as f:
        common_css = f.read()
    for line in FH_summary_tpl:
        if "###IMPORT_CSS###" in line:
            line = line.replace("###IMPORT_CSS###", f"<style type='text/css'>{common_css}</style>")
        elif "###IMPORT_JS_UTILS###" in line:
            # injection du JS inline
            line = line.replace("###IMPORT_JS_UTILS###", f"<script>\n{utils_js}</script>")
        elif "###IMPORT_JS_THEME###" in line:
            line = line.replace("###IMPORT_JS_THEME###", f"<script>\n{theme_js}</script>")
        if "###TAXONOMIC_RANKS###" in line:
            line = line.replace( "###TAXONOMIC_RANKS###", json.dumps(args.taxonomic_ranks) )
        elif "###SAMPLES_NAMES###" in line:
            line = line.replace( "###SAMPLES_NAMES###", json.dumps(ordered_samples_names) )
        elif "###TREE_DISTRIBUTION###" in line:
            line = line.replace( "###TREE_DISTRIBUTION###", json.dumps(newick_tree) )
        elif "###DATA_RAREFACTION###" in line:
            line = line.replace( "###DATA_RAREFACTION###", json.dumps(rarefaction) )
        elif "###RAREFACTION_STEP_SIZE###" in line:
            line = line.replace( "###RAREFACTION_STEP_SIZE###", json.dumps(rarefaction_step_size) )
        elif "###RAREFACTION_RANKS###" in line:
            line = line.replace( "###RAREFACTION_RANKS###", json.dumps(rarefaction_ranks) )
        elif "###ALIGNMENT_SCORES###" in line:
            line = line.replace( "###ALIGNMENT_SCORES###", json.dumps(aln_results) )
        elif "###BOOTSTRAP_SCORES###" in line:
            line = line.replace( "###BOOTSTRAP_SCORES###", json.dumps(bootstrap_results) )
        elif "###FROGS_VERSION###" in line:
            line = line.replace( "###FROGS_VERSION###", "\""+str(__version__)+"\"" )
        elif "###FROGS_TOOL###" in line:
            line = line.replace( "###FROGS_TOOL###", "\""+ os.path.basename(__file__)+"\"" )
        FH_summary_out.write( line )
    FH_summary_out.close()
    FH_summary_tpl.close()

def process( args ):
    tmp_files = TmpFiles( os.path.split(args.html)[0] )

    try:
        # Taxonomy tree, rarefaction, RDP bootstrap, Blast alignment metrics
        taxonomy_data = get_taxonomy_report_data( args.input_biom, args.taxonomic_ranks, tmp_files, args.log_file, args.seed, rarefaction_ranks=args.rarefaction_ranks )

        # Writes summary
        write_summary( args.html, args.input_biom, taxonomy_data, args )
    finally:
        if not args.debug:
            tmp_files.deleteAll()


##################################################################################################################################################
#
# MAIN
#
##################################################################################################################################################
if __name__ == '__main__':
    # Parameters
    parser = argparse.ArgumentParser(description='Produces several metrics describing ASVs based on their taxonomies and the quality of the affiliations.')
    parser.add_argument('--version', action='version', version=__version__ )
    parser.add_argument('--debug', default=False, action='store_true', help="Keep temporary files to debug program. [Default: %(default)s]" )
    
    parser.add_argument( '--taxonomic-ranks', nargs='*', default=["Domain", "Phylum", "Class", "Order", "Family", "Genus", "Species"], help='The ordered ranks levels used in the metadata taxonomy. [Default: %(default)s]' )
    parser.add_argument('--seed', type=int, default=20160125, help='Seed for the random number generator used by the rarefaction curves, to make them reproducible. [Default: %(default)s]')
    parser.add_argument( '--rarefaction-ranks', nargs='*', default=["Genus"], help='The ranks that will be evaluated in rarefaction. [Default: %(default)s]' )
    #     Inputs
    group_input = parser.add_argument_group( 'Inputs' )
    group_input.add_argument('--input-biom', required=True, help="The input abundance file (format: BIOM)." )
    #     Outputs
    group_output = parser.add_argument_group( 'Outputs' )
    group_output.add_argument('--html', default="affiliation_report.html", help="The HTML file containing the graphs. [Default: %(default)s]" )
    group_output.add_argument('--log-file', default=sys.stdout, help='The list of commands executed. [Default: stdout]' )
    args = parser.parse_args()
    prevent_shell_injections(args)

    Logger.static_write(args.log_file, "## Application\nSoftware: " + os.path.basename(sys.argv[0]) + " (version: " + str(__version__) + ")\nCommand: " + " ".join(sys.argv) + "\n\n")

    # Check parameters
        # check taxonomical rank intersection between rarefaction_ranks and all ranks
    for current_rank in args.rarefaction_ranks:
        if current_rank not in args.taxonomic_ranks: raise_exception( Exception( "\n\n#ERROR : '" + current_rank + "' is not in valid taxonomic ranks : " + ", ".join(args.taxonomic_ranks) + "\n\n"))
        # check the biom contains a FROGS taxonomic affiliation (Blast and/or RDP)
    biom = BiomIO.from_json( args.input_biom )
    if not biom.has_observation_metadata('blast_taxonomy') and not biom.has_observation_metadata('rdp_taxonomy'):
        raise_exception( Exception( "\n\n#ERROR : The BIOM file must contain a 'blast_taxonomy' and/or 'rdp_taxonomy' metadata (added by FROGS taxonomic_affiliation.py) to produce an affiliation report.\n\n" ))
    del biom

    # Process
    process( args )
