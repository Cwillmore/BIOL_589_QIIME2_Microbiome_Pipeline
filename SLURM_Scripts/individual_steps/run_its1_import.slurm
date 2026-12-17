#!/bin/bash
#SBATCH --job-name=its1_import
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=0-02:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
ITS1_sample_paths=sample_paths/ITS1_sample_paths.tsv
OUTDIR=ITS1_qiime2

# load the qiime2 module
module load qiime2

# create output folder
mkdir -p $OUTDIR

# import paired-end sequences
qiime tools import \
  --type "SampleData[PairedEndSequencesWithQuality]" \
  --input-path $ITS1_sample_paths \
  --output-path $OUTDIR/ITS1_raw.qza \
  --input-format PairedEndFastqManifestPhred33V2

# summarize read counts and base quality scores
qiime demux summarize \
  --i-data $OUTDIR/ITS1_raw.qza \
  --o-visualization $OUTDIR/ITS1_raw.qzv

# export plain-text read counts table
qiime tools export \
  --input-path $OUTDIR/ITS1_raw.qzv \
  --output-path $OUTDIR/raw_summary_export
