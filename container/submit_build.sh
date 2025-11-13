#!/bin/bash
#
# This script submits the container build process as a SLURM job.
# This is the recommended way to build containers, as it uses the more
# permissive environment of a compute node and avoids overloading the login node.
#
# Usage:
#   sbatch submit_build.sh
#

#SBATCH --account=g207             # Please verify and edit this account
#SBATCH --job-name=container-build
#SBATCH --time=00:30:00            # 30 minutes should be sufficient
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --output=logs/slurm-build-%j.out
#SBATCH --error=logs/slurm-build-%j.err

set -e  # Exit on error

# Ensure the logs directory exists
mkdir -p logs

echo "========================================"
echo "Starting container build on a compute node..."
echo "Job ID:             ${SLURM_JOB_ID}"
echo "Node:               $(hostname)"
echo "Time:               $(date)"
echo "========================================"

# Run the original build script.
# sbatch starts the job in the directory it was submitted from,
# so ./build.sh will be found correctly.
./build.sh

echo ""
echo "========================================"
echo "Container build finished successfully."
echo "End Time:           $(date)"
echo "========================================"
