#!/bin/bash
#SBATCH --job-name=build_unite
#SBATCH --account=class                 
#SBATCH --partition=class               
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=128G
#SBATCH --time=0-04:00:00
#SBATCH --output=%x.o%j                 
#SBATCH --error=%x.e%j                  

# User specified variables
DBDIR=databases

# load the qiime2 module
module load qiime2

mkdir -p $DBDIR
rm -f $DBDIR/unite-*

# Download latest UNITE dynamic Eukaryotes reference sequences and taxonomy
qiime rescript get-unite-data \
  --p-taxon-group eukaryotes \
  --p-cluster-id dynamic \
  --p-no-singletons \
  --o-sequences $DBDIR/unite-euk-dynamic-seqs.qza \
  --o-taxonomy $DBDIR/unite-euk-dynamic-tax.qza

# Train the Naive Bayes classifier directly on full UNITE sequences (no extract-reads for ITS)
qiime feature-classifier fit-classifier-naive-bayes \
  --i-reference-reads $DBDIR/unite-euk-dynamic-seqs.qza \
  --i-reference-taxonomy $DBDIR/unite-euk-dynamic-tax.qza \
  --o-classifier $DBDIR/unite-euk-dynamic-classifier.qza
