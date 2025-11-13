#!/bin/bash
#
# Execution script that runs on the compute node.
# This script is submitted by submit.py and receives the config path as an argument.
#
# All SLURM directives are passed via command-line by submit.py,
# so this script contains NO #SBATCH directives.
#

set -e  # Exit immediately on error
set -u  # Exit on undefined variables

# ============================================================================
# Job Information
# ============================================================================

echo "========================================"
echo "Job Execution Details"
echo "========================================"
echo "Job ID:             ${SLURM_JOB_ID}"
echo "Job Name:           ${SLURM_JOB_NAME}"
echo "Node:               $(hostname)"
echo "Working Directory:  $(pwd)"
echo "Submit Directory:   ${SLURM_SUBMIT_DIR}"
echo "Start Time:         $(date)"
echo "========================================"
echo ""

# ============================================================================
# Configuration
# ============================================================================

# The absolute path to the app config file is passed as the first argument
APP_CONFIG_FILE="${1}"

# The absolute path to the container environment file is passed as the second argument
CONTAINER_ENV_FILE="${2}"

if [ -z "$APP_CONFIG_FILE" ]; then
    echo "Error: Application configuration file path not provided (Argument 1)." >&2
    exit 1
fi

if [ -z "$CONTAINER_ENV_FILE" ]; then
    echo "Error: Container environment file path not provided (Argument 2)." >&2
    exit 1
fi

echo "Using application configuration: ${APP_CONFIG_FILE}"
echo "Using container environment file: ${CONTAINER_ENV_FILE}"
echo ""

# To run commands inside the container, we must translate paths from the host's
# filesystem to the container's filesystem. The container mounts the host's
# $SCRATCH directory to /scratch inside the container.
if [ -z "${SCRATCH}" ]; then
    echo "Error: SCRATCH environment variable is not set." >&2
    exit 1
fi
CONTAINER_SUBMIT_DIR="${SLURM_SUBMIT_DIR/$SCRATCH//scratch}"
LOCAL_DIR_PATH_IN_CONTAINER="${CONTAINER_SUBMIT_DIR}/../local"

# Also translate the app config path to a container-valid path
CONTAINER_APP_CONFIG_FILE="${APP_CONFIG_FILE/$SCRATCH//scratch}"

# ============================================================================
# Environment Setup
# ============================================================================

# All environment variables from job_config.yaml are already exported
# by submit.py via the --export=ALL flag.

# Display key environment variables for debugging
echo "Environment Variables:"
echo "  HF_HOME=${HF_HOME:-not set}"
echo "  TRANSFORMERS_VERBOSITY=${TRANSFORMERS_VERBOSITY:-not set}"
echo "  CUDA_VISIBLE_DEVICES=${CUDA_VISIBLE_DEVICES:-not set}"

echo ""

# Enable verbose command logging
set -x

# ============================================================================
# Run the Application
# ============================================================================

# The setup and execution are combined into a single srun call to ensure
# that all commands run within the correct containerized environment.
# The spank_pyxis plugin should automatically handle propagating CUDA variables,
# so we do not need to use --export.
srun -ul \
    --environment="${CONTAINER_ENV_FILE}" \
    bash -c "
    set -e
    # Unset VIRTUAL_ENV to prevent the submission environment's venv from
    # interfering with the container's Poetry setup.
    unset VIRTUAL_ENV

    # First, change to the application directory.
    cd \"${LOCAL_DIR_PATH_IN_CONTAINER}\"

    echo '>>> Ensuring a clean environment by removing old venv...'
    rm -rf .venv

    echo '>>> Creating virtual environment that can access system PyTorch...'
    python3 -m venv .venv --system-site-packages
    
    echo '>>> Activating virtual environment...'
    source .venv/bin/activate
    
    echo '>>> Installing dependencies (excluding PyTorch)...'
    # Use Poetry to generate a requirements.txt from the lock file
    poetry export -f requirements.txt --output requirements.txt --without-hashes
    # Filter out PyTorch in-place, as we want to use the system version
    sed -i '/torch/Id' requirements.txt
    # Install the remaining dependencies using pip
    pip install -r requirements.txt
    # Clean up the requirements file
    rm requirements.txt
    
    echo '>>> Running the application...'
    # 'exec' replaces the bash process, and python will use the activated venv
    exec python main.py --config \"${CONTAINER_APP_CONFIG_FILE}\"
"

# Disable verbose logging
set +x

# ============================================================================
# Completion
# ============================================================================

echo ""
echo "========================================"
echo "Job Completed Successfully"
echo "End Time: $(date)"
echo "========================================"

