#!/bin/bash
#
# Build the container image for CSCS HPC cluster.
# This script builds the Docker image and optionally converts it to a SIF file.
#


set -e  # Exit on error

# Configuration
IMAGE_NAME="cscs-ml-pytorch"
IMAGE_TAG="25.06"
FULL_IMAGE_NAME="${IMAGE_NAME}:${IMAGE_TAG}"

# HPC Configuration for image storage on SCRATCH
# Using a striped directory on SCRATCH is a best practice for performance on Lustre
if [ -z "$SCRATCH" ]; then
    echo "Error: SCRATCH environment variable is not set. Please set it to your scratch directory."
    exit 1
fi
IMAGE_SQSH_DIR="$SCRATCH/gcs-detection-cscs-poc/images"
IMAGE_SQSH_PATH="${IMAGE_SQSH_DIR}/${FULL_IMAGE_NAME//:/-}.sqsh"


echo "========================================"
echo "Building Container Image"
echo "========================================"
echo "Image: ${FULL_IMAGE_NAME}"
echo "SquashFS Path: ${IMAGE_SQSH_PATH}"
echo ""

# Check if we're in the container directory
if [ ! -f "Dockerfile" ]; then
    echo "Error: Dockerfile not found. Please run this script from the container/ directory."
    exit 1
fi

# Check if libs directory exists in parent
if [ ! -d "../libs" ]; then
    echo "Warning: ../libs directory not found. Creating empty libs structure."
    mkdir -p ../libs
fi

echo "Step 1: Building Docker image with podman..."
echo ""

# Change to the project root directory. The build context is the entire
# project, and the Dockerfile path is relative to the root.
cd ..

podman build \
    -t ${FULL_IMAGE_NAME} \
    -f container/Dockerfile \
    .

echo ""
echo "✓ Docker image built successfully: ${FULL_IMAGE_NAME}"

# Update the environment.toml to reference the new image
echo ""
echo "Step 2: Converting image to SquashFS for HPC jobs..."
mkdir -p ${IMAGE_SQSH_DIR}

# Set Lustre striping for optimal performance, as recommended by CSCS documentation
# This helps with parallel I/O for large container image files
if command -v lfs &> /dev/null && lfs getstripe ${IMAGE_SQSH_DIR} > /dev/null 2>&1; then
    echo "Lustre filesystem detected. Applying striping settings to ${IMAGE_SQSH_DIR}"
    lfs setstripe -E 4M -c 1 -E 64M -c 4 -E -1 -c -1 -S 4M ${IMAGE_SQSH_DIR}
else
    echo "Lustre filesystem not detected or not on a Lustre mount. Skipping striping settings."
fi

# If the target SquashFS image already exists, remove it to allow overwriting.
if [ -f "${IMAGE_SQSH_PATH}" ]; then
    echo "INFO: Existing image found. Removing to allow overwrite: ${IMAGE_SQSH_PATH}"
    rm "${IMAGE_SQSH_PATH}"
fi

echo "Converting image to ${IMAGE_SQSH_PATH}..."
# The podman:// prefix tells enroot to find the image in the local podman storage
# which is configured in ~/.config/containers/storage.conf to be /dev/shm
enroot import -o ${IMAGE_SQSH_PATH} podman://${FULL_IMAGE_NAME}
echo "✓ Image converted successfully."

echo ""
echo "Step 3: Updating environment.toml..."
sed -i.bak "s|image = \".*\"|image = \"${IMAGE_SQSH_PATH}\"|" container/environment.toml
echo "✓ Updated container/environment.toml"

echo ""
echo "========================================"
echo "Build Complete!"
echo "========================================"
echo ""
echo "Next steps:"
echo "1. The container image '${FULL_IMAGE_NAME}' was built in podman's temporary store."
echo "2. A SquashFS version of the image is saved at: ${IMAGE_SQSH_PATH}"
echo "3. The environment.toml has been updated to use this SquashFS image for jobs."
echo "4. You can now submit jobs using this container."
echo ""
echo "To test the container interactively:"
echo "  srun --pty --environment=container/environment.toml bash"
echo ""

