#!/bin/bash
#SBATCH --job-name=its1_taxonomy
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=64G
#SBATCH --time=0-08:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
OUTDIR=ITS1_qiime2
CLASSIFIER=databases/unite-euk-dynamic-classifier.qza

# load the qiime2 module
module load qiime2

# Classify ITS1 ASVs against UNITE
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

# Filter representative sequences to match clean fungal table
qiime taxa filter-seqs \
  --i-sequences $OUTDIR/ITS1_rep_seqs.qza \
  --i-taxonomy $OUTDIR/ITS1_taxonomy.qza \
  --p-include k__Fungi \
  --o-filtered-sequences $OUTDIR/ITS1_rep_seqs_filtered.qza

# Export final filtered table, taxonomy, and sequences for stats & RStudio
qiime tools export --input-path $OUTDIR/ITS1_table_filtered.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/ITS1_taxonomy.qza --output-path $OUTDIR/final_export
qiime tools export --input-path $OUTDIR/ITS1_rep_seqs_filtered.qza --output-path $OUTDIR/final_export
biom convert -i $OUTDIR/final_export/feature-table.biom -o $OUTDIR/final_export/feature-table.tsv --to-tsv
