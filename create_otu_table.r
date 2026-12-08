#!/bin/Rscript
# Install packages if needed
if (!require("dplyr")) install.packages("dplyr")
if (!require("tidyr")) install.packages("tidyr")
if (!require("stringr")) install.packages("stringr")
if (!require("textshape")) install.packages("textshape")
if (!require("readr")) install.packages("readr")
if (!require("optparse")) install.packages("optparse")

suppressMessages(library(dplyr))
suppressMessages(library(tidyr))
suppressMessages(library(stringr))
library(textshape)
library(readr)
library(optparse)

option_list = list(
    make_option(c("-i", "--input_file"), type = "character",
              help = "Path to the classifications file (CSV)"),
    make_option(c("-o", "--output_file"), type = "character",
              help = "directory in which to save output file"))

# Parse the command line arguments
args <- parse_args(OptionParser(option_list = option_list))

input <- args$input_file
output <- args$output_file

all_data <- read_csv(input, col_names=TRUE)

# Metabuli lineages mix GTDB (7 fixed ranks) and NCBI (many extra
# clade/no-rank/sub-rank levels) taxonomies, so the ranks we want never
# sit at a fixed position in the ";"-delimited string. Every segment
# carries its own rank-code prefix (d_, p_, c_, o_, f_, g_, s_ - and
# others like k_, r_, sf_, so_, sp_, -_ that we don't want), so extract
# by code instead of by position. This works uniformly across Archaea,
# Bacteria, Eukaryota and Viruses.
extract_rank <- function(lineage, code) {
    pattern <- paste0("(^|;)", code, "_([^;]*)")
    str_match(lineage, pattern)[, 3]
}

otu_table <- all_data %>%
    mutate(domain  = extract_rank(lineage, "d")) %>%
    mutate(phylum  = extract_rank(lineage, "p")) %>%
    mutate(class   = extract_rank(lineage, "c")) %>%
    mutate(order   = extract_rank(lineage, "o")) %>%
    mutate(family  = extract_rank(lineage, "f")) %>%
    mutate(genus   = extract_rank(lineage, "g")) %>%
    mutate(species = extract_rank(lineage, "s")) %>%
    select(c(sample,domain,phylum,class,order,family,genus,species)) %>%
    mutate(species=str_replace(species," ","_")) %>%
    count(sample,domain,phylum,class,order,family,genus,species)%>%
    pivot_wider(names_from = sample,values_from = n,values_fill = 0)

write_csv(otu_table,(paste(output, "otu_table.csv", sep ="/")))