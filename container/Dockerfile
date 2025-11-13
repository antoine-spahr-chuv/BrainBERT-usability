# Base image from NVIDIA GPU Cloud (NGC)
# This provides CUDA, cuDNN, Python, and PyTorch pre-configured
FROM nvcr.io/nvidia/pytorch:25.06-py3

# Environment (ENV) variables.
#
# Sets environment variables to configure Python, Pip, Poetry, and certain directories
ENV \
    # Python.
    #
    # Prevent Python from writing `.pyc` files
    PYTHONDONTWRITEBYTECODE=1 \
    # Force `stdout` and `stderr` streams to be unbuffered (sent straight to the terminal)
    PYTHONUNBUFFERED=1 \
    #
    # Pip.
    #
    # Default timeout for HTTP requests
    PIP_DEFAULT_TIMEOUT=1200 \
    # Disable periodic checks for new versions of Pip on PyPI
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    #
    # Poetry.
    #
    # Disable interactive prompts
    POETRY_NO_INTERACTION=1 \
    # Timeout for HTTP requests (defaults to 15 (seconds), which might be too short for some packages)
    POETRY_REQUESTS_TIMEOUT=1200 \
    # Specify the version to install
    POETRY_VERSION=1.8.2 \
    # Create virtual environments in a `.venv` subdirectory within the same directory as the `pyproject.toml` file
    POETRY_VIRTUALENVS_IN_PROJECT=1 \
    #
    # SOPS.
    #
    # Specify the version to install
    SOPS_VERSION=3.8.1 \
    #
    # Directories.
    #
    # Directory for final image files
    FINAL_IMAGE_DIR="/opt/final_image" \
    # SOPS installation directory
    SOPS_HOME="/usr/bin/sops" \
    #
    # Prevent interactive prompts during package installation
    DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        git \
        wget \
        sudo \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for security and configure passwordless sudo
RUN groupadd -g 1001 neurotech && \
    useradd -d "${FINAL_IMAGE_DIR}" -g 1001 -s /bin/bash -m -u 1001 neurotech && \
    adduser neurotech sudo && \
    echo "neurotech ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Install the specified version of SOPS
# This is architecture-aware to handle builds on both amd64 and arm64 systems
RUN ARCH=$(dpkg --print-architecture) && \
    wget "https://github.com/getsops/sops/releases/download/v${SOPS_VERSION}/sops_${SOPS_VERSION}_${ARCH}.deb" && \
    dpkg -i "sops_${SOPS_VERSION}_${ARCH}.deb" && \
    rm "sops_${SOPS_VERSION}_${ARCH}.deb"

# Install core Python dependencies and Poetry globally
# These installations are minimal; project-specific dependencies are installed at runtime.
RUN pip install --no-cache-dir \
    pyyaml==6.0.1 \
    poetry==${POETRY_VERSION}

# Set the working directory
WORKDIR "${FINAL_IMAGE_DIR}"

# Now, switch to the non-root user
USER neurotech

# It is possible to install local libraries from the `libs/` directory directly
# into the container image here. However, it is not recommended for this
# project's workflow. Installing them at runtime via the script's own Poetry
# environment ensures that the container remains generic and that script
# dependencies are managed closer to the script itself.
#
# COPY libs/ /tmp/libs/
# RUN for package in /tmp/libs/*/; do \
#         if [ -f "$package/pyproject.toml" ]; then \
#             echo ">>> Installing local library: $package"; \
#             (cd "$package" && poetry install); \
#         fi \
#     done && \
#     rm -rf /tmp/libs

# Set default command (can be overridden by SLURM)
CMD ["/bin/bash"]

