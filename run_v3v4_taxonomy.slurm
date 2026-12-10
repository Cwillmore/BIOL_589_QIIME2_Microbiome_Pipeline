#!/bin/bash
#SBATCH --job-name=v3v4_taxonomy
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=0-02:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
OUTDIR=V3V4_qiime2
CLASSIFIER=databases/silva-138.2-v3v4-classifier.qza
THREADS=8

# load the qiime2 module
module load qiime2

# 1. Classify 16S V3V4 ASVs against SILVA
qiime feature-classifier classify-sklearn \
  --i-classifier $CLASSIFIER \
  --i-reads $OUTDIR/V3V4_rep_seqs.qza \
  --p-n-jobs $THREADS \
  --o-classification $OUTDIR/V3V4_taxonomy.qza

# 2. Remove mitochondria, chloroplasts, Eukaryota, and Unassigned from ASV table
qiime taxa filter-table \
  --i-table $OUTDIR/V3V4_table.qza \
  --i-taxonomy $OUTDIR/V3V4_taxonomy.qza \
  --p-exclude mitochondria,chloroplast,Eukaryota,Unassigned \
  --o-filtered-table $OUTDIR/V3V4_table_filtered.qza

# 3. Remove the same non-target sequences from representative sequences
qiime taxa filter-seqs \
  --i-sequences $OUTDIR/V3V4_rep_seqs.qza \
  --i-taxonomy $OUTDIR/V3V4_taxonomy.qza \
  --p-exclude mitochondria,chloroplast,Eukaryota,Unassigned \
  --o-filtered-sequences $OUTDIR/V3V4_rep_seqs_filtered.qza

# 4. Export final filtered table, taxonomy, and sequences for stats & RStudio
qiime tools export --input-path $OUTDIR/V3V4_table_filtered.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/V3V4_taxonomy.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/V3V4_rep_seqs_filtered.qza --output-path $OUTDIR/final_export
biom convert -i $OUTDIR/final_export/feature-table.biom -o $OUTDIR/final_export/feature-table.tsv --to-tsv
