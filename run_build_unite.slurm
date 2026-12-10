#!/bin/bash
#SBATCH --job-name=build_unite
#SBATCH --account=class                 # generally, set to either class, project, or your PIs last name
#SBATCH --partition=class               # can use cas if that partition is available to you
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            # options include BEGIN,END,FAIL many people remove END to reduce emails
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=128G
#SBATCH --time=0-04:00:00
#SBATCH --output=%x.o%j                 # standard output file formatted: [jobname].o[jobid]
#SBATCH --error=%x.e%j                  # error output file formatted: [jobname].e[jobid]

# User specified variables
DBDIR=databases

# load the qiime2 module
module load qiime2

mkdir -p $DBDIR
rm -f $DBDIR/unite-*

# 1. Download latest UNITE dynamic Eukaryotes reference sequences and taxonomy
qiime rescript get-unite-data \
  --p-taxon-group eukaryotes \
  --p-cluster-id dynamic \
  --p-no-singletons \
  --o-sequences $DBDIR/unite-euk-dynamic-seqs.qza \
  --o-taxonomy $DBDIR/unite-euk-dynamic-tax.qza

# 2. Train the Naive Bayes classifier directly on full UNITE sequences (no extract-reads for ITS)
qiime feature-classifier fit-classifier-naive-bayes \
  --i-reference-reads $DBDIR/unite-euk-dynamic-seqs.qza \
  --i-reference-taxonomy $DBDIR/unite-euk-dynamic-tax.qza \
  --o-classifier $DBDIR/unite-euk-dynamic-classifier.qza
