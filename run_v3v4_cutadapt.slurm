#!/bin/bash
#SBATCH --job-name=v3v4_cutadapt
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --time=0-02:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
OUTDIR=V3V4_qiime2
FWD_PRIMER=CCTACGGGNGGCWGCAG
REV_PRIMER=GACTACHVGGGTATCTAATCC
THREADS=8

# load the qiime2 module
module load qiime2

# 1. Trim V3V4 primers and discard reads without primers
qiime cutadapt trim-paired \
  --i-demultiplexed-sequences $OUTDIR/V3V4_raw.qza \
  --p-front-f $FWD_PRIMER \
  --p-front-r $REV_PRIMER \
  --p-discard-untrimmed \
  --p-cores $THREADS \
  --o-trimmed-sequences $OUTDIR/V3V4_trimmed.qza

# 2. Summarize post-trim read counts and quality scores
qiime demux summarize \
  --i-data $OUTDIR/V3V4_trimmed.qza \
  --o-visualization $OUTDIR/V3V4_trimmed.qzv

# 3. Export plain-text post-trim read counts table
qiime tools export \
  --input-path $OUTDIR/V3V4_trimmed.qzv \
  --output-path $OUTDIR/trimmed_summary_export
