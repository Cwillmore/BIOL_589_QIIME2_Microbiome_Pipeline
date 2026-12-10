#!/bin/bash
#SBATCH --job-name=its1_dada2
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

# 1. Run DADA2 paired-end denoising directly on primer-trimmed ITS1 reads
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
  --o-base-transition-stats $OUTDIR/ITS1_base_transition-stats.qza

# 2. Export plain-text DADA2 denoising stats table
qiime tools export \
  --input-path $OUTDIR/ITS1_denoising_stats.qza \
  --output-path $OUTDIR/dada2_stats_export
