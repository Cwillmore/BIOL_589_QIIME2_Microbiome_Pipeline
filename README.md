# QIIME 2 Microbiome Sequencing Pipeline

## Purpose
This jupyter notebook: `QIIME_Microbiome_Sequencing.ipynb` and accompanying SLURM batch scripts are written to automatically process paired-end next-generation sequencing data for both **16S V3V4 bacterial** and **ITS1 fungal** samples using the **QIIME2** module. The SLURM scripts evaluate raw read quality, trim PCR primers, denoises sequences into Amplicon Sequence Variants (ASVs), assigns taxonomy, removes host plant DNA, and exports clean tables for further statistical analysis in RStudio using microbiome based packages (e.g.,`phyloseq`).

## Setup
These scripts are written for the use on the Washington State University (WSU) Kamiak high-performance computing (HPC) cluster
* **Required Modules:** `qiime2`, `fastqc`, and `multiqc` (loaded automatically inside each `.slurm` script via `module load`).

If this is the **first time** running this pipeline, an initial setup is required to train both bacterial (SILVA 138.2 SSU Ref NR 99 rRNA gene database) and fungal (UNITE dynamic ITS database) Naive Bayes taxonomic classifiers. Both **One-Time Reference Classifier** build scripts are generated in the root project directory and the saved trained classifiers are saved in `databases/`:
* **sbatch run_build_silva.slurm**
* **sbatch run_build_unite.slurm**

## Input
* **Raw Sequencing Reads:** Paired-end, gzip-compressed FASTQ files placed in the raw data directory (named `*_R1_001.fastq.gz` and `*_R2_001.fastq.gz`, with `V3V4` or `ITS1` specified in the filename).
  * **Directory Path:** Defaults to `Test_Raw_Data/` for the example dataset; *update the input directory variable in the notebook (e.g., `Raw_Data/`) when analyzing new sequencing runs*.
* **Sample Path Keys:** `V3V4_sample_paths.tsv` and `ITS1_sample_paths.tsv` (generated automatically by the notebook to map each `sample-id` to its forward and reverse file paths).

## Usage
Run the notebook cells and SLURM jobs in the following order:

1. **Organize Files & Run Quality Control:**
   Run the setup cells in `QIIME_Microbiome_Sequencing.ipynb` to create separated directories and generate `V3V4_sample_paths.tsv` and `ITS1_sample_paths.tsv`. Submit the QC job to inspect read quality and adapter content in MultiQC:
   * **Directory Names:** Defaults to `Test_V3V4/` and `Test_ITS1/` for the example dataset (rename to `V3V4/` and `ITS1/` or match your project naming in the notebook for full runs).
   * `sbatch run_qc.slurm`

2. **Run the 16S V3V4 Bacterial Pipeline:**
   Update `TRUNC_F` and `TRUNC_R` in the notebook if needed based on your MultiQC report (currently set to `265` and `225`), generate the SLURM script, and submit:
   * `sbatch run_v3v4_full_pipeline.slurm`

3. **Run the ITS1 Fungal Pipeline:**
   Generate and submit the fungal pipeline (keeps `TRUNC_F=0` and `TRUNC_R=0` to preserve natural ITS1 length variation):
   * `sbatch run_its1_full_pipeline.slurm`

4. **Generate Summary Statistics:**
   Run the summary statistics cells in `QIIME_Microbiome_Sequencing.ipynb` to create `V3V4_summary_stats.tsv` and `ITS1_summary_stats.tsv` and display the top 15 clean ASVs to validate that QIIME 2 ran appropriately.

## Output
The pipeline generates quality control reports, summary tables, and final host-filtered files for downstream analysis in R (`phyloseq`):

### 1. Quality Control & Summary Reports
* **MultiQC Quality Reports:** Saved in `QC_reports/V3V4_multiqc/multiqc_report.html` and `QC_reports/ITS1_multiqc/multiqc_report.html` (and rendered inline in the notebook).
* **Read Retention Summaries:** Saved in the main project folder as `V3V4_summary_stats.tsv` and `ITS1_summary_stats.tsv`, followed by an inline printout of the top 15 abundant ASVs in the notebook:
```text
SampleID  Raw_Reads  Primer_Trimmed  Trim_Retained_%  DADA2_Filtered  DADA2_Merged  Non_Chimeric  Final_Clean_Reads  Total_Retained_%
1         160147     159765          99.8%            123309          120688        114660        75881              47.4%
```
### 2. Final Exported ASV Files
Saved in `V3V4_qiime2/final_export/` (bacteria) and `ITS1_qiime2/final_export/` (fungi):
* **`feature-table.tsv`:** Tab-separated count matrix of clean reads per ASV across each sample:
```text
#OTU ID                           1      2      3      4      5
a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6  412    0      185    94     310
```
* **`taxonomy.tsv`:** Maps each ASV ID to its assigned taxonomic lineage and classification confidence score:
```text
Feature ID                        Taxon                                                                 Confidence
a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6  d__Bacteria; p__Actinomycetota; c__Actinobacteria; g__Cutibacterium  0.994
```
* **`dna-sequences.fasta`:** Representative DNA sequence for every clean ASV ID in the feature table:
```fasta
>a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6
TACGTAGGGTGCGAGCGTTGTCCGGAATTATTGGGCGTAAAGAGCTCGTAGGCGGTTTGTCGCGTCTGCTGTGAAAGCCCGGGGCTCAACCCCGGGTCTGCAGTGGGTACGGGCAGACTAGAGTGCAGTAGGGGAGACTGGAATTCCTGGTGTAGCGGTGAAATGCGCAGATATCAGGAGGAACACCGATGGCGAAGGCAGGTCTCTGGGCTGTAACTGACGCTGAGGAGCGAAAGCATGGGGAGCGAACAGG
```
## SLURM Architecture & Resource Allocation
* **Execution Modes (Consolidated vs. Modular):** Running `run_v3v4_full_pipeline.slurm` or `run_its1_full_pipeline.slurm` runs the entire workflow in one job, which is fastest when cluster resources are available. The notebook also generates modular scripts (`*_import.slurm`, `*_cutadapt.slurm`, `*_dada2.slurm`, `*_taxonomy.slurm`) so you can inspect intermediate quality plots before setting DADA2 truncation lengths or troubleshoot a single step without re-running the whole pipeline.
* **Memory & Core Allocations:** Each processing step requests specific hardware resources on Kamiak based on tool requirements:
  * **Importing & Quality Control (`16G` RAM, `4–8` cores):** Handles lightweight file packaging and FastQC/MultiQC reporting.
  * **DADA2 Denoising (`32G` RAM, `8` cores):** Supports multi-threaded error-model learning and paired-end read merging.
  * **UNITE Classifier & ITS1 Taxonomy (`64G–128G` RAM, `1–8` cores):** Accommodates large eukaryotic ITS reference files (`128G` RAM for `run_build_unite.slurm`) and prevents out-of-memory crashes during taxonomic classification (`--p-n-jobs 1` in `classify-sklearn`).
