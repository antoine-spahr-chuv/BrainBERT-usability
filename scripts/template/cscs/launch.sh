#!/bin/bash
# ==============================================================================
# LAUNCHER SCRIPT FOR CSCS JOB SUBMISSION
# ==============================================================================
#
# PURPOSE:
# This script solves a specific problem: submitting a job from an environment
# that lacks the necessary tools (like Python). It works by submitting a
# tiny, short-lived "launcher job" to Slurm.
#
# The sole purpose of this launcher job is to get inside our project's
# container, which provides a full Python environment. Once inside, it
# executes the real submission script, `submit.py`.
#
# WORKFLOW:
# 1. You run `sbatch launch.sh` from your restricted login environment.
# 2. Slurm schedules this script as a minimal job (the "launcher job").
# 3. This script runs on a compute node.
# 4. It uses `srun` and the project's `environment.toml` to start the
#    container and execute `submit.py`.
# 5. `submit.py` reads your YAML configs and submits the main, long-running
#    ML job to Slurm.
#
# USAGE:
# 1. IMPORTANT: Edit the line below to set your CSCS account name.
#    `#SBATCH --account=your-account`
# 2. Navigate to this directory: `scripts/run_inference/cscs`
# 3. Make the script executable: `chmod +x launch.sh`
# 4. Submit the job using sbatch:
#    sbatch launch.sh
#
# PASSING ARGUMENTS:
# All arguments passed to this script are forwarded directly to `submit.py`.
# For example, to do a dry run:
#   sbatch launch.sh --dry-run
#
# To use different configuration files:
#   sbatch launch.sh --hpc-config config/exp1.yaml --app-config ../local/config/exp1_app.yaml
#
# ==============================================================================

# --- SLURM Configuration for the LAUNCHER job ---
# These resources are for the *submission step only*, not the main ML job.
# They should be minimal as this job only runs for a few seconds.

#SBATCH --job-name=<your job name>-launcher
#SBATCH --account=<your-account-name-for-CSCS>      # <--- IMPORTANT: Change this to your CSCS account
#SBATCH --time=00:05:00                             # 5 minutes is plenty of time to submit a job
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=1
#SBATCH --output=logs/slurm-launcher-%j.out
#SBATCH --error=logs/slurm-launcher-%j.err
# -------------------------------------------------

set -e # Exit immediately if a command exits with a non-zero status.
set -u # Treat unset variables as an error when substituting.

echo "========================================"
echo "Launcher Job Details"
echo "========================================"
echo "Job ID:             ${SLURM_JOB_ID}"
echo "Running on Node:    $(hostname)"
echo "Submit Directory:   ${SLURM_SUBMIT_DIR}"
echo "Current Time:       $(date)"
echo "Arguments passed:   $@"
echo "========================================"
echo ""

# Ensure the logs directory exists. SLURM will create it for the output/error
# files, but it's good practice to ensure it's there.
mkdir -p "${SLURM_SUBMIT_DIR}/logs"

# --- Script Configuration ---

# The Python script we want to execute inside the container.
SUBMIT_SCRIPT="${SLURM_SUBMIT_DIR}/submit.py"

# This launcher needs to specify a container environment to `srun`.
# The `submit.py` script is smart and will resolve the *correct* TOML file
# based on the config arguments passed to it. This launcher's only job
# is to get into *an* environment where Python runs. We can safely point
# it to the default TOML file template specified in the default HPC config.
DEFAULT_HPC_CONFIG="config/hpc_config.yaml"
if [ ! -f "$DEFAULT_HPC_CONFIG" ]; then
    echo "Error: Default HPC config not found at ${DEFAULT_HPC_CONFIG}" >&2
    exit 1
fi

# Extract the relative path to the container environment file from the default config.
# This makes the script robust, as it doesn't hardcode the path.
CONTAINER_ENV_TEMPLATE_PATH=$(grep 'environment_file' $DEFAULT_HPC_CONFIG | awk -F'"' '{print $2}')
if [ -z "$CONTAINER_ENV_TEMPLATE_PATH" ]; then
    echo "Error: Could not determine container 'environment_file' from $DEFAULT_HPC_CONFIG" >&2
    exit 1
fi

# The path in the YAML is relative, so we construct an absolute path for `srun`.
# $SLURM_SUBMIT_DIR is the absolute path to the directory where `sbatch` was run.
FULL_CONTAINER_ENV_PATH="${SLURM_SUBMIT_DIR}/${CONTAINER_ENV_TEMPLATE_PATH}"

echo "Using container environment definition: ${FULL_CONTAINER_ENV_PATH}"
echo ""
echo ">>> Launching the main submission script inside the container..."
echo "    Script: ${SUBMIT_SCRIPT}"
echo "    Arguments: $@"
echo ""

# --- Execution ---

# Translate the host's submission directory to a container-valid path.
# This is crucial because the path inside the container is different from the outside.
if [ -z "${SCRATCH}" ]; then
    echo "Error: SCRATCH environment variable is not set on the host." >&2
    exit 1
fi
CONTAINER_SUBMIT_DIR="${SLURM_SUBMIT_DIR/$SCRATCH//scratch}"

# Use srun to execute the Python submission script inside the container.
# We first `cd` into the submission directory within the container, which
# ensures that both the `submit.py` script is found and that any relative
# paths passed as arguments (like for config files) are resolved correctly.
srun -ul --environment="${FULL_CONTAINER_ENV_PATH}" bash -c "
    set -e
    cd \"${CONTAINER_SUBMIT_DIR}\"
    # Pass the host's submit directory to the script so it can construct
    # absolute, host-valid paths for the Slurm log files.
    python3 submit.py --host-submit-dir=\"${SLURM_SUBMIT_DIR}\" $@
    exit $?
"

echo ""
echo "========================================"
echo "Launcher job finished successfully."
echo "If submission was successful, you should see a new job in the queue."
echo "Check with: squeue --me"
echo "========================================"
