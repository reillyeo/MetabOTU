# MetabOTU

MetabOTU classifies metagenomic sequencing reads with [Metabuli](https://github.com/steineggerlab/Metabuli) and turns the results into an OTU table, with one row per taxon and one column per sample. It runs Metabuli on every file in an input folder, summarises how many reads were classified in each sample, and combines everything into a single table you can use for downstream analysis.

## Requirements

- **Bash** (Linux)
- **[Metabuli](https://github.com/steineggerlab/Metabuli)** installed and on your `PATH`
- **A Metabuli database**, for example one of the prebuilt GTDB or RefSeq databases
- **R** (run through `Rscript`) with these packages: `dplyr`, `tidyr`, `stringr`, `textshape`, `readr`, `optparse`. If any are missing, `create_otu_table.r` tries to install them the first time it runs.

## Installation

Clone the repository and put both scripts on your `PATH`, because `metabotu` calls `create_otu_table.r` by name:

```bash
git clone https://github.com/reillyeo/MetabOTU MetabOTU
cd MetabOTU
chmod +x metabotu create_otu_table.r
export PATH="$PWD:$PATH"   # add this line to ~/.bashrc to make it permanent
```

## Usage

```bash
metabotu [OPTIONS]
```

| Option | Description | Default |
|--------|-------------|---------|
| `-i` | Directory containing the input read files | `./fastq_data` |
| `-o` | Directory to save results in (created if it doesn't exist) | `./metabotu_output` |
| `-t` | Number of threads | `20` |
| `-r` | Maximum RAM to use, in GB | `64` |
| `-d` | Path to the Metabuli database directory | `./db` |
| `-s` | Metabuli sequencing mode (`--seq-mode`): `1` for single-end short reads, `3` for long reads | `3` |
| `-m` | Metabuli minimum classification score (`--min-score`) | `0.008` |
| `-h` | Show the help message and exit | |

Example:

```bash
metabotu -i reads/ -o results/ -d /data/metabuli_db/gtdb -t 32 -r 128
```

### Input

- Put one read file per sample in the input directory (FASTQ or FASTA, compressed with gzip or not). Every file in the directory is processed.
- The sample name is the file name up to the first dot: `sample01.fastq.gz` becomes `sample01`. Give each sample a file name that is unique before the first dot.
- By default, reads are classified with `--seq-mode 3`, Metabuli's mode for long reads (Nanopore or PacBio). Use `-s 1` for single-end short reads.

## Output

Everything is written to the output directory:

| File / folder | Contents |
|---------------|----------|
| `otu_table.csv` | The OTU table: taxonomy columns (domain → species) followed by one read-count column per sample |
| `classification_summary.csv` | Read count per sample and the percentage of reads classified at species, genus and family level, or left unclassified, with a weighted total row at the end |
| `all_classifications.csv` | Every classified read from every sample (`sample,rank,lineage`), combined into one file |
| `metabuli_classifications/` | Metabuli's per-read classification files (`*_classifications.tsv`) |
| `metabuli_reports/` | Metabuli's per-sample report files (`*_report.tsv`) |
| `krona/` | Interactive Krona charts for each sample (open in a web browser) |
| `metabotu.log` | Timestamped log of the run: parameters, progress and elapsed time |
| `metabotu_error.log` | Errors and warnings from the pipeline and the tools it runs (see below) |

### How the OTU table is built

Metabuli databases can mix GTDB and NCBI taxonomies, so the taxonomic ranks don't always sit in the same position in a lineage string. `create_otu_table.r` reads each rank from its prefix instead (`d_`, `p_`, `c_`, `o_`, `f_`, `g_`, `s_`). This works the same way for Archaea, Bacteria, Eukaryota and Viruses. If a read wasn't classified down to a rank, that rank's column is left empty (`NA`).

You can also run `create_otu_table.r` on its own:

```bash
create_otu_table.r -i results/all_classifications.csv -o results/
```

## Logging and errors

- `metabotu.log` records the run parameters, progress through each sample, and the total run time.
- `metabotu_error.log` captures everything written to stderr, by the pipeline or by Metabuli and R, plus a timestamped entry for any command that fails. Each run adds a header with its start time, so several runs can share one output folder.
- Before it starts, the pipeline checks that the input and database directories exist, that the input directory isn't empty, and that `metabuli` and `create_otu_table.r` can be found. If any check fails, it stops.
- If Metabuli fails on one sample, the error is logged and the remaining samples are still processed. If the OTU table step fails, the pipeline stops.
- When the run ends, the log says either that the pipeline finished successfully or how many errors occurred.
