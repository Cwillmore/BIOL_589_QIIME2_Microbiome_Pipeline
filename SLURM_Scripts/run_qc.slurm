#!/bin/bash
#SBATCH --job-name=fastqc_multiqc
#SBATCH --account=class
#SBATCH --partition=class
#SBATCH --mail-user=cody.willmore@wsu.edu
#SBATCH --mail-type=END,FAIL
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --time=0-02:00:00
#SBATCH --output=%x.o%j
#SBATCH --error=%x.e%j

# Load FastQC and MultiQC modules
module load fastqc
module load multiqc

# Create output folders
mkdir -p results/QC_reports/V3V4_fastqc results/QC_reports/ITS1_fastqc

# Run FastQC on symlinked V3V4 and ITS1 files
fastqc -t 8 -o results/QC_reports/V3V4_fastqc Test_V3V4/*.fastq.gz
fastqc -t 8 -o results/QC_reports/ITS1_fastqc Test_ITS1/*.fastq.gz

# Aggregate into separate MultiQC reports for V3V4 and ITS1
multiqc results/QC_reports/V3V4_fastqc -o results/QC_reports/V3V4_multiqc
multiqc results/QC_reports/ITS1_fastqc -o results/QC_reports/ITS1_multiqc
