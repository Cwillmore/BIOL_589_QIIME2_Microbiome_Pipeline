#!/bin/bash
#SBATCH --job-name=build_silva
#SBATCH --account=class                 
#SBATCH --partition=class              
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL            
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=0-04:00:00
#SBATCH --output=%x.o%j                 
#SBATCH --error=%x.e%j                  

# User-specified variables
DBDIR=databases
FWD_PRIMER=CCTACGGGNGGCWGCAG
REV_PRIMER=GACTACHVGGGTATCTAATCC
THREADS=8

# load the qiime2 module
module load qiime2

# Start fresh so existing files do not cause errors
rm -rf $DBDIR
mkdir -p $DBDIR

# Download SILVA 138.2 SSURef NR99 reference sequences and taxonomy
qiime rescript get-silva-data \
  --p-version '138.2' \
  --p-target 'SSURef_NR99' \
  --o-silva-sequences $DBDIR/silva-138.2-ssu-nr99-seqs.qza \
  --o-silva-taxonomy $DBDIR/silva-138.2-ssu-nr99-tax.qza

# Convert SILVA RNA sequences (U) to DNA sequences (T)
qiime rescript reverse-transcribe \
  --i-rna-sequences $DBDIR/silva-138.2-ssu-nr99-seqs.qza \
  --o-dna-sequences $DBDIR/silva-138.2-ssu-nr99-dna-seqs.qza

# Extract exact V3V4 primer region
qiime feature-classifier extract-reads \
  --i-sequences $DBDIR/silva-138.2-ssu-nr99-dna-seqs.qza \
  --p-f-primer $FWD_PRIMER \
  --p-r-primer $REV_PRIMER \
  --p-n-jobs $THREADS \
  --o-reads $DBDIR/silva-138.2-v3v4-seqs.qza

# Train the Naive Bayes classifier for V3V4
qiime feature-classifier fit-classifier-naive-bayes \
  --i-reference-reads $DBDIR/silva-138.2-v3v4-seqs.qza \
  --i-reference-taxonomy $DBDIR/silva-138.2-ssu-nr99-tax.qza \
  --o-classifier $DBDIR/silva-138.2-v3v4-classifier.qza
