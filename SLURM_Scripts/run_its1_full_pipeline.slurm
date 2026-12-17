#!/bin/bash
#SBATCH --job-name=its1_full_pipeline
#SBATCH --account=class
#SBATCH --partition=class
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=0-08:00:00
#SBATCH --output=%x.o%j
#SBATCH --error=%x.e%j

# User-specified variables
SAMPLE_PATH=sample_paths/ITS1_sample_paths.tsv  ### !!! THIS PATH IS NECESSARY TO LINK BOTH THE FORWARD AND REVERSE FILES TOGETHER !!! ###
OUTDIR=ITS1_qiime2
CLASSIFIER=databases/unite-euk-dynamic-classifier.qza
FWD_PRIMER=CTTGGTCATTTAGAGGAAGTAA  ### !!!!! PLEASE UPDATE TO YOUR SPECIFIC PRIMER SET IF NOT USING ITS1 !!!! ###
REV_PRIMER=GCTGCGTTCTTCATCGATGC
THREADS=8

set -e  ### This helps prevent this slurm job request from fully running if there are any errors, instead of running through the entire script

# Load QIIME 2 environment
module load qiime2
mkdir -p $OUTDIR

# Import paired-end FASTQ sequences and export raw read summary
qiime tools import \
  --type "SampleData[PairedEndSequencesWithQuality]" \
  --input-path $SAMPLE_PATH \
  --output-path $OUTDIR/ITS1_raw.qza \
  --input-format PairedEndFastqManifestPhred33V2

qiime demux summarize --i-data $OUTDIR/ITS1_raw.qza --o-visualization $OUTDIR/ITS1_raw.qzv
qiime tools export --input-path $OUTDIR/ITS1_raw.qzv --output-path $OUTDIR/raw_summary_export

# Trim ITS1 primers and discard untrimmed reads
qiime cutadapt trim-paired \
  --i-demultiplexed-sequences $OUTDIR/ITS1_raw.qza \
  --p-front-f $FWD_PRIMER \
  --p-front-r $REV_PRIMER \
  --p-discard-untrimmed \
  --p-cores $THREADS \
  --o-trimmed-sequences $OUTDIR/ITS1_trimmed.qza

qiime demux summarize --i-data $OUTDIR/ITS1_trimmed.qza --o-visualization $OUTDIR/ITS1_trimmed.qzv
qiime tools export --input-path $OUTDIR/ITS1_trimmed.qzv --output-path $OUTDIR/trimmed_summary_export

# Denoise paired-end reads into ASVs using DADA2 (trunc-len 0 keeps natural ITS1 length variation)
qiime dada2 denoise-paired \
  --i-demultiplexed-seqs $OUTDIR/ITS1_trimmed.qza \
  --p-trunc-len-f 0 \
  --p-trunc-len-r 0 \
  --p-max-ee-f 2.0 \
  --p-max-ee-r 2.0 \
  --p-n-threads $THREADS \
  --o-table $OUTDIR/ITS1_table.qza \
  --o-representative-sequences $OUTDIR/ITS1_rep_seqs.qza \
  --o-denoising-stats $OUTDIR/ITS1_denoising_stats.qza \
  --o-base-transition-stats $OUTDIR/ITS1_base_transition_stats.qza

qiime tools export --input-path $OUTDIR/ITS1_denoising_stats.qza --output-path $OUTDIR/dada2_stats_export

# Assign taxonomy against the UNITE Eukaryotes classifier
qiime feature-classifier classify-sklearn \
  --i-classifier $CLASSIFIER \
  --i-reads $OUTDIR/ITS1_rep_seqs.qza \
  --p-n-jobs 1 \
  --p-reads-per-batch 1000 \
  --o-classification $OUTDIR/ITS1_taxonomy.qza

# Keep only true fungal ASVs (removes host plant DNA and unassigned reads)
qiime taxa filter-table \
  --i-table $OUTDIR/ITS1_table.qza \
  --i-taxonomy $OUTDIR/ITS1_taxonomy.qza \
  --p-include k__Fungi \
  --o-filtered-table $OUTDIR/ITS1_table_filtered.qza

qiime taxa filter-seqs \
  --i-sequences $OUTDIR/ITS1_rep_seqs.qza \
  --i-taxonomy $OUTDIR/ITS1_taxonomy.qza \
  --p-include k__Fungi \
  --o-filtered-sequences $OUTDIR/ITS1_rep_seqs_filtered.qza

# Export final filtered feature table, taxonomy, and sequences for downstream R analysis
qiime tools export --input-path $OUTDIR/ITS1_table_filtered.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/ITS1_taxonomy.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/ITS1_rep_seqs_filtered.qza --output-path $OUTDIR/final_export
biom convert -i $OUTDIR/final_export/feature-table.biom -o $OUTDIR/final_export/feature-table.tsv --to-tsv
