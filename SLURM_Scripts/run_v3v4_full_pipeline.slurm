#!/bin/bash
#SBATCH --job-name=v3v4_full_pipeline
#SBATCH --account=class 
#SBATCH --partition=class 
#SBATCH --mail-user=cody.willmore@wsu.edu 
#SBATCH --mail-type=END,FAIL
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G  
#SBATCH --time=0-08:00:00 
#SBATCH --output=%x.o%j
#SBATCH --error=%x.e%j

# User-specified variables
SAMPLE_PATH=sample_paths/V3V4_sample_paths.tsv  
OUTDIR=V3V4_qiime2
CLASSIFIER=databases/silva-138.2-v3v4-classifier.qza
FWD_PRIMER=CCTACGGGNGGCWGCAG  
REV_PRIMER=GACTACHVGGGTATCTAATCC
TRUNC_F=265 ### !!! UPDATE THE TRUNCATION PARAMETERS AFTER REVIEWING SEQUENCING QUALITY SCORES !!! ###
TRUNC_R=225
THREADS=8

set -e ### This helps prevent this slurm job request from fully running if there are any errors, instead of running through the entire script 

# Load QIIME 2 environment
module load qiime2
mkdir -p $OUTDIR

# Import paired-end FASTQ sequences and export raw read summary (if FASTA files are single-end then change to "SampleData[SequencesWithQuality]"
qiime tools import \
  --type "SampleData[PairedEndSequencesWithQuality]" \
  --input-path $SAMPLE_PATH \
  --output-path $OUTDIR/V3V4_raw.qza \
  --input-format PairedEndFastqManifestPhred33V2

qiime demux summarize --i-data $OUTDIR/V3V4_raw.qza --o-visualization $OUTDIR/V3V4_raw.qzv
qiime tools export --input-path $OUTDIR/V3V4_raw.qzv --output-path $OUTDIR/raw_summary_export

# Trim V3V4 primers and discard untrimmed reads
qiime cutadapt trim-paired \
  --i-demultiplexed-sequences $OUTDIR/V3V4_raw.qza \
  --p-front-f $FWD_PRIMER \
  --p-front-r $REV_PRIMER \
  --p-discard-untrimmed \
  --p-cores $THREADS \
  --o-trimmed-sequences $OUTDIR/V3V4_trimmed.qza

qiime demux summarize --i-data $OUTDIR/V3V4_trimmed.qza --o-visualization $OUTDIR/V3V4_trimmed.qzv
qiime tools export --input-path $OUTDIR/V3V4_trimmed.qzv --output-path $OUTDIR/trimmed_summary_export

# Denoise paired-end reads into ASVs using DADA2
qiime dada2 denoise-paired \
  --i-demultiplexed-seqs $OUTDIR/V3V4_trimmed.qza \
  --p-trunc-len-f $TRUNC_F \
  --p-trunc-len-r $TRUNC_R \
  --p-max-ee-f 2.0 \
  --p-max-ee-r 2.0 \
  --p-n-threads $THREADS \
  --o-table $OUTDIR/V3V4_table.qza \
  --o-representative-sequences $OUTDIR/V3V4_rep_seqs.qza \
  --o-denoising-stats $OUTDIR/V3V4_denoising_stats.qza \
  --o-base-transition-stats $OUTDIR/V3V4_base_transition_stats.qza


qiime tools export --input-path $OUTDIR/V3V4_denoising_stats.qza --output-path $OUTDIR/dada2_stats_export

# Assign taxonomy against the custom SILVA 138.2 V3V4 classifier
qiime feature-classifier classify-sklearn \
  --i-classifier $CLASSIFIER \
  --i-reads $OUTDIR/V3V4_rep_seqs.qza \
  --p-n-jobs $THREADS \
  --o-classification $OUTDIR/V3V4_taxonomy.qza

# Filter out host plant DNA (mitochondria, chloroplasts) and unassigned reads
qiime taxa filter-table \
  --i-table $OUTDIR/V3V4_table.qza \
  --i-taxonomy $OUTDIR/V3V4_taxonomy.qza \
  --p-exclude mitochondria,chloroplast,Eukaryota,Unassigned \
  --o-filtered-table $OUTDIR/V3V4_table_filtered.qza

qiime taxa filter-seqs \
  --i-sequences $OUTDIR/V3V4_rep_seqs.qza \
  --i-taxonomy $OUTDIR/V3V4_taxonomy.qza \
  --p-exclude mitochondria,chloroplast,Eukaryota,Unassigned \
  --o-filtered-sequences $OUTDIR/V3V4_rep_seqs_filtered.qza

# Export final filtered feature table, taxonomy, and sequences for downstream R analysis
qiime tools export --input-path $OUTDIR/V3V4_table_filtered.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/V3V4_taxonomy.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/V3V4_rep_seqs_filtered.qza --output-path $OUTDIR/final_export
biom convert -i $OUTDIR/final_export/feature-table.biom -o $OUTDIR/final_export/feature-table.tsv --to-tsv
