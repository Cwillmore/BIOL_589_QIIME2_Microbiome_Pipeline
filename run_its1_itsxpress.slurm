#!/bin/bash
#SBATCH --job-name=its1_itsxpress
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=0-04:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
OUTDIR=ITS1_qiime2
THREADS=8

# load the qiime2 module
module load qiime2

# 1. Extract the fungal ITS1 region from primer-trimmed paired reads
qiime itsxpress trim-pair-output-unmerged \
  --i-per-sample-sequences $OUTDIR/ITS1_trimmed.qza \
  --p-region ITS1 \
  --p-taxa F \
  --p-threads $THREADS \
  --o-trimmed $OUTDIR/ITS1_itsxpress.qza

# 2. Summarize post-ITSxpress read counts and quality scores
qiime demux summarize \
  --i-data $OUTDIR/ITS1_itsxpress.qza \
  --o-visualization $OUTDIR/ITS1_itsxpress.qzv

# 3. Export plain-text post-ITSxpress read counts table
qiime tools export \
  --input-path $OUTDIR/ITS1_itsxpress.qzv \
  --output-path $OUTDIR/itsxpress_summary_export
