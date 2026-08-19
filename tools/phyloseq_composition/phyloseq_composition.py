#!/usr/bin/env python3

__author__ = 'Ta Thi Ngan - SIGENAE/GABI & Maria Bernard - SIGENAE/GABI'
__copyright__ = 'Copyright (C) 2024 INRAE'
__license__ = 'GNU General Public License'
__email__ = 'frogs-support@inrae.fr'
__status__ = 'prod'

import os
import sys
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
LIBR_DIR, THEME_DIR = _env['LIBR_DIR'], _env['THEME_DIR']
##################################################################################################################################################
#
# COMMAND LINES
#
##################################################################################################################################################

class Rscript(Cmd):
    """
    @summary: Launch Rmarkdown script to present the composition of data with package phyloseq
    @see: http://rmarkdown.rstudio.com/ 
          https://joey711.github.io/phyloseq/
    @return: bar plot and composition plot in one html file.
    """
    def __init__(self, html, phyloseq, varExp,taxaRank1,taxaSet1,taxaRank2,numberOfTaxa, rmd_stderr):
        """
        @param html: [str] path to store resulting html file.
        @param phyloseq: [str] path to phyloseq object in RData file, the result of FROGS Phyloseq Import Data.
        @param varExp: [str] The experiment variable used to split plot.
        @param taxaRank1: [str] Taxonomic rank name to subset your data. 
        @param taxaSet1: [str] The taxon name among taxaRank1 to subset your data.
        @param taxaRank2: [str] The sub taxonomic rank name to aggregate your data.
        @param numberOfTaxa: [str] The number of the most abundant taxa to keep at level taxaRank2.
        @param rmd_stderr: [str] Path to temporary Rmarkdown stderr output file
        """ 
        rmd = os.path.join(CURRENT_DIR, "phyloseq_composition.Rmd")
        Cmd.__init__( self,
                      'Rscript',
                      'Run 1 code Rmarkdown',
                       '-e "rmarkdown::render(' + "'" + rmd + "',output_file='" + html + \
                       "', params=list(phyloseq='" + phyloseq + "', varExp='" + varExp + \
                       "',taxaRank1='" + taxaRank1 + "',taxaSet1='" + taxaSet1 + "',taxaRank2='" + taxaRank2 + \
                       "',numberOfTaxa=" + str(numberOfTaxa) + ", libdir ='" + LIBR_DIR + "', themedir ='" + THEME_DIR + "', version='"+ str(__version__) + "', tool='" + os.path.basename(__file__) + "'), intermediates_dir='" + os.path.dirname(html) + "')" + '" 2> ' + rmd_stderr,
                       "-e '(sessionInfo()[[1]][13])[[1]][1]; paste(\"Rmarkdown version: \",packageVersion(\"rmarkdown\")) ; library(phyloseq); paste(\"Phyloseq version: \",packageVersion(\"phyloseq\"))'")
    def get_version(self):
        """
        @summary: Returns the program version number.
        @return: [str] Version number if this is possible, otherwise this method return 'unknown'.
        """
        return Cmd.get_version(self, 'stdout')

##################################################################################################################################################
#
# MAIN
#
##################################################################################################################################################
    
if __name__ == "__main__":
   
    # Manage parameters
    parser = argparse.ArgumentParser( description='Present the composition of data with package phyloseq' )
    parser.add_argument( '--version', action='version', version=__version__ )
    parser.add_argument( '--debug', default=False, action='store_true', help="Keep temporary files to debug program. [Default: %(default)s]" )   
    
    parser.add_argument('--var-exp', type=str, required=True, help='The experiment variable used to split plot.' )
    parser.add_argument('--taxa-rank-1', type=str, required=True, help='Select taxonomic rank name to subset your data. [ex: Kingdom]' )
    parser.add_argument('--taxa-set-1', type=str ,nargs='*', required=True, help='Select taxon name among taxaRank1 to subset your data. [ex: Bacteria]' )
    parser.add_argument('--taxa-rank-2', type=str,required=True, help='Select sub taxonomic rank name to aggregate your data. [ex: Phylum]" ' )
    parser.add_argument('--number-of-taxa', type=int, required=True, help='The number of the most abundant taxa to keep at taxaRank2. [ex: 9]" ' )
  
    # Inputs
    group_input = parser.add_argument_group( 'Inputs' )
    group_input.add_argument('--phyloseq-rdata', required=True, default=None, help="The path of RData file containing a phyloseq object-the result of phyloseq_import.py. [Default: %(default)s]" )

    # output
    group_output = parser.add_argument_group( 'Outputs' )
    group_output.add_argument('--html', default='phyloseq_composition.nb.html', help="The HTML file containing the graphs. [Default: %(default)s]" )
    group_output.add_argument('--log-file', default=sys.stdout, help='This output file will contain several information on executed commands. [Default: stdout]')    
    args = parser.parse_args()
    prevent_shell_injections(args)   
    # Process 
    Logger.static_write(args.log_file, "## Application\nSoftware :" + sys.argv[0] + " (version : " + str(__version__) + ")\nCommand : " + " ".join(sys.argv) + "\n\n")
    html=os.path.abspath(args.html)
    phyloseq=os.path.abspath(args.phyloseq_rdata)
    taxaSet1=" ".join(args.taxa_set_1)

    try : 
        tmpFiles = TmpFiles(os.path.dirname(html))
        rmd_stderr = tmpFiles.add("rmarkdown.stderr")
        Rscript(html, phyloseq, args.var_exp, args.taxa_rank_1.strip(), str(taxaSet1.strip()), args.taxa_rank_2.strip(), args.number_of_taxa, rmd_stderr).submit( args.log_file )

    finally :
        if not args.debug:
            tmpFiles.deleteAll()
